class_name ItemCard
extends Control
## Shows a better item for 6 s. One key equips it, without opening a menu. The story stays for the inventory.

const SHOW_SECONDS: float = 6.0
const COMES_IN: float = 0.18
const GOES_OUT: float = 0.15
const SLIDE: float = 16.0
const TIMER: Rect2 = Rect2(4, 102, 336, 2)
const SHINE_SECONDS: float = 0.55
const GAIN: Color = Color("a4f5c4")
const TITLE: Color = Color("fff4df")
const COLORS: Array[Color] = [Color("b4e8a8"), Color("8bcaff"), Color("ffda87"), Color("ff9a8c")]

var item: ItemInstance

var _time_left: float = 0.0
var _name: Label
var _rarity: Label
var _gain: Label
var _hint: HBoxContainer
var _tile: ItemTile
var _panel: Panel = Panel.new()
var _ground: StyleBoxFlat = StyleBoxFlat.new()
var _body: Control = Control.new()
var _timer: ColorRect = ColorRect.new()
## Light in the color of the rarity when the card comes in.
var _shine: ColorRect = ColorRect.new()


func _ready() -> void:
	_body.size = Vector2(340, 104)
	add_child(_body)
	_ground.bg_color = Color(0.035, 0.040, 0.050, 0.92)
	_ground.border_width_left = 3
	_panel.size = _body.size
	_panel.add_theme_stylebox_override(&"panel", _ground)
	_body.add_child(_panel)
	_name = _label(Rect2(102, 8, 228, 30), &"HudHeading", TITLE)
	_rarity = _label(Rect2(102, 38, 107, 24), &"HudLabel", TITLE)
	_gain = _label(Rect2(180, 38, 148, 24), &"HudLabel", GAIN)
	_timer.position = TIMER.position
	_timer.size = TIMER.size
	_body.add_child(_timer)
	var light: CanvasItemMaterial = CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_shine.material = light
	_shine.position = Vector2(3, 0)
	_shine.size = Vector2(337, 104)
	_body.add_child(_shine)
	for part: Control in [_body, _panel, _timer, _shine]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var color: Color = COLORS[item.rarity]
	_ground.border_color = color
	if _tile != null:
		_tile.queue_free()
	_tile = ItemTile.for_item(item, 78.0)
	_tile.focus_mode = Control.FOCUS_NONE
	_tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tile.position = Vector2(13, 12)
	_body.add_child(_tile)
	_write(_name, tr(item.name_key()), 21, 228.0)
	_write(_rarity, tr(Rarity.NAMES[item.rarity]), 17, 107.0)
	_rarity.add_theme_color_override(&"font_color", color)
	var wide: float = _wide(_rarity, _rarity.text, _rarity.get_theme_font_size(&"font_size"))
	_gain.position.x = _rarity.position.x + wide + 14.0
	_write(_gain, tr(&"POWER_GAIN") % gain if gain > 0 else tr(&"ITEM_KEPT"), 17, 330.0 - _gain.position.x)
	_timer.color = Color(color, 0.55)
	_shine.color = Color(color, 0.0)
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
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.scale = Vector2.ONE * 0.75
	_hint.position = Vector2(102, 66)
	_body.add_child(_hint)


func _label(place: Rect2, variation: StringName, color: Color) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override(&"font_color", color)
	label.position = place.position
	label.size = place.size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(label)
	return label


func _wide(label: Label, text: String, letters: int) -> float:
	return label.get_theme_font(&"font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x


## A long name gets smaller letters instead of leaving the card.
func _write(label: Label, text: String, letters: int, room: float) -> void:
	var wide: float = _wide(label, text, letters)
	label.add_theme_font_size_override(&"font_size", letters if wide <= room else floori(letters * room / wide))
	label.text = text
	label.size = Vector2(room, label.size.y)
