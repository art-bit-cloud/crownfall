class_name Opening
extends Node3D
## "O despertar dos condenados": one minute from the black screen to the moment when the player takes the hero. It lives in the space of
## the Battlefield. Everything follows one clock, so that any moment can be drawn by itself; only the awakening belongs to a class
## (HeroClass.awakening). Watching it to the end and skipping it both go through finish(), which leaves the same world behind.

signal ended

const SKIP: StringName = &"skip_story"
const SKIP_SECONDS: float = 1.0
## Clock at which the clip of the awakening starts, and when the hero is done with it.
const WAKE: float = 20.0
const SHEATHE: float = 49.4
const WALK: float = 50.05
const WALK_SPEED: float = 1.6
const WALK_EASE: float = 0.55
const TITLE: float = 54.4
const END: float = 60.0
## While the lens is at the forge, the hero gets back his own closed hand.
const FORGE_FROM: float = 42.4
const FORGE_TO: float = 47.0
const FIRST_BLOW: float = 40.0
const BLOW: float = 1.6
## When the lens starts to go to the place of the game, and is there.
const HOME_FROM: float = 52.0
const HOME_TO: float = 59.4
## Second of the clip in which the palm is open before his face.
const SHOWN_POSE: float = 17.0
## The highest that the lens of the game goes (ViewMath), so that the first touch of the mouse does not move it by itself.
const PITCH: float = -15.0
const SOUNDS: String = "res://assets/audio/opening/"

## Seconds, eye, where it looks, angle, and blur of what is far (0 none). The space is that of the field.
const SHOTS: Array[Array] = [
	# the castle under the moon
	[[0.0, Vector3(9.0, 1.35, 22.0), Vector3(5.0, 5.0, -20.0), 48.0, 0.0], [10.6, Vector3(8.2, 1.9, 18.6), Vector3(5.0, 5.9, -20.0), 45.0, 0.0]],
	# over the field, to the one that will wake
	[[10.6, Vector3(4.6, 1.30, 12.2), Vector3(1.0, 0.75, 0.0), 45.0, 0.0], [14.0, Vector3(4.2, 1.20, 8.8), Vector3(0.6, 0.5, 0.0), 45.0, 0.0],
		[17.2, Vector3(2.9, 1.05, 4.9), Vector3(0.1, 0.25, 0.3), 44.0, 0.03], [20.0, Vector3(1.75, 0.80, 2.5), Vector3(-0.05, 0.15, 0.1), 42.0, 0.05]],
	# the hand; then the force goes up the arm and the lens goes with it
	[[20.0, Vector3(-0.72, 0.17, -0.86), Vector3(-0.33, 0.04, -0.20), 34.0, 0.10], [22.4, Vector3(-0.78, 0.19, -0.80), Vector3(-0.34, 0.05, -0.16), 34.0, 0.10],
		[24.7, Vector3(-0.98, 0.34, -0.78), Vector3(-0.24, 0.12, 0.06), 38.0, 0.08]],
	# the first breath
	[[24.7, Vector3(-0.52, 0.15, -1.42), Vector3(0.03, 0.25, -0.10), 34.0, 0.07], [27.0, Vector3(-0.66, 0.19, -1.55), Vector3(0.03, 0.36, -0.05), 35.0, 0.07]],
	# up, on the sword
	[[27.0, Vector3(-1.75, 0.42, -2.45), Vector3(0.05, 0.52, 0.10), 42.0, 0.04], [30.2, Vector3(-1.75, 0.55, -2.55), Vector3(-0.28, 0.72, 0.0), 40.0, 0.04],
		[33.0, Vector3(-1.25, 0.80, -2.90), Vector3(-0.34, 1.12, -0.05), 40.0, 0.04], [35.0, Vector3(-1.05, 1.00, -2.80), Vector3(-0.22, 1.32, -0.05), 38.0, 0.05]],
	# the palm
	[[35.0, Vector3(-0.78, 1.60, -0.36), Vector3(-0.21, 1.12, -0.40), 40.0, 0.08], [36.6, Vector3(-0.62, 1.64, -0.26), Vector3(-0.185, 1.245, -0.415), 36.0, 0.10],
		[39.8, Vector3(-0.50, 1.60, -0.16), Vector3(-0.185, 1.255, -0.42), 33.0, 0.10]],
	# he hears it
	[[39.8, Vector3(-0.72, 1.36, -1.85), Vector3(0.0, 1.46, -0.05), 34.0, 0.06], [42.4, Vector3(-0.62, 1.40, -1.62), Vector3(0.0, 1.52, -0.05), 34.0, 0.06]],
	# the forge among the ruins
	[[42.4, Vector3(1.9, 1.30, -13.2), Vector3(-0.8, 1.45, -24.6), 32.0, 0.0], [47.0, Vector3(1.2, 1.25, -16.4), Vector3(-0.92, 1.35, -24.6), 31.0, 0.0]],
	# he takes the sword and goes; the lens stays behind him, and does not cut again
	[[47.0, Vector3(1.75, 0.85, 1.55), Vector3(0.05, 1.25, -0.9), 46.0, 0.0], [49.6, Vector3(1.45, 1.15, 2.15), Vector3(0.0, 1.25, -1.6), 48.0, 0.0],
		[52.0, Vector3(0.75, 1.45, 2.40), Vector3(0.0, 1.35, -4.4), 52.0, 0.0], [55.0, Vector3(0.25, 1.9, 0.6), Vector3(0.0, 1.35, -9.0), 56.0, 0.0],
		[59.4, Vector3(0.0, 2.4, -4.0), Vector3(0.0, 1.3, -14.0), 60.0, 0.0]],
]
## Whether the narration is heard. Off until the final voice is in assets (voice/narration_1..4); the words are written either way.
const HAS_VOICE: bool = false
## Text, and the clock at which it is said. The guide voice may be missing; the seconds are how long the line stays.
const LINES: Array[Array] = [[3.8, 7.0, &"OPENING_1", "narration_1"], [11.2, 8.6, &"OPENING_2", "narration_2"], [36.9, 4.6, &"OPENING_3", "narration_3"], [48.0, 6.2, &"OPENING_4", "narration_4"]]
## Clock, file, decibels.
const NOISES: Array[Array] = [[0.7, "bell", -2.0], [2.2, "crown_fall", 0.0], [4.6, "bell", -6.0], [22.3, "force", -4.0], [24.75, "breath", 0.0], [24.95, "crows", -3.0], [25.9, "rise_1", -3.0],
	[28.5, "rise_2", -2.0], [31.3, "rise_3", -2.0], [33.5, "breath", -8.0], [36.1, "mark", -1.0], [40.0, "anvil_far", -2.0], [41.6, "anvil_far", 0.0], [47.35, "sword_out", -1.0]]
