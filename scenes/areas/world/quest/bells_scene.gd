class_name BellsScene
extends StoryScene
## The guard of the procession fell, and three bells say who is next. At the third one the way to the bishop opens.
## Places are x and z of the open world around the passage; the height is above the ground there.

const LENGTH: float = 11.0
const TOLLS: Array[float] = [1.2, 3.8, 6.4]
const TITLE: float = 7.0
const TITLE_END: float = 10.0
const SHOTS: Array[Array] = [
	[[0.0, Vector3(5.5, 1.5, -11.0), Vector3(0.0, 3.4, 0.0), 50.0], [3.6, Vector3(4.2, 1.7, -10.0), Vector3(0.0, 3.6, 0.0), 47.0]],
	[[3.6, Vector3(-7.0, 1.0, -7.0), Vector3(0.5, 2.6, 0.0), 44.0], [6.2, Vector3(-6.0, 1.2, -7.4), Vector3(0.5, 2.8, 0.0), 42.0]],
	[[6.2, Vector3(0.6, 1.4, -8.0), Vector3(0.0, 2.3, 0.0), 46.0], [LENGTH, Vector3(0.3, 1.9, -12.0), Vector3(0.0, 2.5, 0.0), 50.0]],
]

var _world: OpenWorld
var _middle: Vector2
var _passage: Passage
var _effects: Effects


func setup(world: OpenWorld, middle: Vector2, passage: Passage, player: Player, effects: Effects, rig: CameraRig, layer: StoryBars) -> void:
	_world = world
	_middle = middle
	_passage = passage
	_player = player
	_effects = effects
	_rig = rig
	_layer = layer


func _shots() -> Array[Array]:
	return SHOTS


func _length() -> float:
	return LENGTH


func _place(where: Vector3) -> Vector3:
	return _world.ground_point(_middle.x + where.x, _middle.y + where.z) + Vector3.UP * where.y


func play() -> void:
	_passage.hide()
	_layer.write(tr(&"BELLS_TITLE"), tr(&"BELLS_LINE"))
	super()


func _tick(_delta: float) -> void:
	_layer.title_shown = smoothstep(TITLE, TITLE + 0.9, clock) * (1.0 - smoothstep(TITLE_END - 0.8, TITLE_END, clock))
	_layer.title_age = maxf(clock - TITLE, 0.0)
	for i: int in TOLLS.size():
		if _passed(TOLLS[i]):
			_toll(i)


func _toll(number: int) -> void:
	var voice: AudioStreamPlayer = AudioStreamPlayer.new()
	voice.stream = GrandBoss.CHIME[&"bell"]
	voice.bus = &"SFX"
	voice.pitch_scale = 0.62 - 0.05 * number
	voice.volume_db = -3.0 + number
	add_child(voice)
	voice.play()
	_shaken = 0.25 + 0.25 * number
	var at: Vector3 = _place(Vector3.ZERO)
	_effects.arrival(at, 2.0 + 1.6 * number, QuestSite.AMBER)
	if number == TOLLS.size() - 1:
		_passage.show()
		_effects.quake(at, 2.6, &"gate_open", QuestSite.AMBER)


func _settle() -> void:
	_passage.show()
	_layer.write(tr(&"GAME_NAME"), "")
