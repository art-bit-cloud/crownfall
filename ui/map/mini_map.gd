class_name MiniMap
extends Control
## A translucent map in the corner, always with the north up: what stops the hero in pale lines, the road in dots, the places with their names.
## It only shows where he has already been near. The image comes from tools/build_world.gd.

enum Kind { FIRE, PLACE, CHEST, BATTLE }

const IMAGE: String = "res://assets/map/world/map.res"
const PAINT: Shader = preload("res://ui/map/mini_map.gdshader")
const SIDE: float = 300.0
const MARGIN: Vector2 = Vector2(36.0, 34.0)
## Metres from side to side.
const SPAN: float = 150.0
## One dot of what was seen for each 4 m, and how far the hero sees.
const CELL: float = 4.0
const SIGHT: float = 52.0
const DOT_STEP: float = 7.0
const ROAD: Color = Color(0.45, 0.78, 0.95, 0.85)
const HERO: Color = Color(1.0, 0.56, 0.16)
const ENEMY: Color = Color(0.95, 0.20, 0.14, 0.95)
const GOAL: Color = Color(1.0, 0.76, 0.22)
const COLORS: Dictionary[Kind, Color] = {Kind.FIRE: Color(0.42, 0.80, 1.0), Kind.PLACE: Color(0.86, 0.84, 0.96), Kind.CHEST: Color(1.0, 0.80, 0.34), Kind.BATTLE: Color(1.0, 0.36, 0.22)}

var marks: Array[Dictionary] = []
## Where the open missions are. They are always seen: the far ones as an arrow at the edge.
var goals: Array[Vector2] = []

var _player: Player
var _world: OpenWorld
var _glass: ColorRect = ColorRect.new()
var _paint: ShaderMaterial = ShaderMaterial.new()
var _seen: Image
var _seen_picture: ImageTexture
var _last: Vector2 = Vector2.INF
var _middle: Vector2
var _road: PackedVector2Array = []
var _pen: Control = Control.new()


func _init() -> void:
	name = "MiniMap"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func follow(player: Player, world: OpenWorld) -> void:
	_player = player
	_world = world
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -MARGIN.x - SIDE
	offset_right = -MARGIN.x
	offset_top = MARGIN.y
	offset_bottom = MARGIN.y + SIDE
	var land: Rect2 = OpenWorld.LAND
	_seen = Image.create(int(land.size.x / CELL), int(land.size.y / CELL), false, Image.FORMAT_L8)
	_seen_picture = ImageTexture.create_from_image(_seen)
	_paint.shader = PAINT
	_paint.set_shader_parameter(&"map", load(IMAGE))
	_paint.set_shader_parameter(&"seen", _seen_picture)
	_paint.set_shader_parameter(&"reach", Vector2.ONE * SPAN / land.size)
	_paint.set_shader_parameter(&"dot_size", SPAN / SIDE)
	_glass.material = _paint
	for part: Control in [_glass, _pen]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
	_pen.draw.connect(_draw_marks)
	var line: Curve2D = load("res://assets/map/world/road.res")
	line.bake_interval = DOT_STEP
	_road = line.get_baked_points()


func add_mark(at: Vector2, title: StringName, kind: Kind) -> void:
	marks.append({"at": at, "title": title, "kind": kind})


func drop_mark(at: Vector2) -> void:
	marks = marks.filter(func(mark: Dictionary) -> bool: return mark["at"] != at)


## How much of a place the hero has already seen, from 0 to 1.
func known(at: Vector2) -> float:
	var dot: Vector2i = Vector2i((at - OpenWorld.LAND.position) / CELL)
	return _seen.get_pixelv(dot).r if Rect2i(Vector2i.ZERO, _seen.get_size()).has_point(dot) else 0.0


## From the metres of the world to the dots of this control.
func to_map(at: Vector2) -> Vector2:
	return (at - _middle) / SPAN * SIDE + Vector2.ONE * SIDE * 0.5


func _process(_delta: float) -> void:
	if _player == null or not is_visible_in_tree():
		return
	var here: Vector3 = _world.to_local(_player.get_global_transform_interpolated().origin)
	_middle = Vector2(here.x, here.z)
	if _middle.distance_to(_last) > 3.0:
		_last = _middle
		_look_around()
	_paint.set_shader_parameter(&"middle", (_middle - OpenWorld.LAND.position) / OpenWorld.LAND.size)
	_pen.queue_redraw()


func _look_around() -> void:
	var middle: Vector2 = (_middle - OpenWorld.LAND.position) / CELL
	var reach: int = ceili(SIGHT / CELL)
	for z: int in range(maxi(int(middle.y) - reach, 0), mini(int(middle.y) + reach + 1, _seen.get_height())):
		for x: int in range(maxi(int(middle.x) - reach, 0), mini(int(middle.x) + reach + 1, _seen.get_width())):
			var light: float = 1.0 - smoothstep(SIGHT * 0.72, SIGHT, Vector2(x + 0.5, z + 0.5).distance_to(middle) * CELL)
			if light > _seen.get_pixel(x, z).r:
				_seen.set_pixel(x, z, Color(light, light, light))
	_seen_picture.update(_seen)


func _is_inside(at: Vector2, room: float) -> bool:
	return Rect2(Vector2.ZERO, Vector2.ONE * SIDE).grow(-room).has_point(at)