## Clock, and where the earth is moved.
const DUST: Array[Array] = [[25.92, Vector3(-0.35, 0.05, 0.0), 2], [26.06, Vector3(0.38, 0.05, 0.0), 2], [28.7, Vector3(0.14, 0.05, 0.35), 5], [29.0, Vector3(-0.15, 0.05, 0.0), 3], [31.95, Vector3(0.16, 0.05, 0.15), 4], [47.5, Vector3(0.25, 0.05, -0.55), 9]]

## What changes with the class besides its clip. The warrior is what is written above.
## noises, dust: in place of those from FREE to the end of the awakening. shots: number of the shot -> its moments. looks: leather, plate and trim of the open hand.
const WAYS: Dictionary[StringName, Dictionary] = {
	&"fighter": {
		"has_sword": false,
		"noises": [[33.15, "res://assets/audio/sfx/equip.wav", -9.0], [33.80, "res://assets/audio/sfx/equip_armor.wav", -7.0], [47.30, "res://assets/audio/sfx/equip.wav", -7.0]],
		"dust": [[25.92, Vector3(-0.35, 0.05, 0.0), 2], [26.06, Vector3(0.38, 0.05, 0.0), 2], [28.7, Vector3(0.14, 0.05, 0.35), 5], [29.0, Vector3(-0.15, 0.05, 0.0), 3], [30.5, Vector3(0.18, 0.05, 0.15), 4]],
		"looks": [Color(0.125, 0.085, 0.060), Color(0.205, 0.175, 0.135), Color(0.36, 0.29, 0.19)],
	},
	&"necromancer": {
		"has_sword": false,
		"has_bones": true,
		"noises": [[28.6, "res://assets/audio/sfx/skeleton_windup_1.wav", -17.0], [29.9, "res://assets/audio/sfx/skeleton_windup_2.wav", -15.0], [31.3, "res://assets/audio/sfx/skeleton_windup_1.wav", -18.0], [48.35, "res://assets/audio/sfx/skeleton_hurt_2.wav", -17.0]],
		"dust": [[25.92, Vector3(-0.35, 0.05, 0.0), 2], [26.06, Vector3(0.38, 0.05, 0.0), 2], [28.7, Vector3(-0.15, 0.05, 0.0), 3], [30.4, Vector3(0.18, 0.05, 0.15), 3]],
		"looks": [Color(0.075, 0.066, 0.064), Color(0.115, 0.108, 0.108), Color(0.30, 0.25, 0.19)],
	},
}

