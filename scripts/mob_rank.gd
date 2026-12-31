class_name MobRank
extends RefCounted
## How rare a wild enemy is: green, blue, golden and red. The rarer, the harder it falls and the more experience and coins it gives.
## The pay always grows more than the health, so that a rare one is worth the danger.

enum { COMMON, UNCOMMON, RARE, EPIC }

const WEIGHTS: Array[float] = [80.0, 15.0, 4.0, 1.0]
const NAMES: Array[StringName] = [&"MOB_COMMON", &"MOB_UNCOMMON", &"MOB_RARE", &"MOB_EPIC"]
const COLORS: Array[Color] = [Color(0.45, 0.80, 0.42), Color(0.32, 0.62, 1.0), Color(1.0, 0.76, 0.22), Color(1.0, 0.20, 0.15)]
const HEALTH: Array[float] = [1.0, 1.6, 2.8, 5.0]
const HARM: Array[float] = [1.0, 1.15, 1.3, 1.5]
const XP: Array[float] = [1.0, 2.5, 6.0, 15.0]
const GOLD: Array[float] = [1.0, 2.0, 5.0, 12.0]


static func roll(rng: RandomNumberGenerator) -> int:
	return rng.rand_weighted(PackedFloat32Array(WEIGHTS))