func _draw_marks() -> void:
	for p: Vector2 in _road:
		var at: Vector2 = to_map(p)
		if _is_inside(at, 10.0) and known(p) > 0.4:
			_pen.draw_circle(at, 2.0, ROAD, true, -1.0, true)
	for mark: Dictionary in marks:
		var at: Vector2 = to_map(mark["at"])
		if mark["kind"] == Kind.BATTLE:
			# it is heard from far: at the edge of the map it still says to which side it is
			_draw_place(at.clamp(Vector2.ONE * 16.0, Vector2.ONE * (SIDE - 16.0)), Kind.BATTLE, tr(mark["title"]))
			continue
		if _is_inside(at, 14.0) and known(mark["at"]) > 0.4:
			_draw_place(at, mark["kind"], tr(mark["title"]) if mark["title"] != &"" else "")
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		# game that means no harm is found with the eyes
		if enemy == null or not enemy.is_alive() or (enemy is Animal and not (enemy as Animal).is_hunting()):
			continue
		var place: Vector3 = _world.to_local(enemy.global_position)
		var at: Vector2 = to_map(Vector2(place.x, place.z))
		if _is_inside(at, 8.0):
			_pen.draw_circle(at, 3.4, Color(0.0, 0.0, 0.0, 0.6), true, -1.0, true)
			_pen.draw_circle(at, 2.5, ENEMY, true, -1.0, true)
	for goal: Vector2 in goals:
		_draw_goal(to_map(goal))
	# an arrow and not only a dot: the map does not turn with the view
	var way: Vector2 = Vector2.from_angle(-_player.view_yaw - PI * 0.5)
	var middle: Vector2 = Vector2.ONE * SIDE * 0.5
	var side: Vector2 = way.orthogonal()
	var arrow: PackedVector2Array = [middle + way * 9.5, middle - way * 6.0 + side * 6.0, middle - way * 2.8, middle - way * 6.0 - side * 6.0]
	_pen.draw_colored_polygon(arrow, HERO)
	arrow.append(arrow[0])
	_pen.draw_polyline(arrow, Color(0.10, 0.04, 0.0, 0.9), 1.4, true)


func _draw_goal(at: Vector2) -> void:
	const ROOM: float = 15.0
	if _is_inside(at, ROOM):
		var beat: float = fmod(Time.get_ticks_msec() * 0.0007, 1.0)
		_pen.draw_arc(at, 7.0 + beat * 9.0, 0.0, TAU, 32, Color(GOAL, 0.8 * (1.0 - beat)), 1.8, true)
		_pen.draw_circle(at, 7.5, Color(0.0, 0.0, 0.0, 0.65), true, -1.0, true)
		_pen.draw_circle(at, 7.5, GOAL, false, 1.8, true)
		_pen.draw_circle(at, 3.0, GOAL, true, -1.0, true)
		return
	var middle: Vector2 = Vector2.ONE * SIDE * 0.5
	var way: Vector2 = (at - middle).normalized()
	var edge: Vector2 = middle + way * ((SIDE * 0.5 - ROOM) / maxf(absf(way.x), absf(way.y)))
	var tip: PackedVector2Array = [edge + way * 9.0, edge - way * 6.0 + way.orthogonal() * 7.5, edge - way * 6.0 - way.orthogonal() * 7.5]
	_pen.draw_colored_polygon(tip, GOAL)
	tip.append(tip[0])
	_pen.draw_polyline(tip, Color(0.0, 0.0, 0.0, 0.75), 1.6, true)


func _draw_place(at: Vector2, kind: Kind, title: String) -> void:
	var color: Color = COLORS[kind]
	_pen.draw_circle(at, 9.0, Color(color, 0.16), true, -1.0, true)
	if kind == Kind.CHEST:
		_pen.draw_rect(Rect2(at - Vector2(4.5, 3.5), Vector2(9.0, 7.0)), color, false, 1.6, true)
		_pen.draw_line(at + Vector2(-4.5, -0.4), at + Vector2(4.5, -0.4), color, 1.4, true)
	elif kind == Kind.BATTLE:
		for way: float in [-1.0, 1.0]:
			_pen.draw_line(at + Vector2(-5.5 * way, -5.5), at + Vector2(5.5 * way, 5.5), Color(0.0, 0.0, 0.0, 0.7), 5.0, true)
		for way: float in [-1.0, 1.0]:
			_pen.draw_line(at + Vector2(-5.5 * way, -5.5), at + Vector2(5.5 * way, 5.5), color, 2.6, true)
	else:
		var tip: PackedVector2Array = [at + Vector2(0, -7), at + Vector2(5, 0), at + Vector2(0, 7), at + Vector2(-5, 0)]
		_pen.draw_colored_polygon(tip, color)
	if title == "":
		return
	var font: Font = get_theme_font(&"font", &"HudLabel")
	var wide: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var foot: Vector2 = Vector2(clampf(at.x - wide * 0.5, 6.0, SIDE - wide - 6.0), at.y - 12.0 if at.y > 34.0 else at.y + 25.0)
	_pen.draw_string_outline(font, foot, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0, 0, 0, 0.75))
	_pen.draw_string(font, foot, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.94, 0.93, 0.88))
