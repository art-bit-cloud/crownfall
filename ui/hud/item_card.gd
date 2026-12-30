class_name ItemCard
extends Control
## Shows a better item for 6 s. One key equips it, without opening a menu. The story stays for the inventory.

const SHOW_SECONDS: float = 6.0
const COMES_IN: float = 0.18
const GOES_OUT: float = 0.15
const SLIDE: float = 16.0
const TIMER: Rect2 = Rect2(16, 139, 340, 3)
const SHINE_SECONDS: float = 0.55
const GAIN: Color = Color("a4f5c4")
const TITLE: Color = Color("fff4df")
const ART: String = "res://assets/ui/crownfall_b/itens/"
## By rarity: the card, the frame around the picture and the color of the word always change together.
const CARDS: Array[Texture2D] = [preload(ART + "comum_cartao.png"), preload(ART + "raro_cartao.png"), preload(ART + "epico_cartao.png"), preload(ART + "lendario_cartao.png")]
const RINGS: Array[Texture2D] = [preload(ART + "comum_aro.png"), preload(ART + "raro_aro.png"), preload(ART + "epico_aro.png"), preload(ART + "lendario_aro.png")]
const COLORS: Array[Color] = [Color("f8f5ef"), Color("8bcaff"), Color("dbb6ff"), Color("ffda87")]
## The inside of each frame, from its middle, to cut the pictures that have their own ground.
const INSIDES: Array[PackedVector2Array] = [
	[Vector2(-37, -37), Vector2(37, -37), Vector2(37, 37), Vector2(-37, 37)],
	[Vector2(0, -47), Vector2(41, -24), Vector2(41, 24), Vector2(0, 47), Vector2(-41, 24), Vector2(-41, -24)],
	[Vector2(0, -46), Vector2(46, 0), Vector2(0, 46), Vector2(-46, 0)],
	[Vector2(0, -44), Vector2(12, -29), Vector2(36, -38), Vector2(30, -8), Vector2(44, 9), Vector2(0, 45), Vector2(-44, 9), Vector2(-30, -8), Vector2(-36, -38)],
]
## Side of a picture without ground, so that it stays inside the frame.
const SIDES: Array[float] = [70.0, 70.0, 62.0, 58.0]
const KEY: Texture2D = preload("res://assets/ui/crownfall_b/botoes/tecla_equipar.png")
const KEY_WIDE: Texture2D = preload("res://assets/ui/crownfall_b/botoes/tecla_longa.png")

var item: ItemInstance

var _time_left: float = 0.0
var _name: Label
var _rarity: Label
var _gain: Label
var _key: Label
var _equip: Label
var _key_plate: TextureRect = TextureRect.new()
var _panel: TextureRect = TextureRect.new()
var _picture: Control = Control.new()
var _body: Control = Control.new()
var _timer: ColorRect = ColorRect.new()
## Light in the color of the rarity when the card comes in.
var _shine: ColorRect = ColorRect.new()


func _ready() -> void:
	_body.size = Vector2(372, 148)
	add_child(_body)
	_picture.position = Vector2(5, 16)
	_picture.size = Vector2(116, 116)
	_picture.draw.connect(_draw_picture)
	_key_plate.position = Vector2(127, 91)
	for part: Control in [_panel, _picture, _key_plate]:
		_body.add_child(part)
	_name = _label(Rect2(132, 15, 227, 40), &"HudHeading", TITLE)
	_rarity = _label(Rect2(132, 54, 107, 36), &"HudLabel", TITLE)
	_gain = _label(Rect2(211, 54, 148, 36), &"HudLabel", GAIN)
	_key = _label(Rect2(127, 91, 48, 42), &"HudLabel", TITLE)
	_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_equip = _label(Rect2(184, 91, 175, 42), &"HudLabel", TITLE)
	_timer.position = TIMER.position
	_timer.size = TIMER.size
	_body.add_child(_timer)
	var light: CanvasItemMaterial = CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_shine.material = light
	_shine.position = Vector2(6, 6)
	_shine.size = Vector2(360, 136)
	_body.add_child(_shine)
	for part: Control in [_body, _panel, _picture, _key_plate, _timer, _shine]:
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
	_panel.texture = CARDS[item.rarity]
	_picture.queue_redraw()
	_write(_name, tr(item.name_key()), 28, 227.0)
	_write(_rarity, tr(Rarity.NAMES[item.rarity]), 24, 107.0)
	_rarity.add_theme_color_override(&"font_color", color)
	var wide: float = _wide(_rarity, _rarity.text, _rarity.get_theme_font_size(&"font_size"))
	_gain.position.x = _rarity.position.x + wide + 20.0
	_write(_gain, tr(&"POWER_GAIN") % gain, 24, 359.0 - _gain.position.x)
	_timer.color = Color(color, 0.55)
	_shine.color = Color(color, 0.0)
	_write_hint()
	_body.modulate.a = 0.0
	show()


func clear() -> void:
	item = null
	hide()


func _draw_picture() -> void:
	if item == null:
		return
	var middle: Vector2 = _picture.size * 0.5
	var art: Texture2D = ItemArt.of(item)
	if ItemArt.has_ground(item):
		var points: PackedVector2Array = []
		var places: PackedVector2Array = []
		for corner: Vector2 in INSIDES[item.rarity]:
			points.append(middle + corner)
			places.append(corner / 94.0 + Vector2(0.5, 0.5))
		_picture.draw_colored_polygon(points, Color.WHITE, places, art)
	else:
		var room: Vector2 = art.get_size() / maxf(art.get_width(), art.get_height()) * SIDES[item.rarity]
		_picture.draw_texture_rect(art, Rect2(middle - room * 0.5, room), false)
	_picture.draw_texture(RINGS[item.rarity], Vector2.ZERO)


func _write_hint() -> void:
	_key.text = Settings.prompt(&"equip")
	var is_wide: bool = _wide(_key, _key.text, 23) > 36.0
	_key_plate.texture = KEY_WIDE if is_wide else KEY
	_key.add_theme_font_size_override(&"font_size", 23)
	_key.size = Vector2(_key_plate.texture.get_width(), 42.0)
	_equip.position.x = _key.position.x + _key.size.x + 9.0
	_write(_equip, tr(&"EQUIP"), 24, 359.0 - _equip.position.x)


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
