class_name LobbyHeaven
extends LobbySketch
## The Captive Sky, under the court. The crown that fell from the sky broke the floor and dragged a piece of the night down with it:
## iron wheels, a cage and eight chains keep it there. The one who opens the lock would have to break the crown.

const STEPS: int = 8
const LINK: String = "res://assets/map/heaven/link.res"
## Degrees around the crown and metres from it of who lives here, and the turn of each one from the middle of the place.
const SMITH_AT: Vector3 = Vector3(266.0, 18.35, 14.0)
const TRADER_AT: Vector3 = Vector3(75.5, 18.55, 10.0)
const FORGE_AT: Vector2 = Vector2(261.0, 20.45)

## The place of each link of the chains.
@export var links: Array[Transform3D]

var _steps: PackedVector4Array = []
var _next_step: int = 0
var _sky: ShaderMaterial
var _veil: ShaderMaterial
var _hum: AudioStreamPlayer3D
## 0 far from the gate, 1 in front of it.
var _call: float = 0.0
var _until_fall: float = 3.0
var _fall: float = 1.0
## The light of the kings who fell.
var parts: CrownParts = CrownParts.new()
var _smith: LobbyFolk = LobbyFolk.smith()
var _trader: LobbyFolk = LobbyFolk.trader()

@onready var _wheels: Array[Node3D] = [$Wheels/WheelInner, $Wheels/WheelMiddle, $Wheels/WheelOuter, $Wheels/Signs]
@onready var _cages: Array[Node3D] = [$Cage/CageOuter, $Cage/CageMiddle, $Cage/CageInner]
@onready var _gate_wheel: Node3D = $Gate/GateWheel


func _ready() -> void:
	# its colours were approved as they are
	profile = &""
	place = &"PLACE_HEAVEN"
	ambience = &"amb_heaven"
	gate_sound = &"heaven_gate"
	step_sound = &"footstep_sky"
	# before super(), which makes the fires tremble and gives them their sound
	_smith.add_to_group(SPOT_GROUP + "forge")
	_trader.add_to_group(SPOT_GROUP + "merchant")
	_build_forge()
	super()
	_settle(_smith, SMITH_AT)
	_settle(_trader, TRADER_AT)
	_smith.struck.connect(func(where: Vector3) -> void: _effects.play_at(&"anvil", where, randf_range(0.97, 1.03)))
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_steps.resize(STEPS)
	_steps.fill(Vector4(0.0, 0.0, -1.0, 0.0))
	_hang_chains()
	_sky = ($Glass as MeshInstance3D).mesh.surface_get_material(0)
	_veil = ($Gate/Veil as MeshInstance3D).mesh.surface_get_material(0)
	_light_candles()
	_fill_the_air()
	add_child(parts)
	for node: Node in $Pieces.get_children():
		if node is MeshInstance3D and (node as MeshInstance3D).mesh != null and (node as MeshInstance3D).mesh.resource_path.ends_with("crown.res"):
			parts.follow(node)
	Sounds.add_loop($Heart, &"heaven_star_loop", 0.0, 22.0)
	Sounds.add_loop($Wheels, &"heaven_wheels_loop", 0.2, 26.0)
	var gate: Node3D = $Gate
	Sounds.add_loop(gate, &"heaven_gate_loop", 3.0, 20.0)
	_hum = gate.get_child(-1)


func spots() -> Array[Dictionary]:
	return SPOTS + ([CROWN] as Array[Dictionary])


func spot_point(id: StringName) -> Vector3:
	return to_global(_at(CROWN["around"], CROWN["away"]) + Vector3.UP * 0.15) if id == &"crown" else super(id)


func spot_view(id: StringName) -> Vector3:
	return _at(CROWN["around"], 1.0) if id == &"crown" else super(id)


## The crown can be touched from any side.
func _beside(at: Vector3) -> StringName:
	return &"crown" if Vector2(at.x, at.z).length() < CROWN["reach"] else &""


func keeper(id: StringName) -> Node3D:
	return {&"forge": _smith, &"merchant": _trader}.get(id)


func _build_forge() -> void:
	var forge: Node3D = LobbyFolk.forge(load(MESHES + "brazier1.res"))
	forge.position = _at(FORGE_AT.x, FORGE_AT.y)
	forge.rotation_degrees.y = -FORGE_AT.x
	forge.add_to_group(&"fires")
	forge.add_to_group(SPOT_GROUP + "forge")
	add_child(forge)
	# the anvil comes in the same file, and stands where he strikes
	var anvil: Node3D = forge.find_child("Anvil", true, false)
	anvil.get_parent().remove_child(anvil)
	anvil.owner = null
	_smith.add_child(anvil)
	anvil.position = LobbyFolk.ANVIL


