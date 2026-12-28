class_name Dornak
extends Node3D
## The smith of the ruins (art/dornak.py). He forges and rests on his own; when somebody comes to talk, he ends the blow, lays the
## hammer down and only then looks up. The anvil is a piece of the field, in the place given by Battlefield.ANVIL.

## The hammer touched the iron. One for each blow: sound and sparks come from here.
signal struck
## His face is up, and he can speak.
signal looked_up

enum State {FORGING, SETTLING, RESTING, RISING, LISTENING, LEAVING}

const BODY: PackedScene = preload("res://assets/models/dornak.glb")
const HAMMER: PackedScene = preload("res://assets/models/dornak_hammer.glb")
const TONGS: Mesh = preload("res://assets/map/field/tongs.res")
const BILLET: Mesh = preload("res://assets/map/field/billet.res")
const STRIKES: Array[AudioStream] = [preload("res://assets/audio/opening/anvil_1.wav"), preload("res://assets/audio/opening/anvil_2.wav"), preload("res://assets/audio/opening/anvil_3.wav")]
## The same numbers as art/dornak.py: when the hammer touches, the slope of the handle in the fist, and where the piece lies.
const CONTACT: float = 1.04
const TILT: float = 20.0
const SLIDE: float = 0.12
## How much nearer to the head than the leather he holds the hammer.
const SLIP: float = 0.17
const SPOT: Vector3 = Vector3(0.02, 0.962, 1.14)
const HOLD: Vector3 = Vector3(0.345, 1.105, 0.540)
const LOOPS: Array[StringName] = [&"forge", &"rest", &"listen", &"speak"]
## Blows before he looks for a while at the piece.
const BLOWS: int = 7
const REST_SECONDS: float = 4.0

var state: State = State.FORGING
## In the opening he never stops by himself.
var is_steady: bool = false
var blows: int = 0

var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _is_called: bool = false
var _since: float = 0.0
var _last: float = 0.0
var _count: int = 0
var _sparks: Array[CPUParticles3D] = []
var _voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
var _flash: OmniLight3D = OmniLight3D.new()
var _cracks: BaseMaterial3D
var _piece: BaseMaterial3D
var _heat: float = 0.0


func _ready() -> void:
	var body: Node3D = BODY.instantiate()
	add_child(body)
	_player = body.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton = body.find_children("*", "Skeleton3D", true, false)[0]
	_player.playback_default_blend_time = 0.0
	for clip: StringName in LOOPS:
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).extra_cull_margin = 1.0
		(node as MeshInstance3D).layers = Battlefield.SMITH_LAYER
	var hammer: Node3D = HAMMER.instantiate()
	var slope: float = deg_to_rad(TILT)
	# The handle goes ahead and a little down through the fist, with the flat face to the ground.
	_hold(&"grip_r", hammer, Transform3D(Basis(Vector3(0.0, cos(slope), sin(slope)), Vector3(0.0, -sin(slope), cos(slope)), Vector3.RIGHT), Vector3(0.0, sin(slope), -cos(slope)) * SLIP))
	var tongs: MeshInstance3D = MeshInstance3D.new()
	tongs.mesh = TONGS
	_hold(&"grip_l", tongs, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, SLIDE)))
	for node: Node in hammer.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		for i: int in piece.mesh.get_surface_count():
			if piece.mesh.surface_get_material(i).resource_name == "Brasa":
				_cracks = piece.mesh.surface_get_material(i).duplicate()
				piece.set_surface_override_material(i, _cracks)
	var billet: MeshInstance3D = MeshInstance3D.new()
	billet.mesh = BILLET
	_piece = BILLET.surface_get_material(0).duplicate()
	billet.material_override = _piece
	var way: Vector3 = SPOT - HOLD
	way.y = 0.0
	billet.transform = Transform3D(Basis.looking_at(way), SPOT)
	add_child(billet)
	_make_sparks()
	_flash.position = SPOT + Vector3.UP * 0.25
	_flash.light_color = Color(1.0, 0.72, 0.48)
	_flash.omni_range = 3.2
	_flash.light_energy = 0.6
	add_child(_flash)
	_voice.position = SPOT
	_voice.bus = &"SFX"
	_voice.unit_size = 9.0
	_voice.max_distance = 60.0
	_voice.max_polyphony = 3
	add_child(_voice)
	work()


func _hold(bone: StringName, what: Node3D, place: Transform3D) -> void:
	var joint: BoneAttachment3D = BoneAttachment3D.new()
	joint.bone_name = bone
	_skeleton.add_child(joint)
	# between the bone and the tool: here the hold is adjusted without a change in the clips
	var grip: Node3D = Node3D.new()
	grip.name = "Grip"
	grip.transform = Transform3D(_skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).basis.inverse() * place.basis, Vector3.ZERO)
	grip.position = _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).basis.inverse() * place.origin
	joint.add_child(grip)
	grip.add_child(what)


