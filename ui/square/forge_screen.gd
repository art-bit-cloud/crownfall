class_name ForgeScreen
extends SquareScreen
## Gold for strength: each reinforcement makes all the equipment 3% stronger, up to one for each level.


func _name() -> StringName:
	return &"SQUARE_FORGE"


func _verb() -> StringName:
	return &"FORGE_VERB"


func _do(_index: int) -> StringName:
	return &"anvil" if Session.reinforce() else &"ui_denied"


func _fill() -> void:
	var limit: int = Formulas.forge_limit(Session.level)
	var is_full: bool = Session.forge >= limit
	var cost: int = Formulas.forge_cost(Session.forge)
	_title(tr(&"FORGE_GEAR"), 186)
	for slot: int in ItemData.SLOT_NAMES.size():
		_show_item(slot, 246.0 + 112.0 * slot, is_full)
	_title(tr(&"FORGE_LEVEL"), 606)
	_text(_drawn, "%d / %d" % [Session.forge, limit], Rect2(LEFT, 652, 120, 44), 32, GOLD, HORIZONTAL_ALIGNMENT_LEFT, true)
	var marks: ForgeMarks = ForgeMarks.new()
	marks.done = Session.forge
	marks.limit = limit
	marks.position = Vector2(LEFT + 130, 652)
	marks.size = Vector2(WIDE - 130, 44)
	_drawn.add_child(marks)
	var attack: int = roundi(Session.get_attack())
	var life: int = Session.get_max_health()
	if not is_full:
		Session.forge += 1
	_show_stat(&"STAT_ATTACK", attack, roundi(Session.get_attack()), LEFT)
	_show_stat(&"STAT_LIFE", life, Session.get_max_health(), LEFT + WIDE * 0.5)
	if not is_full:
		Session.forge -= 1
	var button: Button = _row(Rect2(LEFT, 838, WIDE, 82))
	rows.append(button)
	var plate: StyleBoxTexture = StyleBoxTexture.new()
	plate.texture = load(ART + "button_best.png")
	var lit: StyleBoxTexture = plate.duplicate()
	lit.modulate_color = Color(1.4, 1.3, 1.2)
	for style: StringName in [&"normal", &"disabled"] as Array[StringName]:
		button.add_theme_stylebox_override(style, plate)
	for style: StringName in [&"hover", &"pressed", &"hover_pressed"] as Array[StringName]:
		button.add_theme_stylebox_override(style, lit)
	var focus: StyleBoxFlat = _edge(10)
	focus.set_expand_margin_all(4)
	button.add_theme_stylebox_override(&"focus", focus)
	if is_full:
		_text(button, &"FORGE_FULL", Rect2(24, 0, WIDE - 48, 82), 28, SOFT, HORIZONTAL_ALIGNMENT_CENTER, true)
	else:
		_text(button, &"FORGE_DO", Rect2(78, 0, 360, 82), 30, Color(1.0, 0.87, 0.62) if Session.can_reinforce() else SOFT, HORIZONTAL_ALIGNMENT_LEFT, true)
		_price(button, cost, Rect2(WIDE - 296, 17, 222, 48), 32)
	_text(_drawn, &"FORGE_ABOUT", Rect2(LEFT, 938, WIDE, 34), 22, SOFT, HORIZONTAL_ALIGNMENT_CENTER)


## The piece that he wears, and what the next blow of the hammer gives it.
func _show_item(slot: int, high: float, is_full: bool) -> void:
	var item: ItemInstance = Session.inventory.equipped[slot]
	var ground: ColorRect = ColorRect.new()
	ground.color = Color(0.07, 0.075, 0.1, 0.62)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.position = Vector2(LEFT, high)
	ground.size = Vector2(WIDE, 104)
	_drawn.add_child(ground)
	_line(ground, Vector2(0, 103), WIDE, 0.22)
	ground.add_child(_set_tile(ItemTile.for_item(item, 84.0), Rect2(10, 10, 84, 84)))
	_text(ground, ItemData.SLOT_NAMES[slot], Rect2(114, 14, 330, 30), 21, SOFT)
	if item == null:
		_text(ground, &"EMPTY", Rect2(114, 46, 330, 40), 26, SOFT, HORIZONTAL_ALIGNMENT_LEFT, true)
		return
	_text(ground, item.name_key(), Rect2(114, 46, 350, 40), 26, Rarity.COLORS[item.rarity].lerp(Color.WHITE, 0.3), HORIZONTAL_ALIGNMENT_LEFT, true)
	var now: String = str(_power(item, Session.forge))
	_text(ground, &"FORGE_POWER", Rect2(480, 14, 200, 30), 21, SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	if is_full:
		_text(ground, now, Rect2(480, 46, 200, 40), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, true)
		return
	_text(ground, now, Rect2(480, 46, 80, 40), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, true)
	ground.add_child(_picture(load(ART + "arrow.png"), Rect2(570, 56, 32, 20)))
	_text(ground, str(_power(item, Session.forge + 1)), Rect2(606, 46, 80, 40), 30, GAIN, HORIZONTAL_ALIGNMENT_LEFT, true)


static func _power(item: ItemInstance, forge: int) -> int:
	return roundi(item.power * (1.0 + Formulas.FORGE_GROWTH * forge))


func _show_stat(title: StringName, now: int, then: int, from: float) -> void:
	_text(_drawn, title, Rect2(from, 722, 200, 30), 22, SOFT)
	_text(_drawn, Hud.thousands(now), Rect2(from, 752, 110, 52), 38, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	if then > now:
		_drawn.add_child(_picture(load(ART + "arrow.png"), Rect2(from + 116, 768, 34, 22)))
		_text(_drawn, Hud.thousands(then), Rect2(from + 166, 752, 130, 52), 38, GAIN, HORIZONTAL_ALIGNMENT_LEFT, true)
