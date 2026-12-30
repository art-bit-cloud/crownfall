class_name CrownScene
extends StoryScene
## A king fell: his part of the crown takes fire in the Sky Lobby, and the crows leave the castle with the news to the kings that are left.
## The hunt begins. Two places on one clock: until TURN the lobby, then the castle in the field, which comes only for this and goes away.

const TURN: float = 13.2
const LENGTH: float = 27.4
const LIGHTS: float = 6.3
const FLY: float = 14.9
const NAME_FROM: float = 1.0
const NAME_TO: float = 4.4
const TITLE: float = 22.2
const TITLE_END: float = 26.4
const DIP: float = 0.45
## Where the hero stands and stays, in front of the part that he brought. Place of the lobby.
const HERO: Vector3 = Vector3(1.1, 0.0, -9.6)
const CROWS: Array[Vector3] = [Vector3(-6.6, 14.72, 21.85), Vector3(-5.9, 14.72, 21.85), Vector3(-4.6, 14.72, 21.85), Vector3(-3.3, 13.72, 21.85), Vector3(-7.9, 13.72, 21.85)]
## Until TURN the places are those of the lobby; after it, those of the castle.
const SHOTS: Array[Array] = [
	# what is under the castle
	[[0.0, Vector3(-15.0, 7.0, 14.0), Vector3(3.0, 2.2, -5.0), 52.0], [4.6, Vector3(-11.0, 5.0, 10.5), Vector3(2.0, 1.8, -4.0), 48.0]],
	# he comes to the crown
	[[4.6, Vector3(2.9, 1.9, -12.9), Vector3(0.3, 1.5, -4.6), 48.0], [7.6, Vector3(2.5, 1.9, -12.1), Vector3(0.3, 1.5, -4.6), 44.0]],
	# the fire takes the part
	[[7.6, Vector3(-3.0, 0.8, -8.8), Vector3(-0.2, 1.9, -4.2), 48.0], [10.4, Vector3(-2.2, 1.0, -9.4), Vector3(-0.1, 1.9, -4.2), 45.0]],
	# one of seven
	[[10.4, Vector3(5.2, 7.2, -9.4), Vector3(0.2, 0.6, -0.8), 50.0], [TURN, Vector3(6.4, 9.2, -10.2), Vector3(0.2, 0.4, -0.4), 50.0]],
	# those who wait on the walls
	[[TURN, Vector3(-3.7, 15.5, 25.0), Vector3(-6.0, 15.0, 21.0), 40.0], [16.6, Vector3(-3.4, 15.2, 25.8), Vector3(-5.6, 17.0, 19.0), 46.0]],
	# around the tower
	[[16.6, Vector3(5.0, 2.0, 12.5), Vector3(-1.6, 20.0, -5.0), 62.0], [20.4, Vector3(3.6, 2.4, 11.0), Vector3(-1.8, 23.0, -5.0), 66.0]],
	# and out, to the six
	[[20.4, Vector3(-26.0, 20.0, 74.0), Vector3(0.0, 27.0, -8.0), 50.0], [LENGTH, Vector3(-32.0, 27.0, 92.0), Vector3(0.0, 33.0, -8.0), 52.0]],
]

var king: StringName = Campaign.FIRST_KING

var _lobby: LobbyHeaven
var _field: Field
var _castle: Node3D
var _world: WorldEnvironment
var _effects: Effects
var _music: Music
var _flock: CrowFlock = CrowFlock.new()
var _crows: Array[Crow] = []
var _is_out: bool = false
var _near_sight: float
var _title: StringName = &""
var _air: Environment


## The field is asleep and settled. The scene keeps it and takes it away at the end.
func setup(lobby: LobbyHeaven, field: Field, world: WorldEnvironment, player: Player, effects: Effects, music: Music, rig: CameraRig, layer: StoryBars) -> void:
	_lobby = lobby
	_field = field
	_castle = field.get_node(^"Castle")
	_world = world
	_player = player
	_effects = effects
	_music = music
	_rig = rig
	_layer = layer


