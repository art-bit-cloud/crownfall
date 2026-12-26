class_name CooldownIcon
extends Control
## Round button hint that fills up while the action recharges.

@export var action: StringName
@export var label: StringName
@export var color: Color = Color.WHITE

var _ready_part: float = 1.0
var _seconds: int = 0


func _ready() -> void:
	Settings.device_changed.connect(queue_redraw)


func set_cooldown(ticks: int, total: int) -> void:
	var part: float = 1.0 - float(ticks) / total
	if part == _ready_part:
		return
	_ready_part = part
	_seconds = ceili(ticks / 60.0)
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = Vector2(size.x * 0.5, 44.0)
	var font: Font = get_theme_default_font()
	draw_circle(center, 40.0, Color(0.06, 0.08, 0.11, 0.85))
	if _ready_part >= 1.0:
		draw_circle(center, 35.0, color)
	else:
		draw_arc(center, 34.0, -PI / 2.0, -PI / 2.0 + TAU * _ready_part, 40, color, 6.0, true)
	var text: String = Settings.prompt(action) if _ready_part >= 1.0 else str(_seconds)
	var text_color: Color = Color(0.05, 0.07, 0.1) if _ready_part >= 1.0 else Color.WHITE
	var font_size: int = 32 if text.length() <= 3 else 20
	draw_string(font, center + Vector2(-40.0, font_size * 0.36), text, HORIZONTAL_ALIGNMENT_CENTER, 80.0, font_size, text_color)
	var short: StringName = StringName(label + "_SHORT")
	var words: String = tr(short) if tr(short) != String(short) else tr(label)
	draw_string_outline(font, Vector2(-20.0, 112.0), words, HORIZONTAL_ALIGNMENT_CENTER, size.x + 40.0, 21, 6, Color(0, 0, 0, 0.75))
	draw_string(font, Vector2(-20.0, 112.0), words, HORIZONTAL_ALIGNMENT_CENTER, size.x + 40.0, 21, Color.WHITE)
