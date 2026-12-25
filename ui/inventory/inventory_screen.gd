class_name InventoryScreen
extends Control
## Three slots, the bag and one button that solves everything.

signal toggled

var effects: Effects

@onready var _stats: Label = %Stats
@onready var _equipped: HBoxContainer = %Equipped
@onready var _bag_title: Label = %BagTitle
@onready var _bag: GridContainer = %Bag
@onready var _story: Label = %Story
@onready var _best_button: Button = %BestButton
@onready var _close_button: Button = %CloseButton


func _ready() -> void:
	_best_button.pressed.connect(_on_best_pressed)
	_close_button.pressed.connect(set_open.bind(false))


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused != visible:
		return
	if event.is_action_pressed(&"inventory") or (visible and event.is_action_pressed(&"ui_cancel")):
		set_open(not visible)
		get_viewport().set_input_as_handled()


func set_open(open: bool) -> void:
	get_tree().paused = open
	visible = open
	effects.play(&"inventory_open" if open else &"inventory_close")
	toggled.emit()
	if open:
		_refresh()
		_best_button.grab_focus()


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
	_best_button.disabled = bag.is_empty()
	_tell(Session.inventory.equipped[ItemData.Slot.WEAPON])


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
