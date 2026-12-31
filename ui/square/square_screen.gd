class_name SquareScreen
extends GameScreen
## What the forge, the merchant and the board have in common. The owner of the shop stands alive on the right, and the page is on the left,
## with the letters, the lines and the tiles of the inventory. Places are the ones of a page of 1920 x 1080.

const PAGE: Vector2 = Vector2(1920, 1080)
const ART: String = "res://assets/ui/inventory/"
const COIN: Texture2D = preload("res://assets/ui/icons/coins.png")
const GOLD: Color = Color(0.9, 0.74, 0.45)
const SOFT: Color = Color(0.76, 0.73, 0.66)
const GAIN: Color = Color(0.6, 0.92, 0.75)
const POOR: Color = Color(0.86, 0.42, 0.36)
const LEFT: float = 84.0
const WIDE: float = 700.0

var effects: Effects
## What can be chosen, from the top to the bottom.
var rows: Array[Button] = []

var _page: Control = Control.new()
var _drawn: Control = Control.new()
var _gold: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade()
	for part: Control in [_page, _drawn] as Array[Control]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.anchor_top = 0.5
	_page.anchor_bottom = 0.5
	_page.offset_top = -PAGE.y * 0.5
	_page.offset_bottom = PAGE.y * 0.5
	_page.offset_right = PAGE.x
	add_child(_page)
	_page.add_child(_drawn)
	_page.add_child(_picture(load(ART + "seal.png"), Rect2(LEFT - 14, 44, 86, 86)))
	_text(_page, _name(), Rect2(LEFT + 88, 50, 560, 74), 50, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	_line(_page, Vector2(LEFT, 152), _wide(), 0.55, 2.0)
	_page.add_child(_picture(COIN, Rect2(LEFT + _wide() - 56, 62, 56, 56)))
	_gold = _text(_page, "", Rect2(LEFT + _wide() - 260, 62, 194, 56), 34, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, true)


func opened() -> void:
	_write()


func first_focus() -> Control:
	return rows[0]


func hints() -> Array[Array]:
	return [[&"ui_accept", _verb()], [&"ui_cancel", &"HINT_BACK"]]


func _press(index: int) -> void:
	effects.play(_do(index))
	_write()
	rows[mini(index, rows.size() - 1)].grab_focus()


## Everything is made again: what is on the page follows what the hero has.
func _write() -> void:
	_gold.text = Hud.thousands(Session.gold)
	for child: Node in _drawn.get_children():
		_drawn.remove_child(child)
		child.queue_free()
	rows.clear()
	_fill()
	for i: int in rows.size():
		rows[i].pressed.connect(_press.bind(i))


func _name() -> StringName:
	return &""


func _verb() -> StringName:
	return &"HINT_SELECT"


func _wide() -> float:
	return WIDE


func _shade() -> void:
	add_child(_shade_left(0.66))


## Does what the row says. The sound of it comes back.
func _do(_index: int) -> StringName:
	return &"ui_denied"


func _fill() -> void:
	pass


func _picture(texture: Texture2D, place: Rect2) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = place.position
	picture.size = place.size
	return picture


func _line(where: Control, from: Vector2, wide: float, light: float = 0.4, thick: float = 1.0) -> void:
	var line: ColorRect = ColorRect.new()
	line.color = Color(GOLD, light)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.position = from
	line.size = Vector2(wide, thick)
	where.add_child(line)


## A name with a thin line until the end of the page.
func _title(text: String, high: float) -> void:
	var label: Label = _text(_drawn, text, Rect2(LEFT, high, 400, 44), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, true)
	var from: float = label.get_theme_font(&"font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 24.0
	_line(_drawn, Vector2(LEFT + from, high + 23.0), _wide() - from)


## A long name gets smaller letters instead of leaving its place. With lines, it goes on below.
func _text(where: Control, text: String, place: Rect2, letters: int, color: Color, side: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT,
		is_carved: bool = false, has_lines: bool = false) -> Label:
	var label: Label = Label.new()
	if is_carved:
		label.theme_type_variation = &"HeadingLabel"
	label.horizontal_alignment = side
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP if has_lines else VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override(&"font_color", color)
	where.add_child(label)
	var said: String = tr(text)
	if has_lines:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif said != "":
		var wide: float = label.get_theme_font(&"font").get_string_size(said, side, -1, letters).x
		if wide > place.size.x:
			letters = maxi(floori(letters * place.size.x / wide), 14)
	label.add_theme_font_size_override(&"font_size", letters)
	# it has to know its width before the words come, or each word takes a line
	label.size = place.size
	label.text = text
	label.position = place.position
	label.size = place.size
	return label


func _tile(picture: Texture2D, place: Rect2, rarity: int = -1) -> ItemTile:
	var tile: ItemTile = ItemTile.new()
	tile.picture = picture
	tile.rarity = rarity
	return _set_tile(tile, place)


func _set_tile(tile: ItemTile, place: Rect2) -> ItemTile:
	tile.custom_minimum_size = Vector2.ZERO
	tile.position = place.position
	tile.size = place.size
	tile.focus_mode = Control.FOCUS_NONE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tile


## The coins and the price, ending at the right of the place. Red when he cannot pay.
func _price(where: Control, price: int, place: Rect2, letters: int = 28) -> void:
	var side: float = place.size.y
	where.add_child(_picture(COIN, Rect2(place.end.x - side, place.position.y, side, side)))
	_text(where, Hud.thousands(price), Rect2(place.position, Vector2(place.size.x - side - 8.0, side)), letters,
			GOLD if Session.gold >= price else POOR, HORIZONTAL_ALIGNMENT_RIGHT, true)


## A row of the page. Its focus is the thin light edge of the inventory.
func _row(place: Rect2) -> Button:
	var row: Button = Button.new()
	row.position = place.position
	row.size = place.size
	var plain: StyleBoxFlat = StyleBoxFlat.new()
	plain.bg_color = Color(0.07, 0.075, 0.1, 0.62)
	plain.border_color = Color(GOLD, 0.22)
	plain.border_width_bottom = 1
	var lit: StyleBoxFlat = plain.duplicate()
	lit.bg_color = Color(0.2, 0.17, 0.13, 0.7)
	for style: StringName in [&"normal", &"disabled"] as Array[StringName]:
		row.add_theme_stylebox_override(style, plain)
	for style: StringName in [&"hover", &"pressed", &"hover_pressed"] as Array[StringName]:
		row.add_theme_stylebox_override(style, lit)
	row.add_theme_stylebox_override(&"focus", _edge(0))
	row.mouse_entered.connect(row.grab_focus)
	_drawn.add_child(row)
	return row


func _edge(corner: int) -> StyleBoxFlat:
	var focus: StyleBoxFlat = StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = Color(1.0, 0.86, 0.56)
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(corner)
	focus.corner_detail = 1
	return focus
