class_name HauntPlan
extends RefCounted
## Where everything is in the haunted wood, in meters of the wood: the path, its four clearings and who sits in them.
## tools/build_haunt.gd raises the land from here, so a change of the path or of a clearing needs the land built again.

const LAND: Rect2 = Rect2(-128.0, 848.0, 256.0, 288.0)
## Where the hero comes in, and the fog behind him that leads back to the valley.
const START: Vector2 = Vector2(0.0, 893.0)
const GATE: Vector2 = Vector2(0.0, 886.0)
const TRAIL: Array[Vector2] = [Vector2(0, 882), Vector2(2, 898), Vector2(-4, 914), Vector2(-20, 930), Vector2(-30, 944), Vector2(-24, 962), Vector2(-4, 976),
	Vector2(18, 984), Vector2(38, 996), Vector2(40, 1016), Vector2(20, 1030), Vector2(-4, 1036), Vector2(-28, 1046), Vector2(-34, 1062), Vector2(-20, 1078), Vector2(4, 1090)]
## Half of the width of the open ground beside the path.
const TRAIL_ROOM: float = 5.5
## The clearings: middle and radius.
const GLADES: Array[Vector3] = [Vector3(-28, 944, 13), Vector3(34, 994, 15), Vector3(-26, 1048, 14), Vector3(8, 1094, 16)]
## Who gets up in each clearing: metres from its middle, and where it looks, in degrees from its middle. No pair of eyes sees a whole pack:
## the first is all around a wagon; the second, among those who only watch and behind who watches them; the third, in two lines that one walks
## between; the last closes the ring behind the hero.
const PACKS: Array[Array] = [
	[Vector3(-5.5, -5.0, 0), Vector3(6.5, -3.5, 20), Vector3(7.0, 5.0, -15), Vector3(-7.5, 4.0, 10), Vector3(0.5, 8.5, 0)],
	[Vector3(-4.2, 1.2, 180), Vector3(2.0, 3.1, 180), Vector3(-10.0, -6.5, 0), Vector3(10.0, -5.5, 0), Vector3(-9.5, 8.0, 30), Vector3(10.5, 7.0, -20)],
	[Vector3(-5.0, -8.5, 30), Vector3(5.5, -7.5, -30), Vector3(-8.5, 0.0, 0), Vector3(8.5, 1.0, 0), Vector3(-5.5, 8.5, -30), Vector3(5.0, 9.0, 30)],
	[Vector3(0.0, -9.5, 0), Vector3(6.7, -6.7, 0), Vector3(9.5, 0.0, 0), Vector3(6.7, 6.7, 0), Vector3(0.0, 9.5, 0), Vector3(-6.7, 6.7, 0), Vector3(-9.5, 0.0, 0), Vector3(-6.7, -6.7, 0)],
]


## How far a place is from the path, and the same with a side.
static func to_trail(p: Vector2) -> Vector2:
	var best: Vector2 = Vector2(INF, 0.0)
	for i: int in TRAIL.size() - 1:
		var line: Vector2 = TRAIL[i + 1] - TRAIL[i]
		var off: Vector2 = p - TRAIL[i] - line * clampf((p - TRAIL[i]).dot(line) / line.length_squared(), 0.0, 1.0)
		if off.length() < best.x:
			best = Vector2(off.length(), off.length() * (1.0 if line.cross(off) >= 0.0 else -1.0))
	return best


## 0 in the middle of the nearest clearing, 1 at its edge.
static func to_glade(p: Vector2) -> float:
	var best: float = INF
	for glade: Vector3 in GLADES:
		best = minf(best, p.distance_to(Vector2(glade.x, glade.y)) / glade.z)
	return best


## Metres out of the open ground: below 0, one is in it.
static func outside(p: Vector2) -> float:
	var best: float = to_trail(p).x - TRAIL_ROOM
	for glade: Vector3 in GLADES:
		best = minf(best, p.distance_to(Vector2(glade.x, glade.y)) - glade.z)
	return best


static func glade(index: int) -> Vector2:
	return Vector2(GLADES[index].x, GLADES[index].y)


## Where one of a pack sits, and where it looks: an angle around Y with 0 for +Z.
static func seat(pack: int, one: int) -> Vector2:
	return glade(pack) + Vector2(PACKS[pack][one].x, PACKS[pack][one].y)


static func seat_turn(pack: int, one: int) -> float:
	var in_it: Vector3 = PACKS[pack][one]
	return atan2(-in_it.x, -in_it.y) + deg_to_rad(in_it.z)
