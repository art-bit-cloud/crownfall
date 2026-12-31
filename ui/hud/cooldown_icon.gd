class_name CooldownIcon
extends Control
## One place of the cross: the drawing on a dark ground, gold above and below, and the button in the corner. While it recharges, a shade goes around like a clock.

const IVORY: Color = Color("efe6d3")
const EDGE: Color = Color("8d7748")
const BRIGHT: Color = Color("c9a566")
## The drawings are calmer than their files.
const CALM: Color = Color(0.88, 0.86, 0.83)
## While its button works now.
const LIT: Color = Color(1.35, 1.3, 1.2)
const GROUND_TOP: Color = Color(0.015, 0.016, 0.018, 0.62)
const GROUND_END: Color = Color(0.03, 0.03, 0.028, 0.86)
const FLASH_UP: float = 0.07
const FLASH_DOWN: float = 0.21
## A button that comes back again and again does not blink all the time.
const FLASH_REST: float = 0.5

@export var action: StringName
@export var icon: Texture2D:
	set(value):
		icon = value
		queue_redraw()
## A weapon or an amulet, in place of the drawing.
var item: ItemInstance:
	set(value):
		item = value
		queue_redraw()
var shows_key: bool = true:
	set(value):
		shows_key = value
		queue_redraw()
## Its button works now: gold edge and gold button.
var is_lit: bool = false:
	set(value):
		if is_lit != value:
			is_lit = value
			queue_redraw()
## Of the letters of the button. Zero goes by the size of the place.
var letters: int = 0
## The strongest ability: only its edge is lighter while it is ready.
@export var is_supreme: bool = false

## Written in the corner when there is any: the spare ones.
var count: int = 0:
	set(value):
		if count != value:
			count = value
			queue_redraw()

var _ready_part: float = 1.0
var _seconds: int = 0
## Age of the light of the return.
var _flash: float = FLASH_REST


func _ready() -> void:
	Settings.device_changed.connect(queue_redraw)
	set_process(false)


func set_cooldown(ticks: int, total: int) -> void:
	var part: float = 1.0 - float(ticks) / total
	if part == _ready_part:
		return
	if part >= 1.0 and _flash >= FLASH_REST and not Settings.reduced_motion:
		_flash = 0.0
		set_process(true)
	_ready_part = part
	_seconds = ceili(ticks / 60.0)
	queue_redraw()


func _process(delta: float) -> void:
	_flash += delta
	set_process(_flash < FLASH_REST)
	queue_redraw()


func _draw() -> void:
	var box: Rect2 = Rect2(Vector2.ZERO, size)
	var inside: Rect2 = box.grow(-2.0)
	var charging: bool = _ready_part < 1.0
	draw_polygon([box.position, Vector2(box.end.x, 0.0), box.end, Vector2(0.0, box.end.y)], [GROUND_TOP, GROUND_TOP, GROUND_END, GROUND_END])
	if item != null:
		_draw_item(inside)
	elif icon != null:
		# Without the outer part of the drawing, which has a border of its own.
		var whole: Vector2 = icon.get_size()
		draw_texture_rect_region(icon, _square(inside), Rect2(whole * 0.05, whole * 0.9), Color(0.42, 0.42, 0.46) if charging else (LIT if is_lit else CALM))
	if charging:
		_draw_shade(inside, 1.0 - _ready_part)
		_write(str(_seconds), Rect2(0.0, -4.0, size.x, size.y), 30 if size.x > 80.0 else (24 if size.x > 55.0 else 19), HORIZONTAL_ALIGNMENT_CENTER)
	HudConsole.draw_frame(self, box, BRIGHT if is_lit or (is_supreme and not charging) else EDGE)
	if _flash < FLASH_UP + FLASH_DOWN:
		var light: float = _flash / FLASH_UP if _flash < FLASH_UP else 1.0 - (_flash - FLASH_UP) / FLASH_DOWN
		draw_rect(inside, Color(1.0, 0.95, 0.85, light * 0.22))
		draw_rect(box.grow(-1.0), Color(1.0, 0.95, 0.85, light), false, 2.0)
	if shows_key:
		_draw_key()


## The biggest square in the middle.
func _square(room: Rect2) -> Rect2:
	var side: float = minf(room.size.x, room.size.y)
	return Rect2(room.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side)


func _draw_item(room: Rect2) -> void:
	var picture: Texture2D = ItemArt.of(item)
	var share: Vector2 = picture.get_size() / maxf(picture.get_width(), picture.get_height())
	var place: Vector2 = _square(room).size * share
	draw_texture_rect(picture, Rect2(room.get_center() - place * 0.5, place), false, CALM)


## The dark part goes from the top, as a clock, and is as large as the time that is left.
func _draw_shade(box: Rect2, left: float) -> void:
	var dark: Color = Color(0.0, 0.0, 0.0, 0.62)
	var corner: float = atan2(box.size.x, box.size.y) / TAU
	var turns: PackedFloat32Array = [0.0, corner, 0.5 - corner, 0.5, 0.5 + corner, 1.0 - corner, 1.0]
	for i: int in turns.size() - 1:
		var to: float = minf(left, turns[i + 1])
		if to - turns[i] < 0.0005:
			return
		draw_primitive([box.get_center(), _on_edge(box, turns[i]), _on_edge(box, to)], [dark, dark, dark], [])


func _on_edge(box: Rect2, turn: float) -> Vector2:
	var way: Vector2 = Vector2.UP.rotated(TAU * turn)
	return box.get_center() + way * minf(box.size.x * 0.5 / maxf(absf(way.x), 0.0001), box.size.y * 0.5 / maxf(absf(way.y), 0.0001))


func _draw_key() -> void:
	if count > 0:
		_write("+%d" % count, Rect2(0.0, 2.0, size.x - 5.0, 18.0), 14, HORIZONTAL_ALIGNMENT_RIGHT)
	var text: String = Settings.key_or_button(action)
	var tall: int = letters if letters > 0 else (18 if size.x > 80.0 else 16)
	var wide: float = minf(_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x + 10.0, size.x - 4.0)
	var room: Rect2 = Rect2(2.0, size.y - tall - 8.0, wide, tall + 5.0)
	draw_rect(room, Color(0.0, 0.0, 0.0, 0.78))
	if is_lit:
		draw_rect(room, BRIGHT, false, 2.0)
		draw_rect(Rect2(Vector2.ZERO, size), BRIGHT * 1.2, false, 3.0)
	_write(text, room, tall, HORIZONTAL_ALIGNMENT_CENTER)


func _font() -> Font:
	return get_theme_font(&"font", &"HudLabel")


func _write(text: String, room: Rect2, tall: int, align: HorizontalAlignment) -> void:
	var font: Font = _font()
	var at: Vector2 = Vector2(room.position.x, room.get_center().y + (font.get_ascent(tall) - font.get_descent(tall)) * 0.5)
	draw_string_outline(font, at, text, align, room.size.x, tall, 4, Color(0.0, 0.0, 0.0, 0.8))
	draw_string(font, at, text, align, room.size.x, tall, IVORY)
