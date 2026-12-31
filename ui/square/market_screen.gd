class_name MarketScreen
extends SquareScreen
## Spare potions, and tonics for the next way out.


func _name() -> StringName:
	return &"SQUARE_MERCHANT"


func _count() -> int:
	return Market.WARES.size()


func _do(index: int) -> StringName:
	return &"coin_pile" if Session.buy(Market.WARES.keys()[index]) else &"ui_denied"


func _fill() -> void:
	_about.text = tr(&"MARKET_ABOUT")
	for i: int in rows.size():
		var id: StringName = Market.WARES.keys()[i]
		var ware: Dictionary = Market.WARES[id]
		var about: String = tr(ware["about"])
		if id == Market.POTION:
			about = about % [Session.spare_potions, Market.MOST_POTIONS]
		var side: String = tr(&"GOLD_AMOUNT") % Hud.thousands(ware["price"])
		if Session.is_stocked(id):
			side = tr(&"WARE_FULL" if id == Market.POTION else &"WARE_ACTIVE")
		rows[i].tell(tr(ware["title"]), about, side, not Session.is_stocked(id) and Session.gold >= int(ware["price"]))