## Off, a new hero goes straight to the square: for the tests and the tools that look at something else.
static var is_on: bool = true

var clock: float = 0.0
var is_done: bool = false
var was_skipped: bool = false

var _field: Battlefield
var _player: Player
var _rig: CameraRig
var _layer: StoryLayer
var _visual: CharacterVisual
var _clips: AnimationPlayer
var _glove: Node3D
var _glove_clips: AnimationPlayer
var _palm: ShaderMaterial = ShaderMaterial.new()
var _force: ShaderMaterial = ShaderMaterial.new()
var _forced: Array[MeshInstance3D] = []
var _eye: Camera3D = Camera3D.new()
var _lens: CameraAttributesPractical = CameraAttributesPractical.new()
var _glow: OmniLight3D = OmniLight3D.new()
var _lamp: OmniLight3D = OmniLight3D.new()
var _score: AudioStreamPlayer = AudioStreamPlayer.new()
var _wind: AudioStreamPlayer = AudioStreamPlayer.new()
var _voice: AudioStreamPlayer = AudioStreamPlayer.new()
var _way: Dictionary = {}
var _shots: Array[Array] = SHOTS.duplicate()
var _noises: Array[Array] = NOISES.duplicate()
var _dust: Array[Array] = DUST.duplicate()
var _before: float = -0.001
var _is_running: bool = false
var _is_leaving: bool = false
var _hint_time: float = 0.0
var _is_walking: bool = false
var _is_sheathing: bool = false
## Seconds since the mark is shown to the smith, or below zero.
var _showing: float = -1.0
var _bones: BoneBits


## Holding Space, or A on the controller, skips.
static func add_action() -> void:
	if InputMap.has_action(SKIP):
		return
	InputMap.add_action(SKIP)
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.device = -1
	InputMap.action_add_event(SKIP, key)
	var button: InputEventJoypadButton = InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.device = -1
	InputMap.action_add_event(SKIP, button)


func setup(field: Battlefield, player: Player, rig: CameraRig, layer: StoryLayer) -> void:
	_field = field
	_player = player
	_rig = rig
	_layer = layer
	_visual = player.visual
	_way = WAYS.get(Session.hero.id, {})
	for shot: int in _way.get("shots", {}):
		_shots[shot] = _way["shots"][shot]
	if not _way.get("has_sword", true):
		_noises = _noises.filter(func(noise: Array) -> bool: return noise[1] != "sword_out")
	_noises.append_array(_way.get("noises", []))
	if _way.get("has_bones", false):
		_bones = BoneBits.new()
		add_child(_bones)
	if _way.has("dust"):
		_dust.assign(_way["dust"])


func _ready() -> void:
	# After the clips and the camera of the game, so that what is written here is what is drawn.
	process_priority = 50
	add_child(_eye)
	_eye.near = 0.03
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_eye.attributes = _lens
	for light: OmniLight3D in [_glow, _lamp] as Array[OmniLight3D]:
		light.light_energy = 0.0
		light.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(light)
	_glow.light_color = Color(1.0, 0.42, 0.14)
	_glow.omni_range = 1.1
	_lamp.light_color = Color(0.70, 0.80, 1.0)
	_lamp.omni_range = 4.5
	_lamp.light_specular = 0.7
	for source: Array in [[_score, "score.ogg", &"Music"], [_wind, "wind.ogg", &"Ambience"], [_voice, "", &"SFX"]]:
		var stream: AudioStreamPlayer = source[0]
		stream.bus = source[2]
		if source[1] != "":
			stream.stream = load(SOUNDS + source[1])
		add_child(stream)
	_wind.stream = _wind.stream.duplicate()
	(_wind.stream as AudioStreamOggVorbis).loop = true


