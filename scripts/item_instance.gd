class_name ItemInstance
extends RefCounted
## A rolled item. The .tres in data stays read-only.

var data: ItemData
var rarity: int
var power: int


func _init(p_data: ItemData, p_rarity: int, p_power: int) -> void:
	data = p_data
	rarity = p_rarity
	power = p_power


func recycle_gold() -> int:
	return Rarity.RECYCLE_GOLD[rarity]
