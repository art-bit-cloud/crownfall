class_name ClassMarks
extends Control
## Five diamonds, some of them lit.

const TOTAL: int = 5
const STEP: float = 34.0
const LIT: Color = Color(0.90, 0.74, 0.45)
const DARK: Color = Color(0.66, 0.54, 0.33, 0.28)

var count: int = 0:
	set(value):
		count = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(STEP * TOTAL, 34)


func _draw() -> void:
	for i: int in TOTAL:
		var at: Vector2 = Vector2(STEP * (i + 0.5), size.y * 0.5)
		var shape: PackedVector2Array = [at + Vector2(0, -10), at + Vector2(10, 0), at + Vector2(0, 10), at + Vector2(-10, 0)]
		draw_colored_polygon(shape, LIT if i < count else DARK)
