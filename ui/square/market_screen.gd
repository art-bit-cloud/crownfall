class_name MarketScreen
extends SquareScreen
## Spare potions, and tonics for the next way out. Below the list, what the chosen one does.

const PICTURES: Dictionary[StringName, Texture2D] = {
	&"potion": preload("res://assets/ui/icons/potion.png"),
	&"might": preload("res://assets/ui/market/might.png"),
	&"vigor": preload("res://assets/ui/market/vigor.png"),
	&"wisdom": preload("res://assets/ui/market/wisdom.png"),
	&"relic": preload("res://assets/ui/icons/chest.png"),
	&"camera": preload("res://assets/ui/market/camera.png"),
}

var _details: Control
## What came out of the closed relic that he has just bought.
var _found: ItemInstance


func _name() -> StringName:
	return &"MARKET_NAME"


func _verb() -> StringName:
	return &"MARKET_VERB"


func _do(index: int) -> StringName:
	var id: StringName = Market.WARES.keys()[index]
	_found = null
	if not Session.buy(id):
		return &"ui_denied"
	if id == Market.RELIC:
		_found = Session.relic
		return Rarity.SOUNDS[_found.rarity]
	return &"coin_pile"


func _fill() -> void:
	_title(tr(&"MARKET_WARES"), 186)
	_details = Control.new()
	_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawn.add_child(_details)
	for i: int in Market.WARES.size():
		var id: StringName = Market.WARES.keys()[i]
		var ware: Dictionary = Market.WARES[id]
		var is_stocked: bool = Session.is_stocked(id)
		var row: Button = _row(Rect2(LEFT, 236.0 + 78.0 * i, WIDE, 74))
		var tile: ItemTile = _tile(PICTURES[id], Rect2(10, 5, 64, 64))
		tile.is_on = is_stocked
		row.add_child(tile)
		_text(row, ware["title"], Rect2(92, 2, 390, 38), 27, SOFT if is_stocked else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		_text(row, ware["short"], Rect2(92, 39, 400, 30), 21, GAIN if not is_stocked else SOFT)
		if is_stocked:
			_text(row, _stock_word(id), Rect2(WIDE - 220, 0, 196, 74), 24, SOFT, HORIZONTAL_ALIGNMENT_RIGHT, true)
		else:
			_price(row, Market.price(id, Session.level), Rect2(WIDE - 200, 15, 178, 44))
		row.focus_entered.connect(_tell.bind(id))
		rows.append(row)
	_tell(Market.WARES.keys()[0])


func _tell(id: StringName) -> void:
	for child: Node in _details.get_children():
		_details.remove_child(child)
		child.queue_free()
	var frame: Panel = Panel.new()
	var look: StyleBoxFlat = StyleBoxFlat.new()
	look.bg_color = Color(0.045, 0.05, 0.065, 0.82)
	look.border_color = Color(GOLD, 0.45)
	look.set_border_width_all(1)
	look.set_corner_radius_all(12)
	look.corner_detail = 1
	frame.add_theme_stylebox_override(&"panel", look)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(LEFT, 712)
	frame.size = Vector2(WIDE, 246)
	_details.add_child(frame)
	if id == Market.RELIC and _found != null:
		_tell_found(frame)
		return
	frame.add_child(_picture(PICTURES[id], Rect2(18, 22, 200, 200)))
	_text(frame, Market.WARES[id]["title"], Rect2(240, 24, 436, 46), 32, Color(1.0, 0.9, 0.7), HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(frame, Market.WARES[id]["about"], Rect2(240, 78, 436, 104), 24, Color(0.86, 0.82, 0.75), HORIZONTAL_ALIGNMENT_LEFT, false, true)
	var have: String = tr(&"WARE_HAVE") % [Session.spare_potions, Market.MOST_POTIONS] if id == Market.POTION else tr(&"WARE_LASTS")
	if id == Market.CAMERA:
		have = Settings.with_prompts(tr(&"WARE_FOREVER"))
	if id == Market.RELIC:
		have = tr(&"WARE_RELIC_LEVEL") % Session.level
	_text(frame, have, Rect2(240, 192, 436, 32), 22, GOLD)


## The relic is open.
func _tell_found(frame: Control) -> void:
	var color: Color = Rarity.COLORS[_found.rarity].lerp(Color.WHITE, 0.3)
	frame.add_child(_set_tile(ItemTile.for_item(_found, 180.0), Rect2(28, 32, 180, 180)))
	_text(frame, _found.name_key(), Rect2(240, 24, 436, 84), 32, color, HORIZONTAL_ALIGNMENT_LEFT, true, true)
	_text(frame, _found.kind_text(), Rect2(240, 112, 436, 34), 24, color)
	if _found.power > 0:
		_text(frame, "%s %d" % [tr(&"FORGE_POWER"), _found.power], Rect2(240, 148, 436, 34), 24, Color.WHITE)
	_text(frame, &"WARE_RELIC_KEPT" if Session.inventory.bag.has(_found) else &"WARE_RELIC_MELTED", Rect2(240, 192, 436, 32), 22, GOLD)


func _stock_word(id: StringName) -> StringName:
	return {Market.POTION: &"WARE_FULL", Market.CAMERA: &"WARE_OWNED"}.get(id, &"WARE_ACTIVE")
