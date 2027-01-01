class_name MarketScreen
extends SquareScreen
## Spare potions, and tonics for the next way out. Below the list, what the chosen one does.

const PICTURES: Dictionary[StringName, Texture2D] = {
	&"potion": preload("res://assets/ui/icons/potion.png"),
	&"might": preload("res://assets/ui/market/might.png"),
	&"vigor": preload("res://assets/ui/market/vigor.png"),
	&"wisdom": preload("res://assets/ui/market/wisdom.png"),
	&"camera": preload("res://assets/ui/market/camera.png"),
}

var _details: Control


func _name() -> StringName:
	return &"MARKET_NAME"


func _verb() -> StringName:
	return &"MARKET_VERB"


func _do(index: int) -> StringName:
	return &"coin_pile" if Session.buy(Market.WARES.keys()[index]) else &"ui_denied"


func _fill() -> void:
	_title(tr(&"MARKET_WARES"), 186)
	_details = Control.new()
	_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drawn.add_child(_details)
	for i: int in Market.WARES.size():
		var id: StringName = Market.WARES.keys()[i]
		var ware: Dictionary = Market.WARES[id]
		var is_stocked: bool = Session.is_stocked(id)
		var row: Button = _row(Rect2(LEFT, 242.0 + 92.0 * i, WIDE, 86))
		var tile: ItemTile = _tile(PICTURES[id], Rect2(10, 6, 74, 74))
		tile.is_on = is_stocked
		row.add_child(tile)
		_text(row, ware["title"], Rect2(104, 6, 370, 42), 28, SOFT if is_stocked else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		_text(row, ware["short"], Rect2(104, 47, 390, 32), 22, GAIN if not is_stocked else SOFT)
		if is_stocked:
			_text(row, _stock_word(id), Rect2(WIDE - 220, 0, 196, 86), 24, SOFT, HORIZONTAL_ALIGNMENT_RIGHT, true)
		else:
			_price(row, ware["price"], Rect2(WIDE - 200, 21, 178, 44))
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
	frame.add_child(_picture(PICTURES[id], Rect2(18, 22, 200, 200)))
	_text(frame, Market.WARES[id]["title"], Rect2(240, 24, 436, 46), 32, Color(1.0, 0.9, 0.7), HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(frame, Market.WARES[id]["about"], Rect2(240, 78, 436, 104), 24, Color(0.86, 0.82, 0.75), HORIZONTAL_ALIGNMENT_LEFT, false, true)
	var have: String = tr(&"WARE_HAVE") % [Session.spare_potions, Market.MOST_POTIONS] if id == Market.POTION else tr(&"WARE_LASTS")
	if id == Market.CAMERA:
		have = Settings.with_prompts(tr(&"WARE_FOREVER"))
	_text(frame, have, Rect2(240, 192, 436, 32), 22, GOLD)


func _stock_word(id: StringName) -> StringName:
	return {Market.POTION: &"WARE_FULL", Market.CAMERA: &"WARE_OWNED"}.get(id, &"WARE_ACTIVE")
