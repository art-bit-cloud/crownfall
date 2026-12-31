class_name Ways
extends RefCounted
## The way over the ground between two places. In the open world a search through every piece costs some 2.5 ms, so it only looks
## at the pieces around the two places (some 0.3 ms), and only a few searches happen in each tick.

const MOST_IN_A_TICK: int = 2
## How far from the straight line the way may go into another piece.
const ROOM: float = 6.0

static var _tick: int = -1
static var _searches: int = 0


## False when the others already used the searches of this tick: who asks keeps the old way and asks again later.
static func has_turn() -> bool:
	return _tick != Engine.get_physics_frames() or _searches < MOST_IN_A_TICK


## Empty where nobody made a map of the ground.
static func find(map: RID, from: Vector3, to: Vector3) -> PackedVector3Array:
	if _tick != Engine.get_physics_frames():
		_tick = Engine.get_physics_frames()
		_searches = 0
	var near: Array[RID] = around(map, from, to)
	if near.is_empty():
		return []
	# the small maps of the hunts have one piece only: there a search costs next to nothing
	if NavigationServer3D.map_get_regions(map).size() > 1:
		_searches += 1
	var asks: NavigationPathQueryParameters3D = NavigationPathQueryParameters3D.new()
	asks.map = map
	asks.start_position = from
	asks.target_position = to
	asks.included_regions = near
	var found: NavigationPathQueryResult3D = NavigationPathQueryResult3D.new()
	NavigationServer3D.query_path(asks, found)
	return found.path


static func around(map: RID, from: Vector3, to: Vector3) -> Array[RID]:
	var near: Array[RID] = []
	var area: Rect2 = Rect2(from.x, from.z, 0.0, 0.0).expand(Vector2(to.x, to.z)).grow(ROOM)
	for region: RID in NavigationServer3D.map_get_regions(map):
		var bounds: AABB = NavigationServer3D.region_get_bounds(region)
		if Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z).intersects(area):
			near.append(region)
	return near
