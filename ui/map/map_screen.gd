class_name MapScreen
extends GameScreen
## The whole valley, with the north up: what was seen, the places with their names, the missions and the hero.

## The part of the world on the sheet, in metres, and how tall the sheet is.
const SHOWN: Rect2 = Rect2(-256.0, 474.0, 512.0, 550.0)
const TALL: float = 810.0
const LEGEND: Array[Array] = [[MiniMap.Kind.FIRE, &"MAP_REST"], [MiniMap.Kind.PLACE, &"MAP_SPOT"], [MiniMap.Kind.GATE, &"MAP_BACK"], [MiniMap.Kind.CHEST, &"MAP_CHEST"],
	[MiniMap.Kind.BATTLE, &"MAP_BATTLE"]]

var _map: MiniMap
var _sheet: ColorRect = ColorRect.new()
var _paint: ShaderMaterial = ShaderMaterial.new()
var _pen: Control = Control.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.020, 0.022, 0.026, 0.93)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_paint.shader = preload("res://ui/map/world_map.gdshader")
	_paint.set_shader_parameter(&"shown", Vector4(SHOWN.position.x, SHOWN.position.y, SHOWN.size.x, SHOWN.size.y))
	_sheet.material = _paint
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var size_half: Vector2 = Vector2(TALL * SHOWN.size.x / SHOWN.size.y, TALL) * 0.5
	_sheet.offset_left = -size_half.x
	_sheet.offset_right = size_half.x
	_sheet.offset_top = -size_half.y + 24.0
	_sheet.offset_bottom = size_half.y + 24.0
	add_child(_sheet)
	_pen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pen.draw.connect(_draw_marks)
	_sheet.add_child(_pen)


func show_map(map: MiniMap) -> MapScreen:
	_map = map
	map.teach(_paint)
	_pen.queue_redraw()
	return self


func hints() -> Array[Array]:
	return [[&"ui_cancel", &"HINT_BACK"]]


func to_sheet(at: Vector2) -> Vector2:
	return (at - SHOWN.position) / SHOWN.size * _sheet.size


func _draw_marks() -> void:
	if not is_instance_valid(_map):
		return
	var font: Font = get_theme_font(&"font", MapIcons.LETTERS)
	var room: Vector2 = _sheet.size
	_pen.draw_rect(Rect2(Vector2.ZERO, room), Color(0.553, 0.514, 0.408), false, 2.0)
	MapIcons.write(_pen, font, Vector2(0.0, -20.0), tr(&"PLACE_WORLD"), 38, Color(0.93, 0.91, 0.85), HORIZONTAL_ALIGNMENT_CENTER, room.x)
	MapIcons.write(_pen, font, Vector2(room.x - 34.0, 34.0), "N", 24)
	var taken: PackedVector2Array = []
	for mark: Dictionary in _map.marks:
		if _map.known(mark["at"]) < 0.4 and mark["kind"] not in [MiniMap.Kind.GATE, MiniMap.Kind.BATTLE]:
			continue
		var at: Vector2 = to_sheet(mark["at"])
		# two marks of the same place stand one under the other
		for other: Vector2 in taken:
			if at.distance_to(other) < 30.0:
				at = other + Vector2(0.0, 32.0)
		taken.append(at)
		MapIcons.mark(_pen, mark["kind"], at, 1.4)
		if mark["title"] != &"":
			MapIcons.write(_pen, font, at + Vector2(28.0, 7.0), tr(mark["title"]), 21)
	for foe: Vector2 in _map.foes():
		MapIcons.shape(_pen, MapIcons.FOE, to_sheet(foe), 1.0, MapIcons.FOE_COLOR)
	for i: int in range(_map.goals.size() - 1, -1, -1):
		MapIcons.goal(_pen, font, to_sheet(_map.goals[i]) + Vector2(0.0, -26.0), i == 0, 1.1)
	MapIcons.shape(_pen, MapIcons.HERO, to_sheet(_map.hero_at()), 1.25, MapIcons.HERO_COLOR, _map.looks_to().angle() + PI * 0.5)
	var side: Vector2 = Vector2(room.x + 64.0, 60.0)
	for line: Array in LEGEND:
		MapIcons.mark(_pen, line[0], side, 1.4)
		MapIcons.write(_pen, font, side + Vector2(30.0, 7.0), tr(line[1]), 21)
		side.y += 50.0
	MapIcons.shape(_pen, MapIcons.FOE, side, 1.4, MapIcons.FOE_COLOR)
	MapIcons.write(_pen, font, side + Vector2(30.0, 7.0), tr(&"MAP_FOE"), 21)
	side.y += 50.0
	MapIcons.goal(_pen, font, side, true)
	MapIcons.write(_pen, font, side + Vector2(30.0, 7.0), tr(&"MAP_MISSION"), 21)
	side.y += 62.0
	_pen.draw_multiline_string(font, side + Vector2(-14.0, 0.0), tr(&"MAP_UNSEEN"), HORIZONTAL_ALIGNMENT_LEFT, 330.0, 19, -1, Color(0.66, 0.63, 0.55))
