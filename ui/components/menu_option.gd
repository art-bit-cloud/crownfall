class_name MenuOption
extends Button
## A choice of a menu. The chosen one gets a strip of ember, a bar and a small diamond.

const FADE_SECONDS: float = 0.12
const EMBER: Color = Color(0.55, 0.27, 0.15, 0.62)
const BAR: Color = Color(0.91, 0.65, 0.4)
const DIAMOND: Color = Color(1.0, 0.75, 0.47)

var _glow: float = 0.0


func _init() -> void:
	theme_type_variation = &"MenuOption"
	alignment = HORIZONTAL_ALIGNMENT_LEFT


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)


func _process(delta: float) -> void:
	var wanted: float = 1.0 if has_focus() else 0.0
	if _glow != wanted:
		_glow = move_toward(_glow, wanted, delta / FADE_SECONDS) if not Settings.reduced_motion else wanted
		queue_redraw()


func _draw() -> void:
	if _glow <= 0.0:
		return
	var left: Color = Color(EMBER, EMBER.a * _glow)
	var middle: Color = Color(EMBER, EMBER.a * 0.35 * _glow)
	var half: float = size.x * 0.55
	draw_polygon([Vector2.ZERO, Vector2(half, 0), Vector2(half, size.y), Vector2(0, size.y)], [left, middle, middle, left])
	draw_polygon([Vector2(half, 0), Vector2(size.x, 0), size, Vector2(half, size.y)], [middle, Color(EMBER, 0), Color(EMBER, 0), middle])
	draw_rect(Rect2(0, 0, 3, size.y), Color(BAR, _glow))
	var at: Vector2 = Vector2(1.5, size.y * 0.5)
	var reach: float = 9.0 * _glow
	draw_colored_polygon([at + Vector2(0, -reach), at + Vector2(reach, 0), at + Vector2(0, reach), at + Vector2(-reach, 0)], DIAMOND)


func _on_mouse_entered() -> void:
	if not disabled:
		grab_focus()
