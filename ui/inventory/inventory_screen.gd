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
## The slots that are seen on the body, and the text of the skin of each one.
const SKIN_SLOTS: Dictionary[ItemData.Slot, StringName] = {ItemData.Slot.WEAPON: &"SKIN_OF_WEAPON", ItemData.Slot.ARMOR: &"SKIN_OF_ARMOR"}
## The places from the head to the hands, as they are read on the left. The names of the rows are the ones of the slots.
const PLACES: Array[int] = [ItemData.Slot.WEAPON, ItemData.Slot.HELM, ItemData.Slot.ARMOR, ItemData.Slot.GLOVES, ItemData.Slot.MANTLE, ItemData.Slot.AMULET, Inventory.SECOND_AMULET]
const ROW_STEP: float = 61.0
## With the place of the mantle there is one more row, and all are closer.
const TIGHT_STEP: float = 54.0
const LOCK: Texture2D = preload("res://assets/ui/icons/lock.png")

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
## The bag, or in its place the skins of a slot.
var _bag_page: Control
var _skin_page: Control
var _skins: Control
var _skin_count: Label
## The slot whose skins are open. Without one, -1.
var _choosing: int = -1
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
	_bag_page = _group(_right)
	_skin_page = _group(_right)
	_title(_bag_page, &"BAG", Vector2(1347, 166), 1750.0)
	_title(_skin_page, &"SKIN_TITLE", Vector2(1347, 166), 1570.0)
	_equipped = _group(_left)
	_looks = _group(_left)
	_bag = _group(_bag_page)
	_skins = _group(_skin_page)
	_details = _group(_right)
	_skin_count = _text(_skin_page, "", Rect2(1580, 170, 274, 36), 24, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_bag_count = _text(_bag_page, "", Rect2(1700, 170, 154, 36), 26, GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	_bag_empty = _wrapped(_bag_page, &"BAG_EMPTY", Rect2(1406, 345, 390, 130), 26, SOFT, HORIZONTAL_ALIGNMENT_CENTER)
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
	_choosing = -1
	_refresh()


## From the skins back to the bag, and from the bag to the game.
func go_back() -> void:
	if _choosing < 0:
		super()
		return
	var from: String = ItemData.SLOT_KEYS[_choosing]
	_choosing = -1
	_refresh()
	(_looks.get_node("Skin" + from) as Button).grab_focus()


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
	var has_mantles: bool = Session.hero.id in BodyKits.MANTLE_HEROES
	for place: int in PLACES:
		if has_mantles or place != ItemData.Slot.MANTLE:
			_add_equipped(place, has_mantles)
	var bag: Array[ItemInstance] = Session.inventory.bag.filter(func(item: ItemInstance) -> bool: return has_mantles or item.data.slot != ItemData.Slot.MANTLE)
	bag.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return Session.inventory.gain(a) > Session.inventory.gain(b))
	_bag_count.text = tr(&"BAG_COUNT") % [bag.size(), Inventory.BAG_SIZE]
	_bag_empty.visible = bag.is_empty()
	_bag.modulate.a = 0.35 if bag.is_empty() else 1.0
	for i: int in Inventory.BAG_SIZE:
		var item: ItemInstance = bag[i] if i < bag.size() else null
		var tile: ItemTile = ItemTile.for_item(item, 88.0)
		tile.position = BAG_FROM + Vector2(i % BAG_COLUMNS, floori(float(i) / BAG_COLUMNS)) * BAG_STEP
		if item != null:
			tile.is_better = Session.inventory.gain(item) > 0
			tile.pressed.connect(_on_item_pressed.bind(item))
			_tell_when_seen(tile, _tell.bind(item))
		_bag.add_child(tile)
	_refresh_looks()
	_refresh_skins()
	_best_button.disabled = not Session.inventory.has_better()
	_best_button.modulate.a = 0.45 if _best_button.disabled else 1.0
	if _choosing >= 0:
		_tell_skin(_choosing as ItemData.Slot, Session.worn_skin(_choosing as ItemData.Slot))
	else:
		_tell(bag[0] if not bag.is_empty() else Session.inventory.equipped[ItemData.Slot.WEAPON])
	_link()


## The arrows walk by rows: down and up keep to the same side of the page, and only left and right cross to the other one.
func _link() -> void:
	var left: Array[Array] = _rows([_equipped, _looks])
	var right: Array[Array] = _rows([_skins if _choosing >= 0 else _bag])
	right.append([_close_button] if _best_button.disabled or _choosing >= 0 else [_best_button, _close_button])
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


func _add_equipped(place: int, is_tight: bool) -> void:
	var item: ItemInstance = Session.inventory.equipped[place]
	var slot: ItemData.Slot = Inventory.slot_of(place)
	var row: Button = Button.new()
	row.name = ItemData.SLOT_KEYS[slot] + ("_2" if place == Inventory.SECOND_AMULET else "")
	var at: int = PLACES.find(place) - int(not is_tight and place in [ItemData.Slot.AMULET, Inventory.SECOND_AMULET])
	var up: float = 3.0 if is_tight else 0.0
	row.position = Vector2(74, 230 + (TIGHT_STEP if is_tight else ROW_STEP) * at)
	row.size = Vector2(470, 51 if is_tight else 57)
	_paint_row(row)
	var tile: ItemTile = ItemTile.for_item(item, 45.0 if is_tight else 49.0)
	tile.focus_mode = Control.FOCUS_NONE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.position = Vector2(6, 4.0 - up / 3.0)
	row.add_child(tile)
	_text(row, ItemData.SLOT_NAMES[slot], Rect2(68, 3.0 - up, 180, 22), 17, SOFT)
	if item == null:
		_text(row, &"EMPTY", Rect2(68, 23.0 - up, 280, 30), 23, SOFT, HORIZONTAL_ALIGNMENT_LEFT, true)
	else:
		_text(row, item.name_key(), Rect2(68, 23.0 - up, 288, 30), 23, _ink(item.rarity), HORIZONTAL_ALIGNMENT_LEFT, true)
		_text(row, Rarity.NAMES[item.rarity], Rect2(338, 3.0 - up, 122, 22), 17, _ink(item.rarity), HORIZONTAL_ALIGNMENT_RIGHT)
		if item.power > 0:
			_text(row, tr(&"POWER") % item.power, Rect2(358, 24.0 - up, 102, 28), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
		_tell_when_seen(row, _tell.bind(item))
	if SKIN_SLOTS.has(slot):
		var skin: GearSkin = Session.worn_skin(slot)
		if skin != null:
			# The skin lies over the piece, also here.
			var over: ItemTile = _skin_tile(skin, 28.0)
			over.position = Vector2(34, 26.0 - up * 1.5)
			over.focus_mode = Control.FOCUS_NONE
			over.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(over)
		if not Session.skins_of(slot as ItemData.Slot).is_empty():
			row.pressed.connect(_choose_skin.bind(slot))
	if slot == ItemData.Slot.MANTLE and item != null:
		row.pressed.connect(_take_off_mantle)
	_equipped.add_child(row)


## The skins over the pieces and the slot of the wings.
func _refresh_looks() -> void:
	_clear(_looks)
	for slot: ItemData.Slot in SKIN_SLOTS:
		_add_skin_row(slot, 664.0 + 55.0 * SKIN_SLOTS.keys().find(slot))
	_text(_looks, &"SLOT_WINGS", Rect2(74, 780, 200, 32), 23, SOFT)
	_text(_looks, Session.wings.name_key if Session.wings != null else &"WINGS_NONE", Rect2(244, 777, 282, 36), 25, Color(0.76, 0.87, 1.0), HORIZONTAL_ALIGNMENT_RIGHT, true)
	var choices: Array[GearData] = [null]
	choices.append_array(Session.GEAR.of_kind(GearData.Kind.WINGS))
	# the hat ends the row, only when there is one to wear
	var hats: Array = Session.GEAR.of_kind(GearData.Kind.HAT).filter(Session.is_open)
	for i: int in choices.size():
		var wings: GearData = choices[i]
		var tile: ItemTile = ItemTile.new()
		tile.name = String(wings.id) if wings != null else "NoWings"
		tile.size = Vector2.ONE * 88
		tile.position = Vector2(73 + (121 if hats.is_empty() else 92) * i, 822)
		tile.picture = wings.icon if wings != null else load(ART + "none.png") as Texture2D
		tile.fills = true
		tile.has_frame = wings != null
		tile.is_on = wings == Session.wings
		tile.pressed.connect(_change.bind(Session.wear_wings.bind(wings), String(tile.name)))
		if wings != null:
			_tell_when_seen(tile, _tell_look.bind(wings))
		_looks.add_child(tile)
	if not hats.is_empty():
		_add_hat(hats[0] if Session.hat == null else Session.hat)
	var show_button: Button = _switch(&"WINGS_SHOW", Vector2(74, 926), 230.0, Session.wings != null and not Session.hides_wings, func(on: bool) -> void: Session.hide_wings(not on), "Hide")
	show_button.disabled = Session.wings == null
	show_button.modulate.a = 0.45 if show_button.disabled else 1.0
	_switch(&"GEAR_EFFECTS", Vector2(317, 926), 227.0, Session.shows_gear_effects, Session.show_gear_effects, "Effects")


## In the row of the wings. Each press brings the next hat that he has.
func _add_hat(hat: GearData) -> void:
	var tile: ItemTile = ItemTile.new()
	tile.name = "Hat"
	tile.size = Vector2.ONE * 88
	tile.position = Vector2(456, 822)
	tile.picture = hat.icon
	tile.is_on = Session.hat != null
	tile.pressed.connect(_change.bind(Session.change_hat, "Hat"))
	_tell_when_seen(tile, _tell_look.bind(hat))
	_looks.add_child(tile)


func _add_skin_row(slot: ItemData.Slot, top: float) -> void:
	var skin: GearSkin = Session.worn_skin(slot)
	var row: Button = Button.new()
	row.name = "Skin" + ItemData.SLOT_KEYS[slot]
	row.position = Vector2(74, top)
	row.size = Vector2(470, 51)
	_paint_row(row)
	# The letters are measured with the theme, and only the tree knows it.
	_looks.add_child(row)
	_text(row, SKIN_SLOTS[slot], Rect2(12, 9, 170, 32), 21, SOFT)
	var has_choice: bool = not Session.skins_of(slot).is_empty()
	_text(row, skin.name_key() if skin != null else &"SKIN_NONE" if has_choice else &"SKIN_NO_CHOICE", Rect2(188, 7, 226 if has_choice else 266, 36), 25,
			Color.WHITE if skin != null else SOFT, HORIZONTAL_ALIGNMENT_RIGHT, true)
	if has_choice:
		row.add_child(_picture("arrow", Rect2(428, 16, 28, 18)))
		row.pressed.connect(_choose_skin.bind(slot))
		_tell_when_seen(row, _tell_skin.bind(slot, skin))
	else:
		row.focus_mode = Control.FOCUS_NONE
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _skin_tile(skin: GearSkin, side: float) -> ItemTile:
	var tile: ItemTile = ItemTile.new()
	tile.size = Vector2.ONE * side
	tile.picture = skin.icon() if skin != null else load(ART + "none.png") as Texture2D
	return tile


## Opens the skins of a slot in the place of the bag.
func _choose_skin(slot: int) -> void:
	_choosing = slot
	effects.play(&"ui_move")
	_refresh()
	_focus_worn()


func _focus_worn() -> void:
	var worn: GearSkin = Session.worn_skin(_choosing as ItemData.Slot)
	(_skins.get_node(String(worn.id) if worn != null else "NoSkin") as Button).grab_focus()


func _refresh_skins() -> void:
	_clear(_skins)
	_bag_page.visible = _choosing < 0
	_skin_page.visible = _choosing >= 0
	_best_button.visible = _choosing < 0
	_close_button.text = &"CLOSE" if _choosing < 0 else &"HINT_BACK"
	if _choosing < 0:
		return
	var slot: ItemData.Slot = _choosing as ItemData.Slot
	var known: Array[GearSkin] = Session.skins_of(slot)
	var worn: GearSkin = Session.worn_skin(slot)
	_skin_count.text = tr(&"SKIN_COUNT") % [tr(SKIN_SLOTS[slot]), known.filter(Session.has_skin).size(), known.size()]
	var choices: Array[GearSkin] = [null]
	choices.append_array(known)
	# Big pictures while they fit in two rows.
	var columns: int = 3 if choices.size() <= 6 else BAG_COLUMNS
	var step: Vector2 = Vector2(174, 176) if columns == 3 else BAG_STEP
	for i: int in choices.size():
		var skin: GearSkin = choices[i]
		var tile: ItemTile = _skin_tile(skin, 162.0 if columns == 3 else 88.0)
		tile.name = String(skin.id) if skin != null else "NoSkin"
		tile.position = BAG_FROM + Vector2(i % columns, floori(float(i) / columns)) * step
		tile.is_on = skin == worn
		if skin != null and not Session.has_skin(skin):
			tile.dims = true
			var lock: TextureRect = TextureRect.new()
			lock.texture = LOCK
			lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lock.modulate = Color(1.7, 1.55, 1.3)
			lock.size = Vector2.ONE * tile.size.x * 0.3
			lock.position = (tile.size - lock.size) * 0.5
			tile.add_child(lock)
		tile.pressed.connect(_on_skin_pressed.bind(skin))
		_tell_when_seen(tile, _try_skin.bind(slot, skin))
		_skins.add_child(tile)


func _on_skin_pressed(skin: GearSkin) -> void:
	if skin != null and not Session.has_skin(skin):
		effects.play(&"ui_back")
		return
	Session.wear_skin(_choosing as ItemData.Slot, skin)
	effects.play(&"equip")
	_refresh()
	_focus_worn()


## He shows it at once, even one that is still locked. Nothing changes until it is chosen.
func _try_skin(slot: ItemData.Slot, skin: GearSkin) -> void:
	var sheet: HeroSheet = Session.sheet()
	sheet.put_on(slot, skin)
	_stage.show_hero(sheet)
	_tell_skin(slot, skin)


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
	var gain: int = item.power - Session.inventory.equipped_power(item.data.slot)
	var told: Array[GearText] = GearText.of(item, Session.hero, Session.inventory)
	# With something to tell, the numbers go up and get smaller.
	var top: float = 762.0 if told.is_empty() else 735.0
	var high: float = 34.0 if told.is_empty() else 20.0
	var letters: int = 37 if told.is_empty() else 30
	if not item.data.has_power():
		if Session.inventory.equipped.has(item):
			_text(_details, &"ITEM_NOW", Rect2(1374, top, 440, 30), 21, SOFT)
	elif Session.inventory.equipped.has(item):
		_text(_details, &"ITEM_NOW", Rect2(1374, top, 200, 30), 21, SOFT)
		_text(_details, tr(&"POWER") % item.power, Rect2(1374, top + high, 440, 50), letters, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	else:
		_text(_details, &"ITEM_NOW", Rect2(1374, top, 130, 30), 21, SOFT)
		_text(_details, str(Session.inventory.equipped_power(item.data.slot)), Rect2(1374, top + high, 110, 50), letters, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		_details.add_child(_picture("arrow", Rect2(1490, top + high + 16.0, 34, 22)))
		_text(_details, &"ITEM_NEW", Rect2(1547, top, 130, 30), 21, SOFT)
		_text(_details, str(item.power), Rect2(1545, top + high, 110, 50), letters, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
		_text(_details, tr(&"POWER_GAIN" if gain > 0 else &"POWER_LOSS") % absi(gain), Rect2(1650, top + high + 2.0, 180, 46), 30 if told.is_empty() else 26, GAIN if gain > 0 else SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	var below: float = 756.0 if not item.data.has_power() else 806.0
	var letters_told: int = 23 if not item.data.has_power() else 20 if told.size() < 2 else 21
	for line: GearText in told:
		var label: Label = _wrapped(_details, line.text, Rect2(1375, below, 456, 0), letters_told, GAIN if line.is_on else Color(0.90, 0.88, 0.82), HORIZONTAL_ALIGNMENT_LEFT)
		label.name = "Power%d" % told.find(line)
		label.size.y = label.get_minimum_size().y
		below += label.size.y + 5.0
	# Both bonuses of a set take the place of its story.
	if told.size() < 2:
		_story(item.story_key())


## What the skin is, and how to get it when it is locked.
func _tell_skin(slot: ItemData.Slot, skin: GearSkin) -> void:
	_clear(_details)
	_details.add_child(_picture("details", Rect2(1343, 612, 514, 362)))
	var tile: ItemTile = _skin_tile(skin, 85.0)
	tile.position = Vector2(1366, 633)
	tile.focus_mode = Control.FOCUS_NONE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_details.add_child(tile)
	var is_locked: bool = skin != null and not Session.has_skin(skin)
	var state: StringName = &"SKIN_LOCKED" if is_locked else &"SKIN_WORN" if Session.worn_skin(slot) == skin else &"SKIN_HAVE"
	_text(_details, skin.name_key() if skin != null else &"SKIN_NONE", Rect2(1468, 636, 366, 42), 31, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(_details, "%s  ·  %s" % [tr(SKIN_SLOTS[slot]), tr(state)], Rect2(1468, 684, 366, 32), 22, GOLD if is_locked else SOFT)
	_wrapped(_details, skin.hint() if is_locked else &"SKIN_KEEPS", Rect2(1374, 758, 456, 84), 24, GOLD if is_locked else SOFT, HORIZONTAL_ALIGNMENT_LEFT)
	_story(skin.about_key() if skin != null else &"SKIN_NONE_ABOUT")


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


## The one that is part of the body is seen again.
func _take_off_mantle() -> void:
	Session.take_off_mantle()
	effects.play(&"equip")
	_refresh()
	(_equipped.get_node("MANTLE") as Button).grab_focus()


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


## The color of the rarity, light enough to be read.
func _ink(rarity: int) -> Color:
	return Rarity.COLORS[rarity].lerp(Color.WHITE, 0.35 if rarity in [Rarity.UNCOMMON, Rarity.EPIC] else 0.15)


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