func _settle(who: LobbyFolk, at: Vector3) -> void:
	who.position = _at(at.x, at.y)
	who.rotation_degrees.y = -at.x + at.z
	add_child(who)


## The candles of the mirror, in the colors that they have in the court.
func _light_candles() -> void:
	var wax: StandardMaterial3D = StandardMaterial3D.new()
	wax.albedo_color = LobbyCourt.WAX
	wax.roughness = 0.7
	var flame: StandardMaterial3D = StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.albedo_color = Color(2.6, 1.05, 0.24)
	for node: Node in $Mirror.get_children():
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece != null and piece.mesh.resource_path.ends_with("candles.res"):
			piece.set_surface_override_material(0, wax)
			piece.set_surface_override_material(1, flame)


## Star dust that goes up from the glass, more of it that the cage pulls in, embers over the fires and low mist at the edge.
func _fill_the_air() -> void:
	var dust: CPUParticles3D = _motes(190, 9.0, 0.036, [Color(0.6, 0.5, 1.0, 0.0), Color(0.85, 0.65, 2.0, 0.8), Color(0.5, 0.3, 1.0, 0.0)])
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = 19.5
	dust.emission_ring_inner_radius = 4.5
	dust.emission_ring_height = 0.1
	dust.spread = 25.0
	dust.initial_velocity_min = 0.08
	dust.initial_velocity_max = 0.42
	dust.gravity = Vector3(0.0, 0.012, 0.0)
	dust.tangential_accel_min = 0.01
	dust.tangential_accel_max = 0.05
	add_child(dust)
	var pulled: CPUParticles3D = _motes(90, 5.0, 0.045, [Color(0.6, 0.4, 1.4, 0.0), Color(0.95, 0.65, 2.6, 0.9), Color(2.4, 2.0, 4.0, 1.0)])
	pulled.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	pulled.emission_ring_axis = Vector3.UP
	pulled.emission_ring_radius = 4.6
	pulled.emission_ring_inner_radius = 2.6
	pulled.emission_ring_height = 0.2
	pulled.spread = 10.0
	pulled.initial_velocity_min = 0.55
	pulled.initial_velocity_max = 0.95
	pulled.gravity = Vector3.UP * 0.12
	pulled.radial_accel_min = -0.34
	pulled.radial_accel_max = -0.22
	pulled.tangential_accel_min = 0.15
	pulled.tangential_accel_max = 0.35
	add_child(pulled)
	var fires: PackedVector3Array = []
	for fire: Node in get_tree().get_nodes_in_group(&"fires"):
		if is_ancestor_of(fire):
			for i: int in 3:
				fires.append((fire as Node3D).position + Vector3.UP * 1.7 + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 3.0) * 0.3)
	var embers: CPUParticles3D = _motes(110, 3.4, 0.05, [Color(5.0, 2.4, 0.7, 1.0), Color(3.4, 0.9, 0.16, 1.0), Color(1.0, 0.1, 0.02, 0.0)])
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	embers.emission_points = fires
	embers.spread = 24.0
	embers.initial_velocity_min = 0.6
	embers.initial_velocity_max = 2.0
	embers.gravity = Vector3(0.18, 0.35, 0.08)
	add_child(embers)
	var mist: CPUParticles3D = _motes(34, 16.0, 6.5, [Color(0.16, 0.12, 0.34, 0.0), Color(0.17, 0.13, 0.36, 0.13), Color(0.12, 0.10, 0.28, 0.0)], Vfx.SMOKE)
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	mist.emission_ring_axis = Vector3.UP
	mist.emission_ring_radius = 26.0
	mist.emission_ring_inner_radius = 21.8
	mist.emission_ring_height = 0.6
	mist.spread = 80.0
	mist.initial_velocity_min = 0.05
	mist.initial_velocity_max = 0.20
	mist.gravity = Vector3.ZERO
	mist.angle_max = 360.0
	add_child(mist)
	var drawn: CPUParticles3D = _motes(70, 1.8, 0.042, [Color(0.6, 0.5, 1.6, 0.0), Color(1.4, 1.8, 3.0, 1.0), Color(2.6, 3.4, 4.0, 0.0)])
	drawn.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	drawn.emission_ring_axis = Vector3.BACK
	drawn.emission_ring_radius = 3.6
	drawn.emission_ring_inner_radius = 2.6
	drawn.emission_ring_height = 1.6
	drawn.direction = Vector3.BACK
	drawn.spread = 60.0
	drawn.initial_velocity_min = 0.1
	drawn.initial_velocity_max = 0.5
	drawn.gravity = Vector3.FORWARD * 0.6
	drawn.radial_accel_min = -2.4
	drawn.radial_accel_max = -1.4
	drawn.tangential_accel_min = 1.2
	drawn.tangential_accel_max = 2.2
	drawn.position = Vector3(0.0, 3.15, 0.5)
	$Gate.add_child(drawn)


