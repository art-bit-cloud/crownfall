class_name BellsScene
extends StoryScene
## The guard of the procession fell, and the bells say who is next. Two staffs of the bishop come out of the ground, each one with
## its toll, and at the third toll the way to him opens between them.
## Places are x and z of the open world around the passage; the height is above the ground there.

const LENGTH: float = 11.0
const TOLLS: Array[float] = [1.2, 3.8, 6.4]
const TITLE: float = 7.0
const TITLE_END: float = 10.0
const SHOTS: Array[Array] = [
	[[0.0, Vector3(-7.4, 0.9, -6.4), Vector3(-3.6, 1.9, -1.2), 48.0], [3.6, Vector3(-6.7, 1.1, -5.4), Vector3(-3.6, 2.3, -1.2), 44.0]],
	[[3.6, Vector3(7.2, 1.0, -6.2), Vector3(3.6, 2.0, -1.2), 46.0], [6.2, Vector3(6.5, 1.2, -5.4), Vector3(3.6, 2.3, -1.2), 42.0]],
	[[6.2, Vector3(0.6, 1.4, -8.0), Vector3(0.0, 2.3, 0.0), 46.0], [LENGTH, Vector3(0.3, 1.9, -12.0), Vector3(0.0, 2.5, 0.0), 50.0]],
]

## Where the two staffs stand, and how long one takes to come up.
const STAFFS: Array[Vector3] = [Vector3(-3.6, 0.0, -1.2), Vector3(3.6, 0.0, -1.2)]
const RISE: float = 0.9

var _staffs: Array[QuestSite] = []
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
	for spot: Vector3 in STAFFS:
		var staff: QuestSite = QuestSite.new()
		# they stay there as long as the way does
		_passage.add_sibling(staff)
		_passage.tree_exiting.connect(staff.queue_free)
		staff.effects = _effects
		staff._plant(Vector3.ZERO)
		staff.hide()
		staff.global_position = _place(spot)
		_staffs.append(staff)
	_layer.write(tr(&"BELLS_TITLE"), tr(&"BELLS_LINE"))
	super()


func _tick(_delta: float) -> void:
	_layer.title_shown = smoothstep(TITLE, TITLE + 0.9, clock) * (1.0 - smoothstep(TITLE_END - 0.8, TITLE_END, clock))
	_layer.title_age = maxf(clock - TITLE, 0.0)
	for i: int in STAFFS.size():
		var up: float = smoothstep(TOLLS[i] - RISE, TOLLS[i], clock)
		_staffs[i].visible = up > 0.0
		_staffs[i].global_position = _place(STAFFS[i] + Vector3.DOWN * 3.3 * (1.0 - up))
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
	for i: int in STAFFS.size():
		if i == number or number >= STAFFS.size():
			_staffs[i].ring(0.9)
	_shaken = 0.25 + 0.25 * number
	var at: Vector3 = _place(Vector3.ZERO)
	_effects.arrival(at if number >= STAFFS.size() else _place(STAFFS[number]), 2.0 + 1.0 * number, QuestSite.AMBER)
	if number == TOLLS.size() - 1:
		_passage.show()
		_effects.quake(at, 2.6, &"gate_open", QuestSite.AMBER)


func _settle() -> void:
	for i: int in STAFFS.size():
		_staffs[i].show()
		_staffs[i].global_position = _place(STAFFS[i])
	_passage.show()
	_layer.write(tr(&"GAME_NAME"), "")
