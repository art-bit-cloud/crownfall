class_name InventoryScreen
extends GameScreen
## The hero in the middle, what he wears on the left and the bag on the right. One button still solves everything.
## The places are the ones of the drawing, 1920 x 1080. On a wider picture each side keeps to its edge.

const PAGE: Vector2 = Vector2(1920, 1080)
const ART: String = "res://assets/ui/inventory/"
const GOLD: Color = Color(0.9, 0.74, 0.45)
const SOFT: Color = Color(0.76, 0.73, 0.66)
const GAIN: Color = Color(0.6, 0.92, 0.75)
const BAG_COLUMNS: int = 5
const BAG_FROM: Vector2 = Vector2(1346, 230)
const BAG_STEP: Vector2 = Vector2(105, 91)

var effects: Effects

var _stage: HeroStage = HeroStage.new()
var _left: Control
var _right: Control
var _stats: Label
var _hero_name: Label
var _turn_hint: Label
var _bag_count: Label
var _bag_empty: Label
var _equipped: Control
var _looks: Control
var _bag: Control
var _details: Control
var _best_button: Button
var _close_button: Button


func _ready() -> void:
	var night: ColorRect = ColorRect.new()
	night.color = Color(0.03, 0.035, 0.05)
	night.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(night)
	add_child(_stage)
	_left = _side(0.0)
	_right = _side(1.0)
	_build_top()
	_title(_left, &"EQUIPPED", Vector2(74, 166), 540.0)
	_title(_left, &"LOOK_TITLE", Vector2(74, 618), 540.0)
	_title(_right, &"BAG", Vector2(1347, 166), 1750.0)
	_equipped = _group(_left)
	_looks = _group(_left)
	_bag = _group(_right)
	_details = _group(_right)
	_bag_count = _text(_right, "", Rect2(1700, 170, 154, 36), 26, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_bag_empty = _wrapped(_right, &"BAG_EMPTY", Rect2(1406, 345, 390, 130), 26, SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	_best_button = _wide_button(&"EQUIP_BEST", "button_best", Rect2(1344, 990, 304, 64), _on_best_pressed)
	_best_button.add_theme_color_override(&"font_color", Color(1.0, 0.87, 0.62))
	_close_button = _wide_button(&"CLOSE", "button", Rect2(1681, 990, 176, 64), go_back)
	_build_name()
	Settings.device_changed.connect(_tell_turn)


## The words leave when he comes near.
func _process(_delta: float) -> void:
	_hero_name.modulate.a = clampf(1.0 - _stage.nearness() * 3.0, 0.0, 1.0)
	_turn_hint.modulate.a = _hero_name.modulate.a


func opened() -> void:
	effects.play(&"inventory_open")
	_stage.face_front()
	_refresh()


func first_focus() -> Control:
	return _best_button if not _best_button.disabled else _equipped.get_child(0) as Control


func hints() -> Array[Array]:
	return [[&"ui_accept", &"HINT_SELECT"], [&"ui_cancel", &"HINT_BACK"]]


func _refresh() -> void:
	_stage.show_hero()
	_hero_name.text = Session.hero.name_key
	_tell_turn()
	_stats.text = "%s  %d     ◆     %s  %s     ◆     %s  %s" % [tr(&"STAT_LEVEL"), Session.level,
			tr(&"STAT_ATTACK"), Hud.thousands(roundi(Session.get_attack())), tr(&"STAT_LIFE"), Hud.thousands(Session.get_max_health())]
	for group: Control in [_equipped, _bag]:
		_clear(group)
	for slot: int in ItemData.SLOT_NAMES.size():
		_add_equipped(slot)
	var bag: Array[ItemInstance] = Session.inventory.bag.duplicate()
	bag.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return Session.inventory.gain(a) > Session.inventory.gain(b))
	_bag_count.text = tr(&"BAG_COUNT") % [bag.size(), Inventory.BAG_SIZE]
	_bag_empty.visible = bag.is_empty()
	_bag.modulate.a = 0.35 if bag.is_empty() else 1.0
	for i: int in Inventory.BAG_SIZE:
		var item: ItemInstance = bag[i] if i < bag.size() else null
		var tile: ItemTile = ItemTile.for_item(item, 88.0)
		tile.position = BAG_FROM + Vector2(i % BAG_COLUMNS, floori(float(i) / BAG_COLUMNS)) * BAG_STEP
		if item != null:
			tile.is_better = true
			tile.pressed.connect(_on_item_pressed.bind(item))
			_tell_when_seen(tile, _tell.bind(item))
		_bag.add_child(tile)
	_refresh_looks()
	_best_button.disabled = bag.is_empty()
	_best_button.modulate.a = 0.45 if bag.is_empty() else 1.0
	_tell(bag[0] if not bag.is_empty() else Session.inventory.equipped[ItemData.Slot.WEAPON])
	_link()


## The arrows walk by rows: down and up keep to the same side of the page, and only left and right cross to the other one.
func _link() -> void:
	var left: Array[Array] = _rows([_equipped, _looks])
	var right: Array[Array] = _rows([_bag])
	right.append([_close_button] if _best_button.disabled else [_best_button, _close_button])
	for side: Array[Array] in [left, right] as Array[Array]:
		var other: Array[Array] = right if side == left else left
		for row: int in side.size():
			for at: int in side[row].size():
				var button: Button = side[row][at]
				_lead(button, SIDE_TOP, _beside(side[row - 1], button) if row > 0 else button)
				_lead(button, SIDE_BOTTOM, _beside(side[row + 1], button) if row < side.size() - 1 else button)
				var before: Button = side[row][at - 1] if at > 0 else button
				var after: Button = side[row][at + 1] if at < side[row].size() - 1 else button
				if side == right and before == button:
					before = _level(other, button).back()
				if side == left and after == button:
					after = _level(other, button).front()
				_lead(button, SIDE_LEFT, before)
				_lead(button, SIDE_RIGHT, after)


## What takes the focus in these groups, from the top to the bottom and from the left to the right.
## One that is off for now keeps its place, or the arrow would go to the side.
func _rows(groups: Array[Control]) -> Array[Array]:
	var rows: Array[Array] = []
	for group: Control in groups:
		for child: Node in group.get_children():
			var button: Button = child as Button
			if button == null or button.focus_mode == Control.FOCUS_NONE:
				continue
			if rows.is_empty() or not is_equal_approx((rows.back()[0] as Button).position.y, button.position.y):
				rows.append([])
			rows.back().append(button)
	return rows


func _lead(button: Button, side: Side, to: Button) -> void:
	button.set_focus_neighbor(side, button.get_path_to(to))


## The one of the row that begins nearest below or above the beginning of this one.
func _beside(row: Array, button: Button) -> Button:
	return row.reduce(func(best: Button, one: Button) -> Button:
		return one if absf(one.position.x - button.position.x) < absf(best.position.x - button.position.x) else best)


## The row of the other side at the same height.
func _level(rows: Array[Array], button: Button) -> Array:
	var middle: float = button.position.y + button.size.y * 0.5
	return rows.reduce(func(best: Array, row: Array) -> Array:
		var far: Callable = func(one: Button) -> float: return absf(one.position.y + one.size.y * 0.5 - middle)
		return row if far.call(row[0]) < far.call(best[0]) else best)


func _add_equipped(slot: int) -> void:
	var item: ItemInstance = Session.inventory.equipped[slot]
	var row: Button = Button.new()
	row.name = ItemData.SLOT_KEYS[slot]
	row.position = Vector2(74, 230 + 119 * slot)
	row.size = Vector2(470, 114)
	_paint_row(row)
	var tile: ItemTile = ItemTile.for_item(item, 90.0)
	tile.focus_mode = Control.FOCUS_NONE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.position = Vector2(11, 12)
	row.add_child(tile)
	_text(row, ItemData.SLOT_NAMES[slot], Rect2(119, 12, 330, 30), 21, SOFT)
	if item == null:
		_text(row, &"EMPTY", Rect2(119, 42, 330, 36), 27, SOFT, HORIZONTAL_ALIGNMENT_LEFT, true)
	else:
		_text(row, item.name_key(), Rect2(119, 40, 338, 38), 27, _ink(item.rarity), HORIZONTAL_ALIGNMENT_LEFT, true)
		_rarity_line(row, item, Rect2(119, 79, 200, 28))
		_text(row, tr(&"POWER") % item.power, Rect2(309, 78, 148, 30), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		_tell_when_seen(row, _tell.bind(item))
	_equipped.add_child(row)


## The look of the weapon and the slot of the wings.
func _refresh_looks() -> void:
	_clear(_looks)
	var look: GearData = Session.weapon_look()
	var plain: StringName = &"LOOK_PLAIN_ITEM" if Session.hero.shows_weapon else &"LOOK_PLAIN_FISTS"
	var weapon: Button = Button.new()
	weapon.name = "Weapon"
	weapon.position = Vector2(74, 670)
	var hats: Array = Session.GEAR.of_kind(GearData.Kind.HAT).filter(Session.is_open)
	# the hat takes the end of the row only when there is one to wear
	var wide: float = 470.0 if hats.is_empty() else 366.0
	weapon.size = Vector2(wide, 94)
	_paint_row(weapon)
	var picture: ItemTile = ItemTile.new()
	picture.size = Vector2(76, 76)
	picture.position = Vector2(9, 9)
	picture.focus_mode = Control.FOCUS_NONE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.picture = look.icon if look != null else ItemArt.of(Session.inventory.equipped[ItemData.Slot.WEAPON])
	weapon.add_child(picture)
	_text(weapon, &"LOOK_WEAPON", Rect2(101, 14, wide - 120.0, 28), 21, SOFT)
	_text(weapon, look.name_key if look != null else plain, Rect2(101, 43, wide - 120.0, 38), 27, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	if Session.open_looks().size() + int(Session.hero.has_plain_look) > 1:
		weapon.pressed.connect(_change.bind(Session.change_look, "Weapon"))
	if look != null:
		_tell_when_seen(weapon, _tell_look.bind(look))
	_looks.add_child(weapon)
	if not hats.is_empty():
		_add_hat(hats[0] if Session.hat == null else Session.hat)
	_text(_looks, &"SLOT_WINGS", Rect2(74, 780, 200, 32), 23, SOFT)
	_text(_looks, Session.wings.name_key if Session.wings != null else &"WINGS_NONE", Rect2(244, 777, 282, 36), 25, Color(0.76, 0.87, 1.0), HORIZONTAL_ALIGNMENT_RIGHT, true)
	var choices: Array[GearData] = [null]
	choices.append_array(Session.GEAR.of_kind(GearData.Kind.WINGS))
	for i: int in choices.size():
		var wings: GearData = choices[i]
		var tile: ItemTile = ItemTile.new()
		tile.name = String(wings.id) if wings != null else "NoWings"
		tile.size = Vector2(88, 88)
		tile.position = Vector2(73 + 121 * i, 822)
		tile.picture = wings.icon if wings != null else load(ART + "none.png") as Texture2D
		tile.fills = true
		tile.has_frame = wings != null
		tile.is_on = wings == Session.wings
		tile.pressed.connect(_change.bind(Session.wear_wings.bind(wings), String(tile.name)))
		if wings != null:
			_tell_when_seen(tile, _tell_look.bind(wings))
		_looks.add_child(tile)
	var show_button: Button = _switch(&"WINGS_SHOW", Vector2(74, 926), 230.0, Session.wings != null and not Session.hides_wings, func(on: bool) -> void: Session.hide_wings(not on), "Hide")
	show_button.disabled = Session.wings == null
	show_button.modulate.a = 0.45 if show_button.disabled else 1.0
	_switch(&"GEAR_EFFECTS", Vector2(317, 926), 227.0, Session.shows_gear_effects, Session.show_gear_effects, "Effects")


func _add_hat(hat: GearData) -> void:
	var tile: ItemTile = ItemTile.new()
	tile.name = "Hat"
	tile.size = Vector2(94, 94)
	tile.position = Vector2(450, 670)
	tile.picture = hat.icon
	tile.is_on = Session.hat != null
	tile.pressed.connect(_change.bind(Session.change_hat, "Hat"))
	_tell_when_seen(tile, _tell_look.bind(hat))
	_looks.add_child(tile)


func _switch(key: StringName, place: Vector2, wide: float, is_on: bool, change: Callable, cell_name: String) -> Button:
	var button: Button = Button.new()
	button.name = cell_name
	button.position = place
	button.size = Vector2(wide, 48)
	_paint_row(button, false)
	var box: TextureRect = _picture("box_on" if is_on else "box", Rect2(8, 9, 30, 30))
	button.add_child(box)
	_text(button, key, Rect2(50, 8, wide - 56, 32), 23, Color.WHITE)
	button.pressed.connect(_change.bind(change.bind(not is_on), cell_name))
	_looks.add_child(button)
	return button


## The buttons are made again, so the focus returns to the same one.
func _change(action: Callable, cell_name: String) -> void:
	action.call()
	effects.play(&"equip")
	_refresh()
	(_looks.get_node(cell_name) as Button).grab_focus()


## What it is and what changes. A better one is set beside the one in use.
func _tell(item: ItemInstance) -> void:
	_clear(_details)
	_details.add_child(_picture("details", Rect2(1343, 612, 514, 362)))
	if item == null:
		return
	var tile: ItemTile = ItemTile.for_item(item, 85.0)
	tile.focus_mode = Control.FOCUS_NONE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.position = Vector2(1366, 633)
	_details.add_child(tile)
	_text(_details, item.name_key(), Rect2(1468, 636, 366, 42), 31, _ink(item.rarity), HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(_details, "%s  ·  %s" % [tr(ItemData.SLOT_NAMES[item.data.slot]), item.kind_text()], Rect2(1468, 684, 366, 32), 22, SOFT, HORIZONTAL_ALIGNMENT_LEFT, true)
	var now: ItemInstance = Session.inventory.equipped[item.data.slot]
	if item == now:
		_text(_details, &"ITEM_NOW", Rect2(1374, 762, 200, 30), 21, SOFT)
		_text(_details, tr(&"POWER") % item.power, Rect2(1374, 796, 440, 50), 37, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	else:
		_text(_details, &"ITEM_NOW", Rect2(1374, 762, 130, 30), 21, SOFT)
		_text(_details, str(Session.inventory.equipped_power(item.data.slot)), Rect2(1374, 796, 110, 50), 37, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		_details.add_child(_picture("arrow", Rect2(1490, 812, 34, 22)))
		_text(_details, &"ITEM_NEW", Rect2(1547, 762, 130, 30), 21, SOFT)
		_text(_details, str(item.power), Rect2(1545, 796, 110, 50), 37, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		_text(_details, tr(&"POWER_GAIN") % Session.inventory.gain(item), Rect2(1650, 798, 180, 46), 30, GAIN, HORIZONTAL_ALIGNMENT_RIGHT)
	_story(item.story_key())


func _tell_look(gear: GearData) -> void:
	_clear(_details)
	_details.add_child(_picture("details", Rect2(1343, 612, 514, 362)))
	var tile: ItemTile = ItemTile.new()
	tile.size = Vector2(85, 85)
	tile.position = Vector2(1366, 633)
	tile.focus_mode = Control.FOCUS_NONE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.picture = gear.icon
	_details.add_child(tile)
	_text(_details, gear.name_key, Rect2(1468, 636, 366, 42), 31, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(_details, &"LOOK_TITLE", Rect2(1468, 684, 366, 32), 22, SOFT)
	_story(gear.about_key)


func _story(key: StringName) -> void:
	_wrapped(_details, key, Rect2(1375, 872, 456, 84), 23, Color(0.86, 0.82, 0.75), HORIZONTAL_ALIGNMENT_LEFT)


func _on_item_pressed(item: ItemInstance) -> void:
	Session.equip(item)
	_after_equip()


func _on_best_pressed() -> void:
	Session.equip_best()
	_after_equip()


func _after_equip() -> void:
	effects.play(&"equip")
	_refresh()
	if _best_button.disabled:
		_close_button.grab_focus()
	else:
		_best_button.grab_focus()


func _tell_turn() -> void:
	_turn_hint.text = &"HERO_TURN_PAD" if Settings.using_controller else &"HERO_TURN"


## Half of the page that keeps to its edge. The places inside are the ones of the whole page.
func _side(edge: float) -> Control:
	var side: Control = Control.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.anchor_left = edge
	side.anchor_right = edge
	side.anchor_top = 0.5
	side.anchor_bottom = 0.5
	side.offset_left = -PAGE.x * edge
	side.offset_right = PAGE.x * (1.0 - edge)
	side.offset_top = -PAGE.y * 0.5
	side.offset_bottom = PAGE.y * 0.5
	add_child(side)
	return side


func _build_top() -> void:
	_left.add_child(_picture("seal", Rect2(55, 23, 86, 86)))
	_text(_left, &"INVENTORY", Rect2(157, 30, 640, 74), 55, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	_stats = _text(_right, "", Rect2(1060, 44, 797, 48), 28, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, true)
	# Nothing crosses the hero, his blade and his wings.
	for part: Array in [[_left, 60.0], [_right, 1346.0]]:
		var line: ColorRect = ColorRect.new()
		line.color = Color(GOLD, 0.55)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.position = Vector2(part[1], 133)
		line.size = Vector2(514, 2)
		(part[0] as Control).add_child(line)


func _build_name() -> void:
	_hero_name = _text(self, "", Rect2(), 39, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, true, false)
	_turn_hint = _text(self, "", Rect2(), 20, SOFT, HORIZONTAL_ALIGNMENT_CENTER, false, false)
	for row: Array in [[_hero_name, 950.0, 52.0], [_turn_hint, 1006.0, 30.0]]:
		var label: Label = row[0]
		label.anchor_left = 0.5
		label.anchor_right = 0.5
		label.anchor_top = 0.5
		label.anchor_bottom = 0.5
		label.offset_left = -330
		label.offset_right = 330
		label.offset_top = float(row[1]) - PAGE.y * 0.5
		label.offset_bottom = float(row[1]) + float(row[2]) - PAGE.y * 0.5


func _title(side: Control, key: StringName, place: Vector2, line_end: float) -> void:
	var label: Label = _text(side, key, Rect2(place, Vector2(300, 46)), 34, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	var from: float = place.x + label.get_minimum_size().x + 26.0
	var line: ColorRect = ColorRect.new()
	line.color = Color(GOLD, 0.4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = Vector2(from, place.y + 24.0)
	line.size = Vector2(line_end - from, 1)
	side.add_child(line)


func _group(side: Control) -> Control:
	var group: Control = Control.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.size = PAGE
	side.add_child(group)
	return group


func _clear(group: Control) -> void:
	for child: Node in group.get_children():
		group.remove_child(child)
		child.queue_free()


func _tell_when_seen(button: Button, tell: Callable) -> void:
	button.focus_entered.connect(tell)
	button.mouse_entered.connect(tell)


func _picture(file: String, place: Rect2) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.texture = load("%s%s.png" % [ART, file])
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = place.position
	picture.size = place.size
	return picture


## A long text gets smaller letters instead of leaving its place.
func _text(where: Control, text: String, place: Rect2, letters: int, color: Color, side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, is_carved: bool = false, fits: bool = true) -> Label:
	var label: Label = Label.new()
	if is_carved:
		label.theme_type_variation = &"HeadingLabel"
	label.text = text
	label.horizontal_alignment = side
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_font_size_override(&"font_size", letters)
	label.position = place.position
	label.size = place.size
	where.add_child(label)
	if fits and text != "" and is_inside_tree():
		var wide: float = label.get_theme_font(&"font").get_string_size(tr(text), side, -1, letters).x
		if wide > place.size.x:
			label.add_theme_font_size_override(&"font_size", maxi(floori(letters * place.size.x / wide), 14))
			label.size = place.size
	return label


## A text of more than one line. It has to know that before it gets its place.
func _wrapped(where: Control, text: String, place: Rect2, letters: int, color: Color, side: HorizontalAlignment, is_carved: bool = false) -> Label:
	var label: Label = _text(where, "", place, letters, color, side, is_carved)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = text
	label.size = place.size
	return label


func _rarity_line(where: Control, item: ItemInstance, place: Rect2) -> void:
	var icon: RarityIcon = RarityIcon.new()
	icon.rarity = item.rarity
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = place.position + Vector2(0, 7)
	icon.size = Vector2(15, 15)
	where.add_child(icon)
	_text(where, Rarity.NAMES[item.rarity], Rect2(place.position + Vector2(22, 0), place.size - Vector2(22, 0)), 20, _ink(item.rarity))


## The color of the rarity, light enough to be read.
func _ink(rarity: int) -> Color:
	return Rarity.COLORS[rarity].lerp(Color.WHITE, 0.35 if rarity in [Rarity.RARE, Rarity.EPIC] else 0.0)


func _paint_row(button: Button, has_ground: bool = true) -> void:
	var plain: StyleBoxFlat = StyleBoxFlat.new()
	plain.bg_color = Color(0.09, 0.1, 0.14, 0.55 if has_ground else 0.0)
	plain.border_color = Color(GOLD, 0.22 if has_ground else 0.0)
	plain.border_width_bottom = 1
	var lit: StyleBoxFlat = plain.duplicate()
	lit.bg_color = Color(0.2, 0.17, 0.13, 0.6)
	var focus: StyleBoxFlat = StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color(1.0, 0.86, 0.56)
	focus.set_border_width_all(2)
	for style: StringName in [&"normal", &"disabled"]:
		button.add_theme_stylebox_override(style, plain)
	for style: StringName in [&"hover", &"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(style, lit)
	button.add_theme_stylebox_override(&"focus", focus)


func _wide_button(key: StringName, file: String, place: Rect2, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = key
	button.position = place.position
	button.size = place.size
	button.add_theme_font_size_override(&"font_size", 26)
	var plain: StyleBoxTexture = StyleBoxTexture.new()
	plain.texture = load("%s%s.png" % [ART, file])
	var lit: StyleBoxTexture = plain.duplicate()
	lit.modulate_color = Color(1.5, 1.4, 1.25)
	var focus: StyleBoxFlat = StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color(1.0, 0.86, 0.56)
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(10)
	focus.corner_detail = 1
	focus.set_expand_margin_all(4)
	for style: StringName in [&"normal", &"disabled"]:
		button.add_theme_stylebox_override(style, plain)
	for style: StringName in [&"hover", &"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(style, lit)
	button.add_theme_stylebox_override(&"focus", focus)
	button.pressed.connect(action)
	_right.add_child(button)
	return button
