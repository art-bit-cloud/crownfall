class_name ItemCard
extends Control
## Shows a better item for 6 s. One key equips it, without opening a menu. The story stays for the inventory.

const SHOW_SECONDS: float = 6.0
const COMES_IN: float = 0.18
const GOES_OUT: float = 0.15
const SLIDE: float = 16.0
const TIMER: Rect2 = Rect2(16, 146, 426, 5)
const SHINE_SECONDS: float = 0.55
const SOFT: Color = Color(0.76, 0.73, 0.66)
const GAIN: Color = Color(0.6, 0.92, 0.75)

var item: ItemInstance

var _time_left: float = 0.0
var _tile: ItemTile
var _name: Label
var _rarity: Label
var _gain: Label
var _hint: HBoxContainer
var _body: Control = Control.new()
var _timer: ColorRect = ColorRect.new()
## Light in the color of the rarity when the card comes in.
var _shine: ColorRect = ColorRect.new()


func _ready() -> void:
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.size = Vector2(458, 162)
	add_child(_body)
	var panel: TextureRect = TextureRect.new()
	panel.texture = preload("res://assets/ui/inventory/toast.png")
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(panel)
	_name = _label(Rect2(142, 14, 302, 44), 30, &"HeadingLabel", Color.WHITE)
	_rarity = _label(Rect2(142, 66, 302, 30), 21, &"", SOFT)
	_gain = _label(Rect2(142, 99, 170, 40), 28, &"", GAIN)
	_timer.color = Color(0.9, 0.74, 0.45)
	_timer.position = TIMER.position
	_timer.size = TIMER.size
	_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_timer)
	var light: CanvasItemMaterial = CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_shine.material = light
	_shine.position = Vector2(6, 6)
	_shine.size = Vector2(446, 150)
	_shine.z_index = 1
	_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_shine)
	Settings.device_changed.connect(_write_hint)
	hide()


func _process(delta: float) -> void:
	if not visible:
		return
	_time_left -= delta
	_timer.size.x = TIMER.size.x * clampf(_time_left / SHOW_SECONDS, 0.0, 1.0)
	var come: float = clampf((SHOW_SECONDS - _time_left) / COMES_IN, 0.0, 1.0)
	_body.position.x = 0.0 if Settings.reduced_motion else SLIDE * (1.0 - come) * (1.0 - come)
	var shine: float = clampf((SHOW_SECONDS - _time_left) / SHINE_SECONDS, 0.0, 1.0)
	_shine.color.a = 0.55 * (1.0 - shine) * (1.0 - shine)
	_body.modulate.a = minf(come, clampf(_time_left / GOES_OUT, 0.0, 1.0))
	if _time_left <= 0.0:
		clear()


func show_item(new_item: ItemInstance, gain: int) -> void:
	item = new_item
	_time_left = SHOW_SECONDS
	if _tile != null:
		_tile.queue_free()
	_tile = ItemTile.for_item(item, 111.0)
	_tile.focus_mode = Control.FOCUS_NONE
	_tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tile.position = Vector2(16, 19)
	_body.add_child(_tile)
	_write(_name, tr(item.name_key()), 30)
	_name.add_theme_color_override(&"font_color", Rarity.COLORS[item.rarity].lerp(Color.WHITE, 0.35 if item.rarity in [Rarity.RARE, Rarity.EPIC] else 0.0))
	_write(_rarity, "%s  ·  %s" % [tr(ItemData.SLOT_NAMES[item.data.slot]), item.kind_text()], 21)
	_write(_gain, tr(&"POWER_GAIN") % gain, 28)
	_shine.color = Color(Rarity.COLORS[item.rarity], 0.0)
	_write_hint()
	_body.modulate.a = 0.0
	show()


func clear() -> void:
	item = null
	hide()


func _write_hint() -> void:
	if _hint != null:
		_hint.queue_free()
	_hint = KeyHints.make_hint(Settings.prompt(&"equip"), &"EQUIP")
	_hint.alignment = BoxContainer.ALIGNMENT_END
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_hint)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_hint.position = Vector2(290, 100)
	_hint.size = Vector2(152, 38)


func _label(place: Rect2, letters: int, variation: StringName, color: Color) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", letters)
	label.add_theme_color_override(&"font_color", color)
	label.position = place.position
	label.size = place.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(label)
	return label


## A long name gets smaller letters instead of leaving the card.
func _write(label: Label, text: String, letters: int) -> void:
	var room: Vector2 = Vector2(302 if label != _gain else 150, label.size.y)
	var wide: float = label.get_theme_font(&"font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	label.add_theme_font_size_override(&"font_size", letters if wide <= room.x else floori(letters * room.x / wide))
	label.text = text
	label.size = room