## Points that are born, shine and go out, in these three colors.
func _motes(amount: int, seconds: float, size: float, colors: Array[Color], picture: Texture2D = null) -> CPUParticles3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.disable_fog = true
	if picture == null:
		var dot: GradientTexture2D = GradientTexture2D.new()
		dot.width = 32
		dot.height = 32
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(1.0, 0.5)
		dot.gradient = Gradient.new()
		dot.gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		dot.gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.6), Color(1.0, 1.0, 1.0, 0.0)])
		material.albedo_texture = dot
	else:
		material.albedo_texture = picture
		# a great soft card must not be cut by the ground nor by the lens
		material.proximity_fade_enabled = true
		material.proximity_fade_distance = 1.5
		material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		material.distance_fade_min_distance = 2.0
		material.distance_fade_max_distance = 7.0
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2.ONE * size
	card.material = material
	var cloud: CPUParticles3D = CPUParticles3D.new()
	cloud.mesh = card
	cloud.amount = Settings.amount(amount)
	cloud.lifetime = seconds
	cloud.preprocess = seconds
	cloud.direction = Vector3.UP
	cloud.scale_amount_min = 0.45
	cloud.scale_amount_max = 1.3
	cloud.color_ramp = Gradient.new()
	cloud.color_ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	cloud.color_ramp.colors = PackedColorArray(colors)
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cloud


func _hang_chains() -> void:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = load(LINK)
	many.instance_count = links.size()
	for i: int in links.size():
		many.set_instance_transform(i, links[i])
	var chains: MultiMeshInstance3D = MultiMeshInstance3D.new()
	chains.name = "Chains"
	chains.multimesh = many
	add_child(chains)


## The heart here is a star, not a fire.
func _feed(_heart: Node3D) -> void:
	pass


func _on_player_stepped(is_running: bool) -> void:
	super(is_running)
	var at: Vector3 = _player.global_position
	_steps[_next_step] = Vector4(at.x, at.z, 0.0, 1.0 if is_running else 0.7)
	_next_step = (_next_step + 1) % STEPS


func _process(delta: float) -> void:
	super(delta)
	if _player != null:
		RenderingServer.global_shader_parameter_set(&"hero_place", _player.get_global_transform_interpolated().origin + Vector3.UP)
	_smith.attend(_near == &"forge")
	_trader.attend(_near == &"merchant")
	for i: int in STEPS:
		if _steps[i].z >= 0.0:
			_steps[i].z = _steps[i].z + delta if _steps[i].z < 2.5 else -1.0
	_sky.set_shader_parameter(&"steps", _steps)
	for i: int in 3:
		_wheels[i].rotation.y += delta * ([0.050, -0.030, 0.018] as Array[float])[i]
	_wheels[3].rotation.y += delta * 0.010
	_cages[0].rotate_y(delta * 0.16)
	_cages[1].rotate(Vector3(0.5, 0.8, 0.2).normalized(), -delta * 0.27)
	_cages[2].rotate(Vector3(-0.7, 0.4, 0.6).normalized(), delta * 0.42)
	_call = move_toward(_call, 1.0 if _near == &"portal" else 0.0, delta * 1.4)
	_gate_wheel.rotation.z += delta * (0.22 + 0.9 * _call)
	_veil.set_shader_parameter(&"power", 1.0 + 0.45 * _call)
	_hum.pitch_scale = 1.0 + 0.12 * _call
	_drop_stars(delta)


## Now and then one of the stars gets loose, under the glass.
func _drop_stars(delta: float) -> void:
	if _fall < 1.0:
		_fall = minf(_fall + delta / 1.3, 1.0)
		_sky.set_shader_parameter(&"fall", _fall)
		return
	_until_fall -= delta
	if _until_fall > 0.0:
		return
	_until_fall = randf_range(5.0, 11.0)
	_fall = 0.0
	var from: Vector2 = Vector2.from_angle(randf() * TAU) * randf_range(5.0, 17.0)
	_sky.set_shader_parameter(&"fall_from", from)
	_sky.set_shader_parameter(&"fall_to", from + Vector2.from_angle(from.angle() + PI + randf_range(-1.1, 1.1)) * randf_range(12.0, 20.0))