## Only for a hero that is seen for the first time. The screen has to be black already.
func play() -> void:
	_layer.clear()
	_layer.black = 1.0
	_layer.bars = 1.0
	_layer.set_hero(Session.hero_name)
	_player.has_controls = false
	_player.set_physics_process(false)
	_player.velocity = Vector3.ZERO
	_player.visual.rotation = Vector3.ZERO
	_place_hero(0.0)
	_player.reset_physics_interpolation()
	_player.is_armed = true
	_visual.sheathe(false)
	_teach()
	_make_glove()
	_make_force()
	_field.dornak.is_steady = true
	_field.dornak.process_mode = Node.PROCESS_MODE_DISABLED
	_eye.make_current()
	# Each place is drawn once behind the black, so that no cut waits for the card.
	for shot: int in _shots.size():
		_see(_shots[shot][0][0] + 0.01)
		_pose_at(clampf(_shots[shot][0][0] - WAKE, 0.0, SHEATHE - WAKE))
		if _bones != null:
			_bones.show_at(_shots[shot][0][0] + 0.01, _eye.global_position)
		for i: int in 2:
			await get_tree().process_frame
		if is_done:
			return
	clock = 0.0
	_before = -0.001
	_score.play()
	_wind.volume_db = -30.0
	_wind.play()
	create_tween().tween_property(_wind, ^"volume_db", -7.0, 3.0)
	_is_running = true


func _process(delta: float) -> void:
	if _showing >= 0.0:
		_showing += delta
		_pose_at(SHOWN_POSE + _showing * 0.5)
	if not _is_running or is_done:
		return
	_before = clock
	clock += minf(delta, 0.1)
	# The music is the one that cannot jump, so the clock goes to it.
	if _score.playing and not OS.has_feature("movie"):
		var off: float = _score.get_playback_position() + AudioServer.get_time_since_last_mix() - clock
		if absf(off) > 0.05 and absf(off) < 3.0:
			clock += off * minf(delta * 3.0, 1.0)
	RenderingServer.global_shader_parameter_set(&"hero_open", 0.0)
	_run_noises()
	_run_body()
	_see(clock)
	if _bones != null:
		_bones.show_at(clock, _eye.global_position)
	_write(clock)
	_hold(delta)
	if clock >= END and not _is_leaving:
		finish()


func _physics_process(_delta: float) -> void:
	if _is_running and not is_done:
		_place_hero(clock)


## Goes to a moment at once; for the pictures and the tests.
func jump(to: float) -> void:
	clock = to
	_before = to
	_score.seek(to)
	_layer.hush()


func skip() -> void:
	if is_done or _is_leaving or not _is_running:
		return
	_is_leaving = true
	was_skipped = true
	var from: float = _layer.black
	var fade: Tween = create_tween().set_parallel()
	fade.tween_method(func(value: float) -> void: _layer.black = value, from, 1.0, 0.35)
	fade.tween_property(_voice, ^"volume_db", -40.0, 0.35)
	fade.tween_property(_score, ^"volume_db", -40.0, 0.35)
	await fade.finished
	_score.play(END)
	_score.volume_db = -30.0
	create_tween().tween_property(_score, ^"volume_db", 0.0, 1.2)
	_wind.volume_db = -7.0
	finish()
	_layer.black = 1.0
	await get_tree().create_timer(0.15, false).timeout
	create_tween().tween_method(func(value: float) -> void: _layer.black = value, 1.0, 0.0, 0.5)


