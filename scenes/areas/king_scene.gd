class_name KingScene
extends StoryScene
## The king rises from the throne. Places are those of the court.

const LENGTH: float = 10.2
const RISES: float = 3.0
const ROAR_SECONDS: float = 1.5
const SHOTS: Array[Array] = [
	# over the shoulder of the hero, the court and who waits in it
	[[0.0, Vector3(5.6, 2.3, 15.4), Vector3(3.0, 2.0, 0.0), 50.0], [2.6, Vector3(4.9, 1.9, 11.6), Vector3(3.0, 2.5, -2.0), 44.0]],
	# he gets up
	[[2.6, Vector3(1.0, 1.2, 4.6), Vector3(3.0, 3.6, -3.6), 46.0], [5.3, Vector3(0.4, 1.0, 5.6), Vector3(3.0, 3.2, -1.8), 48.0]],
	# and comes down
	[[5.3, Vector3(6.6, 1.1, 7.0), Vector3(3.0, 2.0, 0.4), 48.0], [LENGTH, Vector3(5.4, 1.5, 9.0), Vector3(3.0, 2.0, 2.6), 46.0]],
]

var _court: ThroneCourt
var _king: FirstKing


func setup(court: ThroneCourt, king: FirstKing, player: Player, rig: CameraRig, layer: StoryBars) -> void:
	_court = court
	_king = king
	_player = player
	_rig = rig
	_layer = layer


func _shots() -> Array[Array]:
	return SHOTS


func _length() -> float:
	return LENGTH


func _place(where: Vector3) -> Vector3:
	return _court.to_global(where)


func _tick(_delta: float) -> void:
	if _passed(RISES):
		_king.rise()
	if _king.is_ready() and clock < LENGTH - 1.5:
		_shaken = maxf(_shaken, 0.12)


func _settle() -> void:
	if not _king.is_ready():
		_king.stand_there()
