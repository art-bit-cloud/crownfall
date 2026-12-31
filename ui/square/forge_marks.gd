class_name ForgeMarks
extends Control
## One small diamond for each reinforcement: full, the next one, and the ones that still wait for a level.

const FULL: Color = Color(0.95, 0.72, 0.36)
const DARK: Color = Color(0.09, 0.09, 0.11)
const EDGE: Color = Color(0.62, 0.52, 0.36, 0.8)
const MOST: int = 20

var done: int = 0
var limit: int = 1


func _draw() -> void:
	var shown: int = mini(limit, MOST)
	# with many, the ones on the screen are the last ones
	var first: int = clampi(done - shown + 2, 0, limit - shown)
	var step: float = minf(size.x / shown, 46.0)
	var reach: float = minf(step * 0.36, 14.0)
	var high: float = size.y * 0.5
	draw_line(Vector2(step * 0.5, high), Vector2(step * (shown - 0.5), high), Color(EDGE, 0.35), 1.0)
	for i: int in shown:
		var at: Vector2 = Vector2(step * (i + 0.5), high)
		var shape: PackedVector2Array = [at + Vector2(0, -reach), at + Vector2(reach, 0), at + Vector2(0, reach), at + Vector2(-reach, 0)]
		var is_done: bool = first + i < done
		draw_colored_polygon(shape, FULL if is_done else DARK)
		if is_done:
			draw_colored_polygon([shape[0], shape[1], at], Color(1.0, 0.9, 0.66))
		shape.append(shape[0])
		draw_polyline(shape, FULL if first + i == done else EDGE, 2.0 if first + i == done else 1.4, true)
