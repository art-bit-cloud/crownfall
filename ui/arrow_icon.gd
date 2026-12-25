class_name ArrowIcon
extends Control
## Green "better" arrow. Drawn, because the font may not have the glyph.


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5, 0), Vector2(w, h * 0.55), Vector2(w * 0.68, h * 0.55),
			Vector2(w * 0.68, h), Vector2(w * 0.32, h), Vector2(w * 0.32, h * 0.55), Vector2(0, h * 0.55)]), Color(0.36, 0.95, 0.42))
