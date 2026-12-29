class_name HudBar
extends Control
## Thin bar with a dark inside and a grey frame. The part just lost stays pale for a moment.

const LOST_WAIT: float = 0.35
const LOST_SPEED: float = 0.6

@export var color: Color = Color("a72b36")
@export var framed: bool = true

var part: float = 1.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if value < part:
			_wait = LOST_WAIT
		else:
			_lost = minf(_lost, value) if value >= _lost else _lost
		part = value
		set_process(true)
		queue_redraw()

## The guard of the group, as a share of the full health. It lies over the health.
var shield: float = 0.0:
	set(value):
		if not is_equal_approx(shield, value):
			shield = value
			queue_redraw()

var _lost: float = 1.0
var _wait: float = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_lost = maxf(move_toward(_lost, part, LOST_SPEED * delta), part)
	set_process(_lost > part)
	queue_redraw()


func _draw() -> void:
	var inside: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(inside, Color(0.03, 0.03, 0.036, 0.82))
	if framed:
		inside = inside.grow(-3.0)
		draw_rect(Rect2(inside.position, Vector2(inside.size.x * _lost, inside.size.y)), Color(0.86, 0.78, 0.68, 0.55))
	var filled: Rect2 = Rect2(inside.position, Vector2(inside.size.x * part, inside.size.y))
	draw_rect(filled, color)
	draw_rect(Rect2(filled.position, Vector2(filled.size.x, inside.size.y * 0.35)), Color(1, 1, 1, 0.10))
	if shield > 0.0:
		var wide: float = inside.size.x * minf(shield, 1.0)
		var from: float = minf(filled.end.x, inside.end.x - wide)
		draw_rect(Rect2(from, inside.position.y, wide, inside.size.y), Color(0.80, 0.89, 1.0, 0.92))
		draw_rect(Rect2(from, inside.position.y, wide, inside.size.y * 0.35), Color(1, 1, 1, 0.5))
	if framed:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.60, 0.60, 0.61, 0.8), false, 1.5)
