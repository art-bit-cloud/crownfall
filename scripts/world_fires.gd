class_name WorldFires
extends RefCounted
## Where the fires of the open world are: scattered, but always in the same places for everybody. The first one is the camp.
## In the open: beside a pine the branches hide the fire, and on a slope nobody stands well to rest.

const FIRES: Array[Vector2] = [
	Vector2(-22.0, 640.0), Vector2(-222.0, 614.0), Vector2(238.0, 634.0), Vector2(108.0, 790.0),
	Vector2(-94.0, 798.0), Vector2(206.0, 892.0), Vector2(-232.0, 954.0), Vector2(28.0, 982.0),
]


## The fire within reach, or -1.
static func near(at: Vector2, reach: float) -> int:
	for i: int in FIRES.size():
		if at.distance_to(FIRES[i]) < reach:
			return i
	return -1
