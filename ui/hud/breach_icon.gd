class_name BreachIcon
extends Control
## The broken crown beside the health bar of the boss. The white goes down with the time that is left, and it breaks when it is closed.

const CROWN: Texture2D = preload("res://assets/ui/crownfall_b/icones/coroa.png")
const BREAK_SECONDS: float = 0.45

var _breach: Breach
var _pulse: float = 0.0
var _break: float = 0.0
var _force: float = 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func follow(breach: Breach) -> void:
	_breach = breach
	_break = 0.0
	breach.opened.connect(func(_is_new: bool) -> void: _pulse = 1.0)
	breach.closed.connect(func(is_duo: bool, _by: StatusComponent) -> void:
		_break = 1.0
		_force = 1.7 if is_duo else 1.0)


func is_open() -> bool:
	return is_instance_valid(_breach) and _breach.is_open()


func _process(delta: float) -> void:
	_pulse = move_toward(_pulse, 0.0, delta * 3.5)
	_break = move_toward(_break, 0.0, delta / BREAK_SECONDS)
	visible = _break > 0.0 or is_open()
	if visible:
		queue_redraw()


func _draw() -> void:
	var box: Rect2 = Rect2(Vector2.ZERO, size)
	var whole: Vector2 = CROWN.get_size()
	if _break > 0.0:
		# The two halves go apart and fall.
		var gone: float = 1.0 - _break
		for half: int in 2:
			var side: float = -1.0 if half == 0 else 1.0
			draw_set_transform(size * 0.5 + Vector2(side * 34.0 * gone * _force, 46.0 * gone * gone - 16.0 * gone), side * gone * 0.9, Vector2.ONE * (1.0 + 0.25 * gone * _force))
			draw_texture_rect_region(CROWN, Rect2(Vector2(-size.x * 0.5 if half == 0 else 0.0, -size.y * 0.5), Vector2(size.x * 0.5, size.y)),
					Rect2(whole.x * 0.5 * half, 0.0, whole.x * 0.5, whole.y), Color(1.0, 1.0, 1.0, _break))
		draw_set_transform(Vector2.ZERO)
		return
	box = box.grow(size.x * 0.16 * _pulse)
	for way: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
		draw_texture_rect(CROWN, Rect2(box.position + way, box.size), false, Color(0, 0, 0, 0.8))
	draw_texture_rect(CROWN, box, false, Color(0.30, 0.32, 0.37))
	var from: float = 1.0 - (0.10 + _breach.part() * 0.80)
	draw_texture_rect_region(CROWN, Rect2(box.position + Vector2(0.0, box.size.y * from), Vector2(box.size.x, box.size.y * (1.0 - from))),
			Rect2(0.0, whole.y * from, whole.x, whole.y * (1.0 - from)), Color.WHITE)
