class_name MiniMap
extends Control
## The small map in the corner: the land in relief, turning with the view, the way to the open mission in gold and what is near.
## It only shows where he has already been near. The images come from tools/build_world.gd. MapScreen shows the whole valley with the same marks.

enum Kind { FIRE, PLACE, CHEST, GATE, BATTLE }

const PLACES: String = "res://assets/map/world/"
const PAINT: Shader = preload("res://ui/map/mini_map.gdshader")
const SIZE: Vector2 = Vector2(372.0, 250.0)
const MARGIN: Vector2 = Vector2(36.0, 62.0)
const CORNER: int = 22
## The eye of the map: metres from the hero, how much it looks down, how large and how far from the top the hero stands (both in heights of the map).
const AWAY: float = 135.0
const PITCH: float = 0.92
const FOCUS: float = SIZE.y * 0.98
const HERO_DOWN: float = SIZE.y * 0.64
## The hills look a little higher than they are.
const RAISE: float = 1.25
## One dot of what was seen for each 4 m, and how far the hero sees.
const CELL: float = 4.0
const SIGHT: float = 74.0
const DOT_STEP: float = 7.0

var marks: Array[Dictionary] = []
## Where the open missions are, the one to follow first. They are always seen: the far ones wait at the edge.
var goals: Array[Vector2] = []

var _player: Player
var _world: OpenWorld
var _glass: ColorRect = ColorRect.new()
var _paint: ShaderMaterial = ShaderMaterial.new()
var _seen: Image
var _seen_picture: ImageTexture
var _last: Vector2 = Vector2.INF
var _middle: Vector2
var _ahead: Vector2 = Vector2.DOWN
var _ground: float = INF
var _road: PackedVector2Array = []
var _frame: StyleBoxFlat = StyleBoxFlat.new()
var _chip: StyleBoxFlat = StyleBoxFlat.new()
var _pen: Control = Control.new()


func _init() -> void:
	name = "MiniMap"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func follow(player: Player, world: OpenWorld) -> void:
	_player = player
	_world = world
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -MARGIN.x - SIZE.x
	offset_right = -MARGIN.x
	offset_top = MARGIN.y
	offset_bottom = MARGIN.y + SIZE.y
	var land: Rect2 = OpenWorld.LAND
	_seen = Image.create(int(land.size.x / CELL), int(land.size.y / CELL), false, Image.FORMAT_L8)
	_seen_picture = ImageTexture.create_from_image(_seen)
	_paint.shader = PAINT
	teach(_paint)
	for value: Array in [[&"size", SIZE], [&"distance_away", AWAY], [&"pitch", PITCH], [&"focus", FOCUS], [&"hero_down", HERO_DOWN], [&"raise", RAISE], [&"corner", float(CORNER)]]:
		_paint.set_shader_parameter(value[0], value[1])
	_glass.material = _paint
	for part: Control in [_glass, _pen]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
	_frame.draw_center = false
	_frame.border_color = Color(0.553, 0.514, 0.408)
	_frame.set_border_width_all(2)
	_frame.set_corner_radius_all(CORNER)
	_frame.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_frame.shadow_size = 5
	_chip.bg_color = Color(0.055, 0.051, 0.043, 0.86)
	_chip.set_corner_radius_all(7)
	_pen.draw.connect(_draw_marks)
	var line: Curve2D = (load(PLACES + "road.res") as Curve2D).duplicate()
	line.bake_interval = DOT_STEP
	_road = line.get_baked_points()


## The images of the land, for the small map and for the large one.
func teach(paint: ShaderMaterial) -> void:
	paint.set_shader_parameter(&"map", load(PLACES + "map.res"))
	paint.set_shader_parameter(&"life", load(PLACES + "life.res"))
	paint.set_shader_parameter(&"heights", load(PLACES + "height.res"))
	paint.set_shader_parameter(&"seen", _seen_picture)
	paint.set_shader_parameter(&"ruin", Expedition.RUIN)
	paint.set_shader_parameter(&"route", route())


func add_mark(at: Vector2, title: StringName, kind: Kind) -> void:
	marks.append({"at": at, "title": title, "kind": Kind.GATE if title == &"MAP_GATE" else kind})


func drop_mark(at: Vector2) -> void:
	marks = marks.filter(func(mark: Dictionary) -> bool: return mark["at"] != at)


## How much of a place the hero has already seen, from 0 to 1.
func known(at: Vector2) -> float:
	var dot: Vector2i = Vector2i((at - OpenWorld.LAND.position) / CELL)
	return _seen.get_pixelv(dot).r if Rect2i(Vector2i.ZERO, _seen.get_size()).has_point(dot) else 0.0


## Where the enemies that are awake stand. Game that means no harm is found with the eyes.
func foes() -> PackedVector2Array:
	var places: PackedVector2Array = []
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and enemy.is_alive() and not (enemy is Animal and not (enemy as Animal).is_hunting()):
			var place: Vector3 = _world.to_local(enemy.global_position)
			places.append(Vector2(place.x, place.z))
	return places


## Where the hero is and where he looks, in the metres of the world.
func hero_at() -> Vector2:
	return _middle


func looks_to() -> Vector2:
	return _ahead


## The stretch of the road between the hero and the first mission: from which z to which z.
func route() -> Vector2:
	if goals.is_empty() or _road.is_empty():
		return Vector2.ZERO
	var ends: Array[float] = []
	for at: Vector2 in [_middle, goals[0]]:
		var best: Vector2 = _road[0]
		for p: Vector2 in _road:
			if p.distance_squared_to(at) < best.distance_squared_to(at):
				best = p
		ends.append(best.y)
	return Vector2(minf(ends[0], ends[1]), maxf(ends[0], ends[1]))