## Back to the anvil, from any moment.
func work(from: float = 0.0) -> void:
	state = State.FORGING
	_is_called = false
	_count = 0
	_last = from
	_player.play(&"forge", 0.0)
	_player.seek(from, true)


## Somebody wants to talk. looked_up comes when he is ready.
func call_him() -> void:
	if state == State.LISTENING:
		looked_up.emit.call_deferred()
		return
	_is_called = true


func is_talking() -> bool:
	return _is_called


func speak(does: bool) -> void:
	if state == State.LISTENING:
		_player.play(&"speak" if does else &"listen", 0.35)


func let_go() -> void:
	if not _is_called:
		return
	_is_called = false
	if state in [State.RISING, State.LISTENING]:
		_go(State.LEAVING)


func _go(next: State) -> void:
	state = next
	_since = 0.0
	match next:
		State.SETTLING:
			_player.play(&"settle", 0.0)
		State.RESTING:
			_player.play(&"rest", 0.0)
		State.RISING:
			_player.play(&"look_up", 0.25)
		State.LISTENING:
			_player.play(&"listen", 0.0)
			looked_up.emit()
		State.LEAVING:
			_player.play_backwards(&"look_up", 0.35)


func _process(delta: float) -> void:
	_since += delta
	match state:
		State.FORGING:
			_forge()
		State.SETTLING:
			if not _player.is_playing():
				_go(State.RISING if _is_called else State.RESTING)
		State.RESTING:
			if _is_called and _player.current_animation == &"rest":
				_go(State.RISING)
			elif _since > REST_SECONDS and _player.current_animation == &"rest":
				# the way that he laid the hammer down, from its end to its start
				_player.play_backwards(&"settle", 0.0)
			elif not _player.is_playing():
				work()
		State.RISING:
			if not _player.is_playing():
				_go(State.LISTENING)
		State.LEAVING:
			if not _player.is_playing():
				_go(State.RESTING)
	_heat = move_toward(_heat, 0.0, delta * 2.6)
	var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0021)
	if _cracks != null:
		_cracks.emission_energy_multiplier = 1.3 + 0.5 * beat + 3.0 * _heat
	_piece.emission_energy_multiplier = 3.6 + 0.6 * beat + 5.0 * _heat
	# in the opening he is only a shape against the fire
	_flash.light_energy = (0.26 + 0.06 * beat + 3.4 * _heat * _heat) * (0.25 if is_steady else 1.0)


func _forge() -> void:
	var now: float = _player.current_animation_position
	if _last < CONTACT and now >= CONTACT:
		_strike()
	if now < _last:
		# a blow is over, and the hammer hangs over the piece: here he may stop
		_count += 1
		if _is_called or (_count >= BLOWS and not is_steady):
			_last = 0.0
			_go(State.SETTLING)
			return
	_last = now


func _strike() -> void:
	blows += 1
	_heat = 1.0
	_voice.stream = STRIKES[blows % STRIKES.size()]
	_voice.pitch_scale = randf_range(0.97, 1.03)
	_voice.play()
	for cloud: CPUParticles3D in _sparks:
		cloud.restart()
	struck.emit()


func _make_sparks() -> void:
	for data: Array in [[34, 0.55, 4.6, 0.016], [22, 0.95, 2.6, 0.011]]:
		var hot: StandardMaterial3D = StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.vertex_color_use_as_albedo = true
		hot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hot.disable_fog = true
		var line: BoxMesh = BoxMesh.new()
		line.size = Vector3(float(data[3]) * 0.45, float(data[3]) * 4.5, float(data[3]) * 0.45)
		line.material = hot
		var ramp: Gradient = Gradient.new()
		ramp.set_color(0, Color(7.0, 4.0, 1.6, 1.0))
		ramp.set_color(1, Color(1.6, 0.25, 0.04, 0.0))
		ramp.add_point(0.5, Color(5.0, 1.8, 0.4, 1.0))
		var cloud: CPUParticles3D = CPUParticles3D.new()
		cloud.emitting = false
		cloud.one_shot = true
		cloud.explosiveness = 0.97
		cloud.amount = data[0]
		cloud.lifetime = data[1]
		cloud.mesh = line
		cloud.particle_flag_align_y = true
		cloud.direction = Vector3(0.1, 0.55, 0.8)
		cloud.spread = 72.0
		cloud.initial_velocity_min = float(data[2]) * 0.35
		cloud.initial_velocity_max = data[2]
		cloud.gravity = Vector3(0.0, -9.0, 0.0)
		cloud.scale_amount_min = 0.5
		cloud.scale_amount_max = 1.3
		cloud.color_ramp = ramp
		cloud.position = SPOT + Vector3.UP * 0.02
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud.visibility_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
		add_child(cloud)
		_sparks.append(cloud)
