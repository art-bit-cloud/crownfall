class_name Market
extends RefCounted
## What the merchant sells. The camera is for ever. The spare potion stays until it is used; the tonics last one way out, until the hero is back in the square.

const POTION: StringName = &"potion"
## Bought once, and it stays.
const CAMERA: StringName = &"camera"
## A weapon, an amulet or a piece of armor of the level of the hero. Nobody knows which one before paying.
const RELIC: StringName = &"relic"
const MOST_POTIONS: int = 3
const WARES: Dictionary[StringName, Dictionary] = {
	&"potion": {"title": &"WARE_POTION", "short": &"WARE_POTION_SHORT", "about": &"WARE_POTION_ABOUT", "price": 30},
	&"might": {"title": &"WARE_MIGHT", "short": &"WARE_MIGHT_SHORT", "about": &"WARE_MIGHT_ABOUT", "price": 60},
	&"vigor": {"title": &"WARE_VIGOR", "short": &"WARE_VIGOR_SHORT", "about": &"WARE_VIGOR_ABOUT", "price": 60},
	&"wisdom": {"title": &"WARE_WISDOM", "short": &"WARE_WISDOM_SHORT", "about": &"WARE_WISDOM_ABOUT", "price": 50},
	&"relic": {"title": &"WARE_RELIC", "short": &"WARE_RELIC_SHORT", "about": &"WARE_RELIC_ABOUT", "price": 120},
	&"camera": {"title": &"WARE_CAMERA", "short": &"WARE_CAMERA_SHORT", "about": &"WARE_CAMERA_ABOUT", "price": 150},
}
const MIGHT: float = 0.12
const VIGOR: float = 0.15
const WISDOM: float = 0.2
const RELIC_WEIGHTS: PackedFloat32Array = [30.0, 47.0, 18.0, 5.0]


## What is used up costs more as the hero goes up, in step with the coins that the world gives.
static func price(ware: StringName, level: int) -> int:
	var base: int = WARES[ware]["price"]
	return base if ware == CAMERA else roundi(base * Formulas.gold_growth(level) / 5.0) * 5


static func relic_odds(rng: RandomNumberGenerator) -> DropTable:
	var table: DropTable = DropTable.new()
	table.weights = RELIC_WEIGHTS
	if rng.randf() < 0.5:
		table.piece_chance = 1.0
	else:
		table.item_chance = 1.0
	return table