## The world as the player gets it. It does not matter from which moment it comes.
func finish() -> void:
	if is_done:
		return
	is_done = true
	_is_running = false
	_voice.stop()
	_layer.clear()
	_take_off()
	if _bones != null:
		_bones.queue_free()
		_bones = null
	_visual.skeleton().reset_bone_pose(_visual.skeleton().find_bone(&"grip_r"))
	if _clips != null:
		_clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	_player.set_physics_process(true)
	var goal: Vector3 = _field.spawn_point()
	if _player.global_position.distance_to(goal) > 0.05:
		_player.respawn(goal)
	else:
		_player.global_position = goal
	if _player.is_armed or _visual.current_clip() != "relax":
		_player.set_armed(false)
	_player.visual.rotation = Vector3(0.0, ViewMath.facing_yaw(Vector3.FORWARD), 0.0)
	_rig.look_to(Vector3.FORWARD, PITCH)
	_rig.get_node("Camera3D").make_current()
	for crow: Crow in _field.crows:
		if is_instance_valid(crow) and was_skipped:
			crow.leave()
	_field.dornak.process_mode = Node.PROCESS_MODE_INHERIT
	_field.dornak.is_steady = false
	if was_skipped:
		_field.dornak.work(_beat(END))
	_glow.light_energy = 0.0
	_lamp.light_energy = 0.0
	ended.emit()


## The open hand with the mark again, for the smith who asks about it. The lens has to see only this hand.
func show_mark() -> void:
	_player.set_physics_process(false)
	_teach()
	_make_glove()
	_palm.set_shader_parameter(&"burnt", 1.0)
	_palm.set_shader_parameter(&"heat", 0.7)
	_showing = 0.0
	_pose_at(SHOWN_POSE)


func hide_mark() -> void:
	if _showing < 0.0:
		return
	_showing = -1.0
	_take_off()
	_visual.skeleton().reset_bone_pose(_visual.skeleton().find_bone(&"grip_r"))
	_clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	_visual.play(&"relax", 0, 0.0)
	_player.set_physics_process(true)


## The song dies with the field.
func leave(seconds: float) -> void:
	var fade: Tween = create_tween().set_parallel()
	fade.tween_property(_score, ^"volume_db", -50.0, seconds)
	fade.tween_property(_wind, ^"volume_db", -50.0, seconds)


## The wind goes on for one who comes back to the field without having met the smith.
func only_wind() -> void:
	is_done = true
	_wind.volume_db = -7.0
	_wind.play()
	_rig.get_node("Camera3D").make_current()


func _notification(what: int) -> void:
	# There is no menu here: another window in front just makes it wait.
	if not _is_running or is_done or OpeningTour.is_wanted() or DisplayServer.get_name() == "headless":
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		get_tree().paused = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if _is_running and not is_done and event.is_pressed() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		_hint_time = 3.0


func _hold(delta: float) -> void:
	_hint_time -= delta
	_layer.hint_shown = 1.0 if _hint_time > 0.0 else 0.0
	if _is_leaving:
		return
	_layer.hold = clampf(_layer.hold + (delta / SKIP_SECONDS if Input.is_action_pressed(SKIP) else -delta * 3.0), 0.0, 1.0)
	if _layer.hold >= 1.0:
		skip()


# --- what is heard and written ---

func _passed(moment: float) -> bool:
	return _before < moment and clock >= moment


func _run_noises() -> void:
	for noise: Array in _noises:
		if _passed(noise[0]):
			_sound(noise[1], noise[2])
	for line: Array in LINES:
		if _passed(line[0]) and not _is_leaving:
			_layer.say(line[2])
			var path: String = SOUNDS + "voice/%s.wav" % line[3]
			if HAS_VOICE and ResourceLoader.exists(path):
				_voice.stream = load(path)
				_voice.volume_db = 2.0
				_voice.play()
		elif _passed(line[0] + line[1]):
			_layer.hush()
	for puff: Array in _dust:
		if _passed(puff[0]):
			_puff(puff[1], puff[2])
	if _passed(24.95):
		_field.scare()
	if _passed(FIRST_BLOW - Dornak.CONTACT):
		_field.dornak.process_mode = Node.PROCESS_MODE_INHERIT
		_field.dornak.work(0.0)


