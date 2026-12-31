class_name ItemTile
extends Button
## A square with a picture, the frame in the color of the rarity and its shape in the corner. The light frame is the focus.

const FRAME: Texture2D = preload("res://assets/ui/inventory/frame.png")
const EMPTY: Texture2D = preload("res://assets/ui/inventory/empty.png")
const FOCUS: Texture2D = preload("res://assets/ui/inventory/focus.png")
const BETTER: Texture2D = preload("res://assets/ui/inventory/better.png")
const ON: Texture2D = preload("res://assets/ui/inventory/on.png")
const GROUND: Color = Color(0.045, 0.05, 0.065)
const PLAIN: Color = Color(0.72, 0.68, 0.6)

var picture: Texture2D
## Without rarity, -1.
var rarity: int = -1
var fills: bool = false
var is_better: bool = false
var is_on: bool = false
var has_frame: bool = true
## Known, but not his yet.
var dims: bool = false
## Nothing here: only the place.
var is_empty: bool = false


static func for_item(item: ItemInstance, side: float) -> ItemTile:
	var tile: ItemTile = ItemTile.new()
	tile.custom_minimum_size = Vector2.ONE * side
	tile.size = tile.custom_minimum_size
	if item == null:
		tile.is_empty = true
	else:
		tile.picture = ItemArt.of(item)
		tile.fills = ItemArt.has_ground(item)
		tile.rarity = item.rarity
	return tile


func _init() -> void:
	for style: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())


func _ready() -> void:
	if is_empty:
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var all: Rect2 = Rect2(Vector2.ZERO, size)
	if is_empty:
		draw_texture_rect(EMPTY, all, false)
		return
	var tint: Color = Rarity.COLORS[rarity] if rarity >= 0 else PLAIN
	draw_rect(all.grow(-3.0), GROUND.lerp(tint, 0.1 if rarity > 0 else 0.03))
	if picture != null:
		var room: Rect2 = all.grow(-3.0 if fills else -size.x * 0.1)
		var share: Vector2 = picture.get_size() / maxf(picture.get_width(), picture.get_height())
		draw_texture_rect(picture, Rect2(room.get_center() - room.size * share * 0.5, room.size * share), false, Color(0.34, 0.36, 0.42) if dims else Color.WHITE)
	if has_frame:
		draw_texture_rect(FRAME, all, false, tint)
	if rarity > 0:
		var points: PackedVector2Array = []
		for point: Vector2 in Rarity.shape(rarity):
			points.append(Vector2(17.0, 17.0) + point * 8.0)
		draw_colored_polygon(points, tint)
		points.append(points[0])
		draw_polyline(points, Color(0, 0, 0, 0.8), 2.0, true)
	if is_better:
		draw_texture_rect(BETTER, Rect2(size - Vector2(25.0, 29.0), Vector2(19.0, 23.0)), false)
	if has_focus() or is_hovered():
		draw_texture_rect(FOCUS, all.grow(2.0), false, Color.WHITE if has_focus() else Color(1, 1, 1, 0.55))
	if is_on:
		draw_texture_rect(ON, Rect2(size - Vector2(26.0, 24.0), Vector2(30.0, 30.0)), false)