## From the metres of the world to the dots of this control, the same way as the shader. Behind the eye it gives a place far below.
func to_map(at: Vector2, over: float = 0.0) -> Vector2:
	var away: Vector2 = at - (_middle - _ahead * AWAY * cos(PITCH))
	var up: float = (_world.height(at.x, at.y) * RAISE + over) - (_ground + AWAY * sin(PITCH))
	var forward: float = away.dot(_ahead)
	var deep: float = forward * cos(PITCH) - up * sin(PITCH)
	var side: float = away.dot(Vector2(-_ahead.y, _ahead.x))
	if deep < 20.0:
		return Vector2(SIZE.x * 0.5 + side * 20.0, SIZE.y * 20.0)
	return Vector2(SIZE.x * 0.5 + side / deep * FOCUS, HERO_DOWN - (forward * sin(PITCH) + up * cos(PITCH)) / deep * FOCUS)


func _process(delta: float) -> void:
	if _player == null or not is_visible_in_tree():
		return
	var here: Vector3 = _world.to_local(_player.get_global_transform_interpolated().origin)
	_middle = Vector2(here.x, here.z)
	_ahead = Vector2.from_angle(-_player.view_yaw - PI * 0.5)
	var ground: float = _world.height(_middle.x, _middle.y) * RAISE
	# the small bumps of the way do not shake the map
	_ground = ground if absf(ground - _ground) > 12.0 else lerpf(_ground, ground, 1.0 - exp(-delta * 6.0))
	if _middle.distance_to(_last) > 3.0:
		_last = _middle
		_look_around()
	_paint.set_shader_parameter(&"hero", _middle)
	_paint.set_shader_parameter(&"ahead", _ahead)
	_paint.set_shader_parameter(&"ground", _ground)
	_paint.set_shader_parameter(&"route", route())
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


static func _is_inside(at: Vector2, room: float) -> bool:
	return Rect2(Vector2.ZERO, SIZE).grow(-room).has_point(at)


## What is outside waits at the edge, on the side where it is.
static func to_edge(at: Vector2, room: float) -> Vector2:
	if _is_inside(at, room):
		return at
	var middle: Vector2 = Vector2(SIZE.x * 0.5, HERO_DOWN)
	var way: Vector2 = at - middle
	var wide: float = (SIZE.x * 0.5 - room) / maxf(absf(way.x), 0.001)
	var tall: float = ((SIZE.y - HERO_DOWN - room) if way.y > 0.0 else (HERO_DOWN - room)) / maxf(absf(way.y), 0.001)
	return middle + way * minf(wide, tall)


func _draw_marks() -> void:
	# the first picture comes before the first look at the hero
	if not is_finite(_ground):
		return
	var font: Font = get_theme_font(&"font", MapIcons.LETTERS)
	_pen.draw_style_box(_frame, Rect2(Vector2.ZERO, SIZE))
	MapIcons.write(_pen, font, Vector2(0.0, -11.0), tr(&"PLACE_WORLD"), 20, Color(0.93, 0.91, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, SIZE.x - 8.0)
	for mark: Dictionary in marks:
		var at: Vector2 = to_map(mark["at"], 3.0)
		if mark["kind"] == Kind.BATTLE:
			# it is heard from far: at the edge of the map it still says to which side it is
			MapIcons.mark(_pen, Kind.BATTLE, to_edge(at, 16.0))
			continue
		# the mission is drawn over its place, so what is right under it waits
		var is_under: bool = goals.any(func(goal: Vector2) -> bool: return to_map(goal, 14.0).distance_to(at) < 26.0)
		if not is_under and _is_inside(at, 16.0) and known(mark["at"]) > 0.4:
			MapIcons.mark(_pen, mark["kind"], at)
	for foe: Vector2 in foes():
		var at: Vector2 = to_map(foe, 2.0)
		if _is_inside(at, 10.0):
			MapIcons.shape(_pen, MapIcons.FOE, at, 0.9, MapIcons.FOE_COLOR)
	for i: int in range(goals.size() - 1, -1, -1):
		MapIcons.goal(_pen, font, to_edge(to_map(goals[i], 14.0), 19.0), i == 0)
	MapIcons.shape(_pen, MapIcons.HERO, Vector2(SIZE.x * 0.5, HERO_DOWN), 1.0, MapIcons.HERO_COLOR)
	# the north goes around the edge, because the map turns with the view
	var side: Vector2 = Vector2(-_ahead.y, _ahead.x)
	var north: Vector2 = to_edge(Vector2(SIZE.x * 0.5, HERO_DOWN) + Vector2(Vector2.UP.dot(side), -Vector2.UP.dot(_ahead)) * 900.0, 17.0)
	_pen.draw_circle(north, 11.0, _chip.bg_color, true, -1.0, true)
	_pen.draw_string(font, north + Vector2(-20.0, 5.5), "N", HORIZONTAL_ALIGNMENT_CENTER, 40.0, 15, Color(0.93, 0.91, 0.85))
	var key: String = Settings.prompt(&"map")
	if Settings.using_controller:
		key = "%s %s" % [Settings.prompt(&"pad_shift"), key]
	var wide: float = maxf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0, 24.0)
	var spot: Rect2 = Rect2(SIZE - Vector2(wide + 12.0, 34.0), Vector2(wide, 22.0))
	_pen.draw_style_box(_chip, spot)
	_pen.draw_string(font, spot.position + Vector2(0.0, 16.5), key, HORIZONTAL_ALIGNMENT_CENTER, wide, 15, Color(0.79, 0.75, 0.65))
