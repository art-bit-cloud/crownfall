class_name FortPlan
extends RefCounted
## Where the fort of the open world stands and where its walls are. Its front looks to +Z before it turns.
## Used by tools/build_fort.gd, that lays the stones and the paths of the enemies, and by Fort.

const AT: Vector2 = Vector2(-104.0, 537.0)
const YAW: float = 1.64
const FILES: String = "res://assets/map/world/fort/"
## The piece of the world that it stands on.
const PIECE: Vector2i = Vector2i(1, 0)
const FOOT: float = -4.0
const WALL: float = 4.9
const DEEP: float = 1.4
## The gate: half of its width, where the arch starts and its top.
const PASSAGE: Vector3 = Vector3(1.8, 2.9, 4.7)
const FRONT: float = 11.2
## The fallen stretch of the wall of the right side: from, to.
const BREACH: Vector2 = Vector2(3.0, -2.6)
const YARD: float = 10.5
## Middle, size and top of everything that stops who walks. The first ones are the towers.
const SOLID: Array[Array] = [
	[Vector2(-11.0, 9.5), Vector2(4.4, 4.4), 8.0],
	[Vector2(11.0, 9.5), Vector2(4.4, 4.4), 7.0],
	[Vector2(11.0, -9.5), Vector2(4.4, 4.4), 7.4],
	[Vector2(-9.8, -8.6), Vector2(7.2, 7.2), 13.0],
	[Vector2(-4.1, 9.6), Vector2(4.4, 5.4), 9.0],
	[Vector2(4.1, 9.6), Vector2(4.4, 5.4), 9.0],
	[Vector2(-7.55, 9.7), Vector2(3.5, 1.8), WALL],
	[Vector2(7.55, 9.7), Vector2(3.5, 1.8), WALL],
	[Vector2(11.5, 5.4), Vector2(1.8, 4.9), WALL],
	[Vector2(11.5, -5.2), Vector2(1.8, 5.2), WALL],
	[Vector2(1.4, -10.2), Vector2(15.8, 1.8), WALL],
	[Vector2(-11.5, 1.2), Vector2(1.8, 13.4), WALL],
]


## From the plan to the ground of the world.
static func spot(local: Vector2) -> Vector2:
	var turned: Vector3 = Vector3(local.x, 0.0, local.y).rotated(Vector3.UP, YAW)
	return AT + Vector2(turned.x, turned.z)


## From the ground of the world to the plan.
static func local(at: Vector2) -> Vector2:
	var turned: Vector3 = Vector3(at.x - AT.x, 0.0, at.y - AT.y).rotated(Vector3.UP, -YAW)
	return Vector2(turned.x, turned.z)


static func is_inside(at: Vector2) -> bool:
	var here: Vector2 = local(at)
	return absf(here.x) < YARD and here.y < 8.6 and here.y > -9.4