func _ready() -> void:
	super()
	_near_sight = (_rig.get_node(^"Camera3D") as Camera3D).far
	_castle.add_child(_flock)
	# a darker hour than the one in which he came
	_air = _field.air().duplicate()
	_air.background_energy_multiplier *= 0.52
	_air.ambient_light_energy *= 0.62
	_air.fog_light_energy *= 0.42
	_air.adjustment_enabled = true
	_air.adjustment_saturation *= 0.72
	var sun: DirectionalLight3D = _field.get_node(^"Sun")
	sun.light_energy *= 0.55
	sun.light_color = sun.light_color.lerp(Color(1.0, 0.62, 0.38), 0.45)
	for i: int in CROWS.size():
		var crow: Crow = Crow.new()
		crow.beat = i * 1.37
		_castle.add_child(crow)
		crow.position = CROWS[i]
		crow.rotation.y = 0.5 + i * 0.4
		_crows.append(crow)


func _shots() -> Array[Array]:
	return SHOTS


func _length() -> float:
	return LENGTH


## It ends in the dark and not in the lens of the game.
func _homing() -> float:
	return 0.1


func _see(now: float) -> void:
	_go_out(now >= TURN)
	super(now)


func _place(where: Vector3) -> Vector3:
	return _castle.to_global(where) if _is_out else _lobby.to_global(where)


## Only one of the two places is there.
func _go_out(is_out: bool) -> void:
	if _is_out == is_out:
		return
	_is_out = is_out
	_lobby.visible = not is_out
	if is_out:
		_field.wake(_player)
	else:
		_field.sleep()
	_eye.far = Main.FIELD_SIGHT if is_out else _near_sight
	if _world != null:
		_world.environment = _air if is_out else _lobby.air()
	if is_running or is_done:
		_music.set_ambience(&"amb_court" if is_out else _lobby.ambience)


func _process(delta: float) -> void:
	super(delta)
	if not is_running or _is_leaving:
		return
	var dip: float = 1.0 - clampf(absf(clock - TURN) / DIP, 0.0, 1.0)
	_layer.black = maxf(maxf(_layer.black, dip), smoothstep(LENGTH - 1.0, LENGTH - 0.15, clock))


func _tick(_delta: float) -> void:
	var from: float = NAME_FROM if clock < TURN else TITLE
	var to: float = NAME_TO if clock < TURN else TITLE_END
	_write(_lobby.place if clock < TURN else &"HUNT_TITLE", &"" if clock < TURN else &"HUNT_LINE")
	_layer.title_shown = smoothstep(from, from + 0.9, clock) * (1.0 - smoothstep(to - 0.8, to, clock))
	_layer.title_age = maxf(clock - from, 0.0)
	if _passed(LIGHTS):
		_lobby.parts.light_up(king, _effects)
		_shaken = 0.35
	if _passed(FLY):
		_sound("res://assets/audio/opening/crows.wav", -4.0)
		for crow: Crow in _crows:
			crow.fly()
	if _passed(TITLE):
		_sound("res://assets/audio/opening/bell.wav", -6.0)
	_flock.show_at(clock - FLY - 0.5)


func _write(title: StringName, line: StringName) -> void:
	if _title == title:
		return
	_title = title
	_layer.write(tr(title), tr(line) if line != &"" else "", true)


func _sound(file: String, decibels: float) -> void:
	var sound: AudioStreamPlayer = AudioStreamPlayer.new()
	sound.stream = load(file)
	sound.volume_db = decibels
	sound.bus = &"SFX"
	add_child(sound)
	sound.play()


func _settle() -> void:
	_go_out(false)
	_lobby.parts.show_parts([king])
	_field.queue_free()
	_layer.write(tr(&"GAME_NAME"), "")
	if not _is_leaving:
		_layer.black = 1.0
		_layer.create_tween().tween_property(_layer, ^"black", 0.0, 0.8)
