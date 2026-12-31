class_name HudConsole
extends Control
## The corner of the hero: the portrait of the class in a thin frame of old gold, with the level. The bars go beside it.

const BRONZE: Color = Color("8d7748")
const GROUND: Color = Color(0.02, 0.022, 0.024, 0.78)
const DARK: Color = Color(0.0, 0.0, 0.0, 0.7)
const SEAL: float = 30.0

var portrait: Texture2D:
	set(value):
		portrait = value
		queue_redraw()
var level: int = 1:
	set(value):
		level = value
		queue_redraw()


func _draw() -> void:
	var box: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(box, GROUND)
	if portrait != null:
		draw_texture_rect(portrait, box.grow(2.0), false)
	draw_frame(self, box)
	var seal: Rect2 = Rect2(size - Vector2(SEAL, SEAL) + Vector2(5.0, 5.0), Vector2(SEAL, SEAL))
	draw_rect(seal, Color(0.03, 0.032, 0.036, 0.96))
	draw_rect(seal, BRONZE, false, 1.5)
	var font: Font = get_theme_font(&"font", &"HudLabel")
	draw_string(font, seal.position + Vector2(0.0, 21.0), str(level), HORIZONTAL_ALIGNMENT_CENTER, SEAL, 17, Color("e9dcc0"))


## Gold above and below, longer than the box and thinner at the ends, with almost nothing on the sides.
static func draw_frame(on: CanvasItem, box: Rect2, color: Color = BRONZE) -> void:
	var clear: Color = Color(color, 0.0)
	for y: float in [box.position.y, box.end.y]:
		var way: float = -1.0 if y == box.position.y else 1.0
		on.draw_line(Vector2(box.position.x, y), Vector2(box.end.x, y), DARK, 4.0)
		on.draw_line(Vector2(box.position.x, y), Vector2(box.end.x, y), color, 1.6, true)
		on.draw_polyline_colors([Vector2(box.position.x, y), Vector2(box.position.x - 9.0, y)], [color, clear], 1.6, true)
		on.draw_polyline_colors([Vector2(box.end.x, y), Vector2(box.end.x + 9.0, y)], [color, clear], 1.6, true)
		var middle: Vector2 = Vector2(box.get_center().x, y)
		on.draw_colored_polygon([middle + Vector2(-9.0, 0.0), middle + Vector2(0.0, way * 4.0), middle + Vector2(9.0, 0.0), middle + Vector2(0.0, -way * 2.0)], color)
	for x: float in [box.position.x, box.end.x]:
		on.draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), Color(color, 0.4), 1.0, true)
