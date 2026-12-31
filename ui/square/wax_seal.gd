class_name WaxSeal
extends Control
## The red wax of a contract that was done, with the crown pressed on it.

const CROWN: Texture2D = preload("res://assets/ui/crown.svg")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var middle: Vector2 = size * 0.5
	var reach: float = minf(size.x, size.y) * 0.46
	draw_circle(middle + Vector2(3, 5), reach * 1.02, Color(0.0, 0.0, 0.0, 0.35), true, -1.0, true)
	draw_colored_polygon(_blot(middle, reach), Color(0.36, 0.035, 0.03))
	draw_colored_polygon(_blot(middle + Vector2(-1.5, -2.0), reach * 0.95), Color(0.56, 0.07, 0.055))
	draw_circle(middle, reach * 0.72, Color(0.43, 0.045, 0.04), true, -1.0, true)
	draw_arc(middle, reach * 0.72, PI * 0.95, PI * 1.75, 24, Color(0.24, 0.015, 0.015), 2.5, true)
	draw_arc(middle, reach * 0.72, -PI * 0.05, PI * 0.75, 24, Color(0.80, 0.24, 0.19), 2.0, true)
	draw_arc(middle, reach * 0.88, PI * 1.05, PI * 1.45, 16, Color(0.92, 0.48, 0.40, 0.7), 3.0, true)
	var room: Rect2 = Rect2(middle - Vector2.ONE * reach * 0.44, Vector2.ONE * reach * 0.88)
	draw_texture_rect(CROWN, Rect2(room.position + Vector2(1.5, 2.0), room.size), false, Color(0.86, 0.32, 0.25))
	draw_texture_rect(CROWN, room, false, Color(0.22, 0.015, 0.015))


## Round, as wax that ran a little to the sides.
func _blot(middle: Vector2, reach: float) -> PackedVector2Array:
	var shape: PackedVector2Array = []
	for i: int in 48:
		var turn: float = TAU * i / 48.0
		shape.append(middle + Vector2.from_angle(turn) * reach * (0.95 + 0.045 * sin(turn * 5.0 + 0.7) + 0.03 * sin(turn * 9.0)))
	return shape
