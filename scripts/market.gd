class_name Market
extends RefCounted
## What the merchant sells. The spare potion stays until it is used; the tonics last one way out, until the hero is back in the square.

const POTION: StringName = &"potion"
const MOST_POTIONS: int = 3
const WARES: Dictionary[StringName, Dictionary] = {
	&"potion": {"title": &"WARE_POTION", "about": &"WARE_POTION_ABOUT", "price": 30},
	&"might": {"title": &"WARE_MIGHT", "about": &"WARE_MIGHT_ABOUT", "price": 60},
	&"vigor": {"title": &"WARE_VIGOR", "about": &"WARE_VIGOR_ABOUT", "price": 60},
	&"wisdom": {"title": &"WARE_WISDOM", "about": &"WARE_WISDOM_ABOUT", "price": 50},
}
const MIGHT: float = 0.12
const VIGOR: float = 0.15
const WISDOM: float = 0.2
