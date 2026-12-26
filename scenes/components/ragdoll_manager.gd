class_name RagdollManager
extends RefCounted
## Shares the few limp bodies that may move at once. The ones near the camera come first.

## Physics layers from here on belong to one body each, so that it touches itself but never another one.
const FIRST_LAYER: int = 20
## Younger than this, a body is probably still in the air and is not stopped to give its place.
const YOUNG_TICKS: int = 45

static var _active: Array[RagdollController] = []
static var _corpses: Array[Node3D] = []


static func count() -> int:
	return _active.size()


static func corpses() -> int:
	return _corpses.size()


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
	_active.append(doll)


static func leave(doll: RagdollController) -> void:
	_active.erase(doll)


## owner has hurry_away(). With too many of them on the floor, the oldest leaves first.
static func add_corpse(owner: Node3D) -> void:
	_corpses.append(owner)
	if _corpses.size() > GameFeel.now().max_corpses:
		_corpses.pop_front().call(&"hurry_away")


static func remove_corpse(owner: Node3D) -> void:
	_corpses.erase(owner)