## Dark earth, low and thin: the dust of the fights is light, and here it would cover him.
func _puff(where: Vector3, amount: int) -> void:
	var puff: CPUParticles3D = Vfx.smoke(amount + 2, 1.3, 0.42, Color(0.17, 0.17, 0.20, 0.10))
	puff.one_shot = true
	puff.explosiveness = 0.85
	puff.emission_sphere_radius = 0.12
	puff.direction = Vector3.UP
	puff.spread = 85.0
	puff.initial_velocity_max = 0.55
	puff.gravity = Vector3.UP * 0.04
	puff.position = where
	puff.finished.connect(puff.queue_free)
	add_child(puff)
	puff.emitting = true


func _sound(file: String, softer: float) -> void:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = load(file if file.begins_with("res://") else SOUNDS + file + ".wav")
	player.volume_db = softer
	player.bus = &"SFX"
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)


## Where the clip of the smith is at a moment.
static func _beat(moment: float) -> float:
	return fposmod(moment - FIRST_BLOW + Dornak.CONTACT, BLOW)


func _write(t: float) -> void:
	if not _is_leaving:
		_layer.black = 1.0 - smoothstep(4.2, 7.4, t)
		# a blink of dark between the field and the hand, and before the breath
		_layer.black = maxf(_layer.black, _blink(t, WAKE, 0.22))
	_layer.bars = 1.0 - smoothstep(56.5, 59.6, t)
	_layer.name_shown = smoothstep(29.4, 30.8, t) * (1.0 - smoothstep(33.6, 34.8, t))
	_layer.title_shown = smoothstep(TITLE, TITLE + 0.9, t) * (1.0 - smoothstep(57.2, 59.5, t))
	_layer.title_age = maxf(t - TITLE, 0.0)


static func _blink(t: float, at: float, long: float) -> float:
	return 1.0 - smoothstep(0.0, long, absf(t - at))


# --- the body ---

func _teach() -> void:
	_visual.learn(Session.hero.awakening, [&"hips", &"grip_r"])
	_clips = _visual.find_children("*", "AnimationPlayer", true, false)[0]
	_clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_visual.play(&"awaken", 0, 0.0)
	_pose_at(0.0)


func _pose_at(at: float) -> void:
	_clips.seek(at, true)
	if _glove != null and _glove.visible:
		_glove_clips.seek(at, true)
		# the closed fist of the armor goes into its own cuff
		var bones: Skeleton3D = _visual.skeleton()
		bones.set_bone_pose_scale(bones.find_bone(&"hand_l"), Vector3.ONE * 0.001)


func _run_body() -> void:
	if clock < SHEATHE:
		if clock >= (FORGE_FROM + FORGE_TO) * 0.5:
			_take_off()
		_pose_at(maxf(clock - WAKE, 0.0))
	elif not _is_sheathing:
		_is_sheathing = true
		_clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
		_visual.play(&"sheathe", Player.SHEATHE_TICKS, 0.18)
		if _way.get("has_sword", true):
			_player.effects.play(&"sword_sheathe")
	if _player.is_armed and clock >= SHEATHE + (Player.SHEATHE_TICKS - Player.SHEATHE_DROP) / 60.0:
		_visual.sheathe(true)
		_player.is_armed = false
	if clock >= WALK:
		var pace: float = walk_pace(clock)
		if pace > 0.12:
			_visual.play(&"walk_relax", 0, 0.30, pace)
			_is_walking = true
		elif _is_walking:
			_visual.play(&"relax", 0, 0.35)
	_run_force()


## Share of the full pace.
static func walk_pace(t: float) -> float:
	return clampf((walked(t + 0.01) - walked(t - 0.01)) / 0.02 / WALK_SPEED, 0.0, 1.0)


## How far he is from where he woke. He starts and stops softly.
static func walked(t: float) -> float:
	var way: float = absf(Battlefield.HANDOVER.z)
	var long: float = way / WALK_SPEED + WALK_EASE
	var s: float = clampf(t - WALK, 0.0, long)
	var up: float = minf(s, WALK_EASE)
	var down: float = maxf(s - (long - WALK_EASE), 0.0)
	return WALK_SPEED * (up * up / (2.0 * WALK_EASE) + maxf(s - WALK_EASE, 0.0) - down * down / (2.0 * WALK_EASE))


func _place_hero(t: float) -> void:
	var part: float = walked(t) / absf(Battlefield.HANDOVER.z)
	_player.global_position = _field.to_global(Vector3.ZERO.lerp(Battlefield.HANDOVER, part))


