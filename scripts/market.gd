class_name Market
extends RefCounted
## What the merchant sells. The camera is for ever. The spare potion stays until it is used; the tonics last one way out, until the hero is back in the square.

const POTION: StringName = &"potion"
## Bought once, and it stays.
const CAMERA: StringName = &"camera"
const MOST_POTIONS: int = 3
const WARES: Dictionary[StringName, Dictionary] = {
	&"potion": {"title": &"WARE_POTION", "short": &"WARE_POTION_SHORT", "about": &"WARE_POTION_ABOUT", "price": 30},
	&"might": {"title": &"WARE_MIGHT", "short": &"WARE_MIGHT_SHORT", "about": &"WARE_MIGHT_ABOUT", "price": 60},
	&"vigor": {"title": &"WARE_VIGOR", "short": &"WARE_VIGOR_SHORT", "about": &"WARE_VIGOR_ABOUT", "price": 60},
	&"wisdom": {"title": &"WARE_WISDOM", "short": &"WARE_WISDOM_SHORT", "about": &"WARE_WISDOM_ABOUT", "price": 50},
	&"camera": {"title": &"WARE_CAMERA", "short": &"WARE_CAMERA_SHORT", "about": &"WARE_CAMERA_ABOUT", "price": 150},
}
const MIGHT: float = 0.12
const VIGOR: float = 0.15
const WISDOM: float = 0.2
