class_name KingCrowns
extends Control
## Seven small crowns over the groove of the blade. One burns for each king that fell.

const SHAPE: PackedVector2Array = [Vector2(-15, 11), Vector2(-20, -9), Vector2(-9, 0), Vector2(0, -14), Vector2(9, 0), Vector2(20, -9), Vector2(15, 11)]
const COLD: Color = Color(0.46, 0.45, 0.43)
const FIRE: Color = Color(1.0, 0.42, 0.06)
const HOT: Color = Color(1.0, 0.80, 0.42)
const GAP: float = 30.0

var kings: int = 0:
	set(value):
		kings = value
		queue_redraw()


func _draw() -> void:
	var step: float = size.x / Campaign.KINGS
	var middle: float = size.y * 0.5
	for i: int in Campaign.KINGS:
		var at: Vector2 = Vector2(step * (i + 0.5), middle)
		var is_lit: bool = i < kings
		if i > 0:
			draw_line(at - Vector2(step - GAP, 0.0), at - Vector2(GAP, 0.0), Color(FIRE, 0.7) if is_lit else Color(COLD, 0.35), 2.0, true)
		var shape: PackedVector2Array = Transform2D(0.0, at) * SHAPE
		var ring: PackedVector2Array = shape + PackedVector2Array([shape[0], shape[1]])
		if is_lit:
			for width: float in [22.0, 14.0, 8.0]:
				draw_polyline(ring, Color(FIRE, 0.12), width, true)
		else:
			draw_polyline(ring, Color(0.02, 0.02, 0.02, 0.8), 5.0, true)
		draw_colored_polygon(shape, HOT if is_lit else COLD.darkened(0.25))
		draw_polyline(ring, Color(1.0, 0.93, 0.7) if is_lit else COLD, 1.5, true)
		draw_line(at + Vector2(-13.0, 6.0), at + Vector2(13.0, 6.0), Color(0.45, 0.14, 0.0) if is_lit else Color(0.1, 0.1, 0.1), 2.0, true)
