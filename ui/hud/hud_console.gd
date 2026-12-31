class_name HudConsole
extends Control
## The low panel in the middle: flat, dark, with one thin line of old bronze. It holds the portrait, the abilities, the bars and what is worn.

const GROUND: Color = Color(0.035, 0.040, 0.050, 0.94)
const TOP: Color = Color(0.085, 0.090, 0.105, 0.94)
const BRONZE: Color = Color("6b5a3e")
const DARK: Color = Color(0.0, 0.0, 0.0, 0.85)
const CUT: float = 14.0
const TILE: float = 52.0
## The weapon, the chest and the first amulet. The rest is in the inventory.
const SHOWN: Array[int] = [ItemData.Slot.WEAPON, ItemData.Slot.ARMOR, ItemData.Slot.AMULET]

## Middle and reach of the portrait, inside this control.
@export var portrait_middle: Vector2 = Vector2(50.0, 62.0)
@export var portrait_reach: float = 52.0
## Where the part of what is worn begins.
@export var line_at: float = 532.0

var portrait: Texture2D:
	set(value):
		portrait = value
		queue_redraw()
var level: int = 1:
	set(value):
		level = value
		queue_redraw()

var _tiles: Array[ItemTile] = []


func show_gear() -> void:
	for tile: ItemTile in _tiles:
		tile.queue_free()
	_tiles.clear()
	for slot: int in SHOWN:
		var tile: ItemTile = ItemTile.for_item(Session.inventory.equipped[slot], TILE)
		tile.focus_mode = Control.FOCUS_NONE
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.position = Vector2(line_at + 14.0 + slot * (TILE + 4.0), 8.0)
		add_child(tile)
		_tiles.append(tile)


func _draw() -> void:
	var left: float = portrait_middle.x
	var shape: PackedVector2Array = [Vector2(left, 0.0), Vector2(size.x - CUT, 0.0), Vector2(size.x, CUT), Vector2(size.x, size.y), Vector2(left, size.y)]
	draw_polygon(shape, [TOP, TOP, TOP, GROUND, GROUND])
	var edge: PackedVector2Array = [Vector2(left, 0.0), Vector2(size.x - CUT, 0.0), Vector2(size.x, CUT), size]
	draw_polyline(edge, DARK, 5.0, true)
	draw_polyline(edge, BRONZE, 1.5, true)
	draw_line(Vector2(line_at, 10.0), Vector2(line_at, size.y - 12.0), Color(BRONZE, 0.55), 1.0)
	draw_circle(portrait_middle, portrait_reach + 5.0, Color(0.02, 0.022, 0.028), true, -1.0, true)
	if portrait != null:
		# The picture leaves a margin for a frame: here it fills the ring.
		var side: Vector2 = Vector2.ONE * portrait_reach * 2.0 / 0.89
		draw_texture_rect(portrait, Rect2(portrait_middle - side * 0.5, side), false)
	draw_arc(portrait_middle, portrait_reach + 1.0, 0.0, TAU, 72, DARK, 4.0, true)
	draw_arc(portrait_middle, portrait_reach + 4.0, 0.0, TAU, 72, BRONZE, 2.0, true)
	var seal: Vector2 = portrait_middle + Vector2(37.0, 37.0)
	draw_circle(seal, 17.0, BRONZE, true, -1.0, true)
	draw_circle(seal, 15.0, Color(0.035, 0.04, 0.05), true, -1.0, true)
	var font: Font = get_theme_font(&"font", &"HudLabel")
	draw_string(font, seal + Vector2(-17.0, 6.0), str(level), HORIZONTAL_ALIGNMENT_CENTER, 34.0, 17, Color("e9dcc0"))
