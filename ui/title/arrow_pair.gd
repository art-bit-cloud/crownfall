class_name ArrowPair
extends Control
## Two small arrows inside a key of the title. Drawn, because the font does not have them.

const INK: Color = Color("f4e1bb")
const REACH: float = 5.5

var is_upright: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(38.0, 24.0)


func _draw() -> void:
	for side: float in [-1.0, 1.0]:
		var way: Vector2 = Vector2(0.0, side) if is_upright else Vector2(side, 0.0)
		var middle: Vector2 = size * 0.5 + Vector2(side * 9.0, 0.0)
		var across: Vector2 = way.orthogonal()
		draw_colored_polygon([middle + way * REACH, middle - way * REACH * 0.7 + across * REACH, middle - way * REACH * 0.7 - across * REACH], INK)
