class_name WorldAreas
extends RefCounted
## The parts of the open world and the level where each one begins. The enemies of a part have its level or up to SPREAD more.
## A new part is one more line here; the first one that holds the place counts.

const SPREAD: int = 2
const AREAS: Array[Dictionary] = [
	# The hero comes out of the castle near level 4.
	{"id": &"first_wood", "name": &"PLACE_WORLD", "level": 3, "bounds": Rect2(-256.0, 400.0, 512.0, 624.0)},
]


static func at(place: Vector2) -> Dictionary:
	for area: Dictionary in AREAS:
		if (area["bounds"] as Rect2).has_point(place):
			return area
	return AREAS[0]


## raised: what the contracts of the bishop already gave to all of them. They also go up with the hero, and never stay behind him.
static func roll_level(place: Vector2, rng: RandomNumberGenerator, raised: int = 0, hero_level: int = 0) -> int:
	return mini(maxi(int(at(place)["level"]) + raised, hero_level - WorldLevel.BEHIND) + rng.randi_range(0, SPREAD), Formulas.MAX_LEVEL)