func _make_glove() -> void:
	var model: Node3D = _visual.get_node(^"Model") as Node3D
	_glove = Session.hero.awakening.instantiate() as Node3D
	_glove.name = "OpenGlove"
	model.get_parent().add_child(_glove)
	_glove.transform = model.transform
	_glove_clips = _glove.find_children("*", "AnimationPlayer", true, false)[0]
	_glove_clips.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_glove_clips.play(&"awaken", 0.0)
	var colors: Array = _way.get("looks", [Color(0.135, 0.092, 0.066), Color(0.21, 0.205, 0.215), Color(0.50, 0.35, 0.15)])
	var grain: NoiseTexture2D = _noise(0.022, false)
	var relief: NoiseTexture2D = _noise(0.022, true)
	_palm.shader = preload("res://scenes/opening/mark.gdshader")
	_palm.set_shader_parameter(&"grain", grain)
	_palm.set_shader_parameter(&"leather", colors[0])
	_palm.set_shader_parameter(&"grain_normal", relief)
	var looks: Dictionary[String, Material] = {
		"glove": _surface(colors[0], 0.0, 0.72, grain, relief, 0.9),
		"plate": _surface(colors[1], 0.88, 0.52, grain, relief, 0.35),
		"trim": _surface(colors[2], 0.9, 0.46, grain, relief, 0.3),
		"palm": _palm,
	}
	for node: Node in _glove.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		piece.layers = 2
		piece.extra_cull_margin = 2.0
		for i: int in piece.mesh.get_surface_count():
			piece.set_surface_override_material(i, looks[piece.mesh.surface_get_material(i).resource_name])


