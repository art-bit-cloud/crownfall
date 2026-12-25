class_name RarityIcon
extends Control
## Draws the rarity shape: circle, diamond, star or crown.

var rarity: int = 0:
	set(value):
		rarity = value
		queue_redraw()


func _draw() -> void:
	var points: PackedVector2Array = []
	var radius: float = minf(size.x, size.y) * 0.5
	for point: Vector2 in Rarity.shape(rarity):
		points.append(size * 0.5 + point * radius)
	draw_colored_polygon(points, Rarity.COLORS[rarity])
	points.append(points[0])
	draw_polyline(points, Color(0, 0, 0, 0.6), 2.0, true)
