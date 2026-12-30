class_name CooldownIcon
extends Control
## One button of the bar: the drawing in its golden frame and the key below. While it recharges, a shade goes around like a clock.

const ART: String = "res://assets/ui/crownfall_b/botoes/"
const FRAMES: Array[Texture2D] = [preload(ART + "normal_moldura.png"), preload(ART + "suprema_moldura.png")]
const READY: Array[Texture2D] = [preload(ART + "normal_pronto.png"), preload(ART + "suprema_pronto.png")]
const CHARGING: Array[Texture2D] = [preload(ART + "normal_recarga.png"), preload(ART + "suprema_recarga.png")]
const SHADES: Array[Texture2D] = [preload(ART + "normal_tempo.png"), preload(ART + "suprema_tempo.png")]
const RETURNS: Array[Texture2D] = [preload(ART + "normal_retorno.png"), preload(ART + "suprema_retorno.png")]
const KEYS: Array[Texture2D] = [preload(ART + "tecla_curta.png"), preload(ART + "tecla_suprema.png")]
const KEY_WIDE: Texture2D = preload(ART + "tecla_longa.png")
const HALO: Texture2D = preload(ART + "halo.png")
const IVORY: Color = Color("fff4df")
const ARC: Color = Color("e5e2ff")
const FLASH_UP: float = 0.07
const FLASH_DOWN: float = 0.21
## A button that comes back again and again does not blink all the time.
const FLASH_REST: float = 0.5
## The frame and the layers of the state are drawn in a square of this side, around the middle of the button.
const LAYER: Vector2 = Vector2(160.0, 160.0)

@export var action: StringName
@export var icon: Texture2D:
	set(value):
		icon = value
		queue_redraw()
## The strongest ability: round, and with a light behind it while it is ready.
@export var is_supreme: bool = false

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
	var kind: int = int(is_supreme)
	var middle: Vector2 = size * 0.5
	var layer: Rect2 = Rect2(middle - LAYER * 0.5, LAYER)
	var charging: bool = _ready_part < 1.0
	if is_supreme and not charging:
		draw_texture(HALO, middle - HALO.get_size() * 0.5)
	draw_texture_rect(FRAMES[kind], layer, false)
	if icon != null:
		draw_texture_rect(icon, Rect2(Vector2.ZERO, size), false)
	if charging:
		draw_texture_rect(CHARGING[kind], layer, false)
		_draw_shade(SHADES[kind], layer, 1.0 - _ready_part)
		if _ready_part > 0.01:
			draw_arc(middle, 52.0 if is_supreme else 40.0, TAU * (0.75 - _ready_part), TAU * 0.75, 48, ARC, 3.5, true)
		_write("%d s" % _seconds, Rect2(0.0, 0.0, size.x, size.y), 32)
	else:
		draw_texture_rect(READY[kind], layer, false)
	if _flash < FLASH_UP + FLASH_DOWN:
		var light: float = _flash / FLASH_UP if _flash < FLASH_UP else 1.0 - (_flash - FLASH_UP) / FLASH_DOWN
		draw_texture_rect(RETURNS[kind], layer, false, Color(1.0, 1.0, 1.0, light))
	_draw_key(kind)


## The dark part goes from the top, as a clock, and is as large as the time that is left.
func _draw_shade(shade: Texture2D, box: Rect2, left: float) -> void:
	var white: PackedColorArray = [Color.WHITE, Color.WHITE, Color.WHITE]
	for eighth: int in 8:
		var from: float = eighth / 8.0
		var to: float = minf(left, from + 0.125)
		if to - from < 0.0005:
			return
		var points: PackedVector2Array = [box.get_center(), _on_edge(box, from), _on_edge(box, to)]
		var places: PackedVector2Array = []
		for point: Vector2 in points:
			places.append((point - box.position) / box.size)
		draw_primitive(points, white, places, shade)


func _on_edge(box: Rect2, turn: float) -> Vector2:
	var way: Vector2 = Vector2.UP.rotated(TAU * turn)
	return box.get_center() + way * box.size.x * 0.5 / maxf(absf(way.x), absf(way.y))


func _draw_key(kind: int) -> void:
	var text: String = Settings.key_or_button(action)
	var plate: Texture2D = KEYS[kind]
	if _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x > 40.0:
		plate = KEY_WIDE
	var room: Rect2 = Rect2(Vector2((size.x - plate.get_width()) * 0.5, size.y - (9.0 if is_supreme else 3.0)), plate.get_size())
	draw_texture_rect(plate, room, false)
	_write(text, room, 23)


func _font() -> Font:
	return get_theme_font(&"font", &"HudLabel")


func _write(text: String, room: Rect2, letters: int) -> void:
	var font: Font = _font()
	var at: Vector2 = Vector2(room.position.x, room.get_center().y + (font.get_ascent(letters) - font.get_descent(letters)) * 0.5)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, room.size.x, letters, 5, Color(0.03, 0.02, 0.04, 0.85))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, room.size.x, letters, IVORY)
