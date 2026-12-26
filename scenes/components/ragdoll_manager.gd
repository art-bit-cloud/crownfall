class_name RagdollManager
extends RefCounted
## Shares the few limp bodies that may move at once. The ones near the camera come first.

## Physics layers from here on belong to one body each, so that it touches itself but never another one.
const FIRST_LAYER: int = 20
## Younger than this, a body is probably still in the air and is not stopped to give its place.
const YOUNG_TICKS: int = 45

## Bodies made in one tick. When many die together, the others wait a tick or two in their pose.
const PER_TICK: int = 3

enum Turn { GO, WAIT, NO }

static var _waiting: Array = []
static var _tick: int = -1
static var _made: int = 0
static var _active: Array[RagdollController] = []
static var _corpses: Array[Node3D] = []


static func count() -> int:
	return _active.size()


static func corpses() -> int:
	return _corpses.size()


## Called every tick by who has just died, until it is not WAIT. The nearest ones to the camera go first.
static func turn_of(who: Node3D) -> Turn:
	if not _waiting.has(who):
		_waiting.append(who)
	var rank: int = 0
	var own: float = _distance(who)
	for i: int in range(_waiting.size() - 1, -1, -1):
		var other: Node3D = _waiting[i]
		if not is_instance_valid(other):
			_waiting.remove_at(i)
		elif other != who and _distance(other) < own:
			rank += 1
	var turn: Turn = Turn.GO
	if rank >= PER_TICK or (_tick == Engine.get_physics_frames() and _made >= PER_TICK):
		turn = Turn.WAIT if rank < GameFeel.now().max_ragdolls - _active.size() else Turn.NO
	if turn != Turn.WAIT:
		_waiting.erase(who)
	return turn


static func _distance(who: Node3D) -> float:
	var camera: Camera3D = who.get_viewport().get_camera_3d() if who.is_inside_tree() else null
	return who.global_position.distance_squared_to(camera.global_position) if camera != null else 0.0


## A free place, or -1. The farthest dead body stops where it is when who asks is closer to the camera or matters more.
static func ask(where: Vector3, eye: Vector3, matters: bool) -> int:
	var limit: int = GameFeel.now().max_ragdolls
	if _active.size() >= limit:
		var farthest: RagdollController = null
		var most: float = -1.0 if matters else where.distance_squared_to(eye)
		for doll: RagdollController in _active:
			var away: float = doll.center().distance_squared_to(eye)
			if doll.is_corpse and not doll.matters and doll.age > YOUNG_TICKS and away > most:
				farthest = doll
				most = away
		if farthest == null:
			return -1
		farthest.rest()
	for slot: int in limit:
		if not _active.any(func(doll: RagdollController) -> bool: return doll.slot == slot):
			return slot
	return -1


static func enter(doll: RagdollController) -> void:
	if _tick != Engine.get_physics_frames():
		_tick = Engine.get_physics_frames()
		_made = 0
	_made += 1
	_active.append(doll)


static func leave(doll: RagdollController) -> void:
	_active.erase(doll)


## owner has hurry_away(). With too many of them on the floor, the farthest from the camera leaves first.
static func add_corpse(owner: Node3D) -> void:
	_corpses.append(owner)
	if _corpses.size() > GameFeel.now().max_corpses:
		var farthest: Node3D = _corpses[0]
		for corpse: Node3D in _corpses:
			if _distance(corpse) > _distance(farthest):
				farthest = corpse
		_corpses.erase(farthest)
		farthest.call(&"hurry_away")


static func remove_corpse(owner: Node3D) -> void:
	_waiting.erase(owner)
	_corpses.erase(owner)
