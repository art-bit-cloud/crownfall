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

## What stands in the yard: middle, size, turn and height. The cart, the crates, the barrels and the broken crate.
const THINGS: Array[Array] = [
	[Vector2(6.8, 5.4), Vector2(1.7, 2.6), 2.2, 1.4],
	[Vector2(-4.6, 6.6), Vector2(0.9, 1.1), 0.4, 1.4],
	[Vector2(8.6, -7.6), Vector2(0.9, 1.1), 2.0, 1.4],
	[Vector2(-3.5, 7.0), Vector2(0.75, 0.75), 0.0, 1.2],
	[Vector2(-9.4, 6.6), Vector2(0.75, 0.75), 1.2, 1.2],
	[Vector2(-9.2, 5.6), Vector2(0.75, 0.75), 2.2, 1.2],
	[Vector2(7.4, -7.0), Vector2(0.8, 0.8), 0.8, 1.2],
]
const FIRE: Vector2 = Vector2(0.5, 0.4)
const CHEST: Vector2 = Vector2(-4.6, -7.4)


## The outline of everything that the paths of the enemies go around, in the plan.
static func outlines() -> Array[PackedVector2Array]:
	var all: Array[PackedVector2Array] = []
	var boxes: Array[Array] = [[FIRE, Vector2(1.7, 1.7), 0.0], [CHEST, Vector2(1.3, 1.0), 0.0]]
	for wall: Array in SOLID:
		boxes.append([wall[0], wall[1], 0.0])
	for box: Array in boxes + THINGS:
		var outline: PackedVector2Array = []
		for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			# a turn around the vertical goes the other way in the plan
			outline.append((box[0] as Vector2) + (corner * (box[1] as Vector2)).rotated(-float(box[2])))
		all.append(outline)
	return all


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
