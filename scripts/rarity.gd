class_name Rarity
extends RefCounted
## Rarity is always color, shape and sound together (GDD section 6).

enum { COMMON, RARE, EPIC, LEGENDARY }

const WEIGHTS: Array[float] = [76.0, 21.7, 2.0, 0.3]
const NAMES: Array[StringName] = [&"RARITY_COMMON", &"RARITY_RARE", &"RARITY_EPIC", &"RARITY_LEGENDARY"]
const KEYS: Array[String] = ["COMMON", "RARE", "EPIC", "LEGENDARY"]
const SOUNDS: Array[StringName] = [&"drop_common", &"drop_rare", &"drop_epic", &"drop_legendary"]
const COLORS: Array[Color] = [
	Color(0.93, 0.93, 0.9), Color(0.25, 0.58, 1.0), Color(0.72, 0.32, 1.0), Color(1.0, 0.8, 0.16),
]
const RECYCLE_GOLD: Array[int] = [5, 12, 30, 100]
const BEAM_HEIGHT: Array[float] = [0.0, 2.2, 5.0, 40.0]


## Circle, diamond, star and crown, inside a unit circle, y down.
static func shape(rarity: int) -> PackedVector2Array:
	var points: PackedVector2Array = []
	match rarity:
		COMMON:
			for i: int in 20:
				points.append(Vector2.from_angle(TAU * i / 20.0) * 0.8)
		RARE:
			points = [Vector2(0, -1), Vector2(0.75, 0), Vector2(0, 1), Vector2(-0.75, 0)]
		EPIC:
			for i: int in 10:
				points.append(Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * (1.0 if i % 2 == 0 else 0.45))
		_:
			points = [Vector2(-0.9, 0.7), Vector2(-1, -0.6), Vector2(-0.45, 0), Vector2(0, -0.9),
				Vector2(0.45, 0), Vector2(1, -0.6), Vector2(0.9, 0.7)]
	return points