static func _surface(color: Color, metal: float, rough: float, grain: Texture2D, relief: Texture2D, depth: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = rough * 1.5
	material.roughness_texture = grain
	material.normal_enabled = true
	material.normal_texture = relief
	material.normal_scale = depth
	return material


static func _noise(fine: float, is_normal: bool) -> NoiseTexture2D:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR if is_normal else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = fine * (2.6 if is_normal else 1.0)
	noise.fractal_octaves = 5
	var texture: NoiseTexture2D = NoiseTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.as_normal_map = is_normal
	texture.bump_strength = 3.0
	texture.noise = noise
	return texture


func _make_force() -> void:
	_force.shader = preload("res://scenes/opening/soul_force.gdshader")
	_force.set_shader_parameter(&"grain", _noise(0.012, false))
	for root: Node in [_visual.skeleton(), _glove]:
		for node: Node in root.find_children("*", "MeshInstance3D", true, false):
			if (node as MeshInstance3D).is_visible_in_tree() and (node as MeshInstance3D).skin != null:
				_forced.append(node as MeshInstance3D)


func _run_force() -> void:
	var t: float = clock
	var power: float = smoothstep(22.3, 22.9, t) * (1.0 - smoothstep(24.6, 25.4, t))
	for mesh: MeshInstance3D in _forced:
		if is_instance_valid(mesh):
			mesh.material_overlay = _force if power > 0.0 else null
	var hand: Vector3 = _visual.bone_point(&"hand_l")
	var elbow: Vector3 = _visual.bone_point(&"fore_l")
	var shoulder: Vector3 = _visual.bone_point(&"arm_l")
	var front: float = lerpf(-0.45, 1.25, smoothstep(22.3, 25.0, t))
	if power > 0.0:
		_force.set_shader_parameter(&"hand", hand)
		_force.set_shader_parameter(&"elbow", elbow)
		_force.set_shader_parameter(&"shoulder", shoulder)
		_force.set_shader_parameter(&"front", front)
		_force.set_shader_parameter(&"power", power)
	var burnt: float = smoothstep(36.2, 38.1, t)
	var heat: float = smoothstep(36.3, 37.2, t) * (1.0 - 0.55 * smoothstep(38.4, 40.4, t)) * (0.85 + 0.15 * sin(t * 5.0))
	_palm.set_shader_parameter(&"burnt", burnt)
	_palm.set_shader_parameter(&"heat", heat)
	if t < 30.0:
		var way: Vector3 = hand.lerp(elbow, clampf(front / 0.55, 0.0, 1.0)).lerp(shoulder, clampf((front - 0.55) / 0.45, 0.0, 1.0))
		_glow.global_position = way + Vector3(-0.10, 0.16, 0.0)
		_glow.light_energy = power * 0.055
	else:
		_glow.global_position = hand + Vector3(0.02, 0.16, -0.05)
		_glow.light_energy = heat * 0.07


func _take_off() -> void:
	if _glove == null:
		return
	_glove.queue_free()
	_glove = null
	var bones: Skeleton3D = _visual.skeleton()
	bones.set_bone_pose_scale(bones.find_bone(&"hand_l"), Vector3.ONE)
	for mesh: MeshInstance3D in _forced:
		if is_instance_valid(mesh):
			mesh.material_overlay = null
	_forced.clear()


# --- the lens ---

func _see(t: float) -> void:
	var now: int = 0
	for i: int in _shots.size():
		if t >= _shots[i][0][0]:
			now = i
	var view: Array = _view(_shots[now], t)
	var eye: Vector3 = view[0]
	# a hand that breathes; less when it is near
	var calm: float = clampf(eye.distance_to(view[1]) / 6.0, 0.10, 1.0) * 0.022
	eye += Vector3(sin(t * 0.9) + 0.5 * sin(t * 2.3 + 1.0), sin(t * 1.1 + 2.0) + 0.4 * sin(t * 2.9), sin(t * 0.7 + 4.0)) * calm * (1.0 - smoothstep(HOME_FROM, HOME_TO, t))
	_eye.global_transform = _field.global_transform * Transform3D(Basis.looking_at((view[1] as Vector3) - eye), eye)
	_eye.fov = view[2]
	var home: float = smoothstep(HOME_FROM, HOME_TO, t)
	if home > 0.0:
		_rig.look_to(Vector3.FORWARD, PITCH)
		var place: Camera3D = _rig.get_node("Camera3D") as Camera3D
		_eye.global_transform = _eye.global_transform.interpolate_with(place.global_transform, home)
		_eye.fov = lerpf(_eye.fov, place.fov, home)
	_lens.dof_blur_far_enabled = view[3] > 0.001
	_lens.dof_blur_amount = view[3]
	var far: float = eye.distance_to(view[1])
	_lens.dof_blur_far_distance = far * 1.35
	_lens.dof_blur_far_transition = far * 1.6
	_light(now, t)


## A pale lamp beside the lens, only where the moon does not tell the shape.
func _light(shot: int, _t: float) -> void:
	var data: Array = {2: [Vector3(-1.2, 0.9, 0.2), 0.55], 3: [Vector3(-1.0, 1.0, -1.2), 0.7], 4: [Vector3(-2.2, 2.0, -1.4), 0.9], 5: [Vector3(-1.1, 2.2, -0.9), 0.6], 6: [Vector3(-1.4, 2.1, -1.3), 0.8]}.get(shot, [Vector3.ZERO, 0.0])
	_lamp.position = data[0]
	_lamp.light_energy = data[1]


## Hermite through the moments of a shot: it never stops between them, and it leaves the last one softly.
static func _view(shot: Array, t: float) -> Array:
	var i: int = 0
	while i < shot.size() - 2 and t >= shot[i + 1][0]:
		i += 1
	var a: Array = shot[i]
	var b: Array = shot[i + 1]
	var long: float = b[0] - a[0]
	var s: float = clampf((t - a[0]) / long, 0.0, 1.0)
	var out: Array = []
	for k: int in range(1, 5):
		var flat: Variant = (b[k] - a[k]) / long
		var into: Variant = flat if i == 0 else (b[k] - shot[i - 1][k]) / (b[0] - shot[i - 1][0])
		var from: Variant = flat if i + 2 >= shot.size() else (shot[i + 2][k] - a[k]) / (shot[i + 2][0] - a[0])
		var s2: float = s * s
		var s3: float = s2 * s
		out.append(a[k] * (2.0 * s3 - 3.0 * s2 + 1.0) + into * ((s3 - 2.0 * s2 + s) * long) + b[k] * (3.0 * s2 - 2.0 * s3) + from * ((s3 - s2) * long))
	return out
