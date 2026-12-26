class_name InventoryScreen
extends GameScreen
## Three slots, the bag and one button that solves everything. On the left, only what changes the look.

var effects: Effects

@onready var _stats: Label = %Stats
@onready var _equipped: HBoxContainer = %Equipped
@onready var _bag_title: Label = %BagTitle
@onready var _bag: GridContainer = %Bag
@onready var _looks: VBoxContainer = %Looks
@onready var _story: Label = %Story
@onready var _best_button: Button = %BestButton
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_best_button.pressed.connect(_on_best_pressed)
	_close_button.pressed.connect(go_back)


func opened() -> void:
	effects.play(&"inventory_open")
	_refresh()


func first_focus() -> Control:
	return _best_button


func _refresh() -> void:
	_stats.text = tr(&"STATS") % [Session.level, roundi(Session.get_attack()), Session.get_max_health()]
	for child: Node in _equipped.get_children() + _bag.get_children():
		child.get_parent().remove_child(child)
		child.queue_free()
	for slot: int in ItemData.SLOT_NAMES.size():
		var item: ItemInstance = Session.inventory.equipped[slot]
		_equipped.add_child(_cell(item, tr(ItemData.SLOT_NAMES[slot]), Vector2(300, 130)))
	var bag: Array[ItemInstance] = Session.inventory.bag
	_bag_title.text = tr(&"BAG") % [bag.size(), Inventory.BAG_SIZE] if not bag.is_empty() else tr(&"BAG_EMPTY")
	for item: ItemInstance in bag:
		var cell: Button = _cell(item, tr(&"POWER_GAIN") % Session.inventory.gain(item), Vector2(270, 110))
		cell.pressed.connect(_on_item_pressed.bind(item))
		_bag.add_child(cell)
	_refresh_looks()
	_best_button.disabled = bag.is_empty()
	_tell(Session.inventory.equipped[ItemData.Slot.WEAPON])


## The look of the weapon and the slot of the wings.
func _refresh_looks() -> void:
	for child: Node in _looks.get_children():
		_looks.remove_child(child)
		child.queue_free()
	_looks.add_child(_heading(&"LOOK_WEAPON"))
	var look: GearData = Session.weapon_look()
	var plain: StringName = &"LOOK_PLAIN_ITEM" if Session.hero.shows_weapon else &"LOOK_PLAIN_FISTS"
	var weapon: Button = _look_cell(look, plain, false)
	weapon.name = "Weapon"
	if Session.hero.looks.size() + int(Session.hero.has_plain_look) > 1:
		weapon.pressed.connect(_change.bind(Session.change_look, "Weapon"))
	_looks.add_child(weapon)
	_looks.add_child(_heading(&"SLOT_WINGS"))
	var choices: Array[GearData] = [null]
	choices.append_array(Session.GEAR.of_kind(GearData.Kind.WINGS))
	for wings: GearData in choices:
		var cell: Button = _look_cell(wings, &"WINGS_NONE", wings == Session.wings)
		cell.name = String(wings.id) if wings != null else "NoWings"
		cell.pressed.connect(_change.bind(Session.wear_wings.bind(wings), String(cell.name)))
		_looks.add_child(cell)
	var hide_button: Button = _switch(&"WINGS_HIDE", Session.hides_wings, Session.hide_wings, "Hide")
	hide_button.disabled = Session.wings == null
	_looks.add_child(hide_button)
	_looks.add_child(_switch(&"GEAR_EFFECTS", Session.shows_gear_effects, Session.show_gear_effects, "Effects"))


func _heading(key: StringName) -> Label:
	var label: Label = Label.new()
	label.text = key
	label.add_theme_font_size_override(&"font_size", 28)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _look_cell(gear: GearData, empty: StringName, is_on: bool) -> Button:
	var cell: Button = Button.new()
	cell.custom_minimum_size = Vector2(300, 92 if gear != null else 56)
	cell.add_theme_font_size_override(&"font_size", 24)
	cell.text = tr(gear.name_key if gear != null else empty) + ("  ✓" if is_on else "")
	if gear != null:
		cell.icon = gear.icon
		cell.expand_icon = true
		cell.add_theme_constant_override(&"icon_max_width", 80)
		cell.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var about: String = "%s: %s" % [tr(gear.name_key), tr(gear.about_key)]
		cell.focus_entered.connect(_story.set_text.bind(about))
		cell.mouse_entered.connect(_story.set_text.bind(about))
	return cell


func _switch(key: StringName, is_on: bool, change: Callable, cell_name: String) -> Button:
	var button: Button = Button.new()
	button.name = cell_name
	button.custom_minimum_size = Vector2(300, 52)
	button.add_theme_font_size_override(&"font_size", 24)
	button.text = tr(key) % tr(&"YES" if is_on else &"NO")
	button.pressed.connect(_change.bind(change.bind(not is_on), cell_name))
	return button


## The buttons are made again, so the focus returns to the same one.
func _change(action: Callable, cell_name: String) -> void:
	action.call()
	effects.play(&"equip")
	_refresh()
	(_looks.get_node(cell_name) as Button).grab_focus()


func _cell(item: ItemInstance, note: String, cell_size: Vector2) -> Button:
	var cell: Button = Button.new()
	cell.custom_minimum_size = cell_size
	cell.add_theme_font_size_override(&"font_size", 24)
	if item == null:
		cell.text = "%s\n%s" % [note, tr(&"EMPTY")]
		return cell
	cell.text = "%s\n%s\n%s" % [note, tr(item.name_key()), tr(&"POWER") % item.power]
	cell.add_theme_color_override(&"font_color", Rarity.COLORS[item.rarity])
	cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cell.focus_entered.connect(_tell.bind(item))
	cell.mouse_entered.connect(_tell.bind(item))
	var icon: RarityIcon = RarityIcon.new()
	icon.rarity = item.rarity
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2(12, 12)
	icon.size = Vector2(30, 30)
	cell.add_child(icon)
	return cell


func _tell(item: ItemInstance) -> void:
	_story.text = "%s: %s" % [tr(item.name_key()), tr(item.story_key())]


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
