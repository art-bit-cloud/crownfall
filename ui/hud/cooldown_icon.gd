class_name CooldownIcon
extends Control
## Square slot with a drawing and its key. A shade goes down while the action recharges.

const IVORY: Color = Color("f2e7d1")
const BACK: Color = Color(0.045, 0.048, 0.056, 0.78)
const FRAME: Color = Color(0.62, 0.58, 0.50, 0.75)
const FLASH_SECONDS: float = 0.35

@export var action: StringName
@export var icon: Texture2D:
	set(value):
		icon = value
		queue_redraw()
## The key goes under the drawing instead of in the corner.
@export var key_below: bool = false

## Written in the corner when there is any: the spare ones.
var count: int = 0:
	set(value):
		if count != value:
			count = value
			queue_redraw()

var _ready_part: float = 1.0
var _seconds: int = 0
var _flash: float = 0.0


func _ready() -> void:
	Settings.device_changed.connect(queue_redraw)
	set_process(false)


func set_cooldown(ticks: int, total: int) -> void:
	var part: float = 1.0 - float(ticks) / total
	if part == _ready_part:
		return
	if part >= 1.0:
		_flash = FLASH_SECONDS
		set_process(true)
	_ready_part = part
	_seconds = ceili(ticks / 60.0)
	queue_redraw()


func _process(delta: float) -> void:
	_flash -= delta
	set_process(_flash > 0.0)
	queue_redraw()


func _draw() -> void:
	var box: Rect2 = Rect2(Vector2.ZERO, size)
	var charging: bool = _ready_part < 1.0
	draw_rect(box, BACK)
	var room: Rect2 = Rect2(size.x * 0.13, size.y * 0.06, size.x * 0.74, size.y * 0.74) if key_below \
			else Rect2(size.x * 0.10, size.y * 0.08, size.x * 0.76, size.y * 0.76)
	if icon != null:
		draw_texture_rect(icon, room, false, Color(0.42, 0.42, 0.45) if charging else Color.WHITE)
	if charging:
		draw_rect(Rect2(0.0, size.y * _ready_part, size.x, size.y * (1.0 - _ready_part)), Color(0, 0, 0, 0.5))
		draw_line(Vector2(0.0, size.y * _ready_part), Vector2(size.x, size.y * _ready_part), Color(IVORY, 0.5), 1.5)
	draw_rect(box.grow(-3.0), Color(FRAME, 0.22), false, 1.0)
	draw_rect(box, FRAME, false, 1.5)
	if _flash > 0.0:
		draw_rect(box, Color(IVORY, _flash / FLASH_SECONDS * 0.4))
	var font: Font = get_theme_font(&"font", &"HudHeading")
	if charging:
		_write(font, str(_seconds), Vector2(0.0, size.y * 0.5 + 14.0), HORIZONTAL_ALIGNMENT_CENTER, size.x, 40)
	_draw_key(font)


func _draw_key(font: Font) -> void:
	if count > 0:
		_write(font, "+%d" % count, Vector2(0.0, 24.0), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 7.0, 19)
	var base: float = size.y - 9.0
	if key_below:
		_write(font, Settings.prompt(action), Vector2(0.0, base), HORIZONTAL_ALIGNMENT_CENTER, size.x, 20)
		return
	var right: float = size.x - 9.0
	if not Settings.using_controller:
		var button: MouseButton = _mouse_button()
		if button != MOUSE_BUTTON_NONE:
			_draw_mouse(Rect2(right - 14.0, base - 18.0, 14.0, 20.0), button)
			right -= 22.0
	var text: String = Settings.key_or_button(action)
	_write(font, text, Vector2(0.0, base), HORIZONTAL_ALIGNMENT_RIGHT, right, 21)


func _mouse_button() -> MouseButton:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventMouseButton:
			return (event as InputEventMouseButton).button_index
	return MOUSE_BUTTON_NONE


## A small mouse with the right button in ivory.
func _draw_mouse(box: Rect2, button: MouseButton) -> void:
	var body: StyleBoxFlat = StyleBoxFlat.new()
	body.bg_color = Color(0.05, 0.05, 0.06, 0.9)
	body.border_color = IVORY
	body.set_border_width_all(1)
	body.set_corner_radius_all(6)
	draw_style_box(body, box)
	var half: Vector2 = Vector2(box.size.x * 0.5, box.size.y * 0.42)
	var pressed: StyleBoxFlat = StyleBoxFlat.new()
	pressed.bg_color = IVORY
	var is_left: bool = button == MOUSE_BUTTON_LEFT
	pressed.corner_radius_top_left = 6 if is_left else 0
	pressed.corner_radius_top_right = 0 if is_left else 6
	draw_style_box(pressed, Rect2(box.position + Vector2(0.0 if is_left else half.x, 0.0), half))
	draw_line(box.position + Vector2(0.0, half.y), box.position + Vector2(box.size.x, half.y), IVORY, 1.0)


func _write(font: Font, text: String, at: Vector2, align: HorizontalAlignment, width: float, font_size: int) -> void:
	draw_string_outline(font, at, text, align, width, font_size, 6, Color(0, 0, 0, 0.75))
	draw_string(font, at, text, align, width, font_size, IVORY)
