class_name OverheadView
extends Node3D
## The square seen from high above, like a board: past the last notch of the zoom the camera climbs and the pointer appears.
## A click on the ground sends the hero there, and a click on a place sends him to it and uses it. Any key of walking takes him back.

## He got to the place that was clicked.
signal arrived(id: StringName)
signal changed

const GLOW: Shader = preload("res://scenes/main/spot_glow.gdshader")
const REACH: float = 400.0
## The point of the way that counts as passed, and the last one.
const PASS: float = 0.6
const STOP: float = 0.3
## Metres before the end where he starts to slow down.
const BRAKE: float = 1.4
## Ticks without getting nearer before he gives up.
const PATIENCE: int = 50
## With the button held he goes after the pointer, one new way at each so many ticks.
const HELD_EVERY: int = 8
## How far from the ground that can be walked a click may fall.
const NEAR_WAY: float = 0.7
## With the pointer at the border of the picture, the view slides that way, no farther than where the hero can go.
const BORDER: float = 24.0
const SLIDE: float = 26.0
## At rest the view leans from the hero to the middle of the room by this share, to show less of what is outside.
const LEAN: float = 0.45
## Pieces that step aside when they stand between the lens and the ground where the hero can be. Their shadows stay.
const ASIDE: Array[String] = ["court_wall", "dead_tree", "namaqualand", "rock_face"]
const GATE: String = "gate_"

var player: Player
var square: Lobby
var is_on: bool = false
var hovered: StringName = &""

var _map: RID
var _region: RID
var _mesh: NavigationMesh
var _way: PackedVector3Array = []
var _step: int = 0
var _wanted: StringName = &""
var _best: float = INF
var _stuck: int = 0
var _held: int = 0
var _is_held: bool = false
var _pointer: Vector2
var _boxes: Dictionary[StringName, AABB] = {}
var _glows: Dictionary[StringName, ShaderMaterial] = {}
var _mark: MeshInstance3D
var _mark_tween: Tween
var _label: Label
var _ears: AudioListener3D
var _rig: CameraRig
## So small in the picture, the hero has a lamp and a thin ring of his own.
var _lamp: Node3D
var _aside: Array[GeometryInstance3D] = []
## The ground that the hero can reach, from above, in the square.
var _room: Rect2


func _ready() -> void:
	_mark = MeshInstance3D.new()
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.62
	ring.outer_radius = 0.78
	var gold: StandardMaterial3D = StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gold.albedo_color = Color(1.6, 1.1, 0.4)
	gold.disable_fog = true
	ring.material = gold
	_mark.mesh = ring
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mark.hide()
	add_child(_mark)
	_lamp = _make_lamp()
	add_child(_lamp)
	var front: CanvasLayer = CanvasLayer.new()
	add_child(front)
	_label = GameScreen.make_label("", &"HudLabel")
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.hide()
	front.add_child(_label)
	# High above, the ears stay with the hero: his steps and the fires are heard as before.
	_ears = AudioListener3D.new()
	add_child(_ears)


func _make_lamp() -> Node3D:
	var lamp: Node3D = Node3D.new()
	lamp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var light: OmniLight3D = OmniLight3D.new()
	light.position = Vector3(-1.6, 3.4, 2.2)
	light.light_color = Color(1.0, 0.86, 0.66)
	light.light_energy = 2.6
	light.omni_range = 6.5
	lamp.add_child(light)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var line: TorusMesh = TorusMesh.new()
	line.inner_radius = 0.74
	line.outer_radius = 0.82
	var pale: StandardMaterial3D = StandardMaterial3D.new()
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pale.albedo_color = Color(1.0, 0.8, 0.45, 0.4)
	pale.disable_fog = true
	line.material = pale
	ring.mesh = line
	ring.scale.y = 0.3
	ring.position.y = 0.06
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp.add_child(ring)
	lamp.hide()
	return lamp


func _exit_tree() -> void:
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
	if _map.is_valid():
		NavigationServer3D.free_rid(_map)


## Once, when the square is ready. The ways are drawn on a map of their own, away from the one of the hunt.
func setup(p_square: Lobby, p_player: Player, p_rig: CameraRig) -> void:
	square = p_square
	player = p_player
	_rig = p_rig
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_active(_map, true)
	_mesh = NavigationMesh.new()
	_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	_mesh.geometry_collision_mask = 1
	_mesh.agent_radius = 0.5
	_mesh.agent_height = 1.75
	_mesh.agent_max_climb = 0.25
	var source: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(_mesh, source, square)
	NavigationServer3D.bake_from_source_geometry_data_async(_mesh, source, _on_drawn)
	for data: Dictionary in square.spots():
		_learn(data["id"])


## The region is born with its ways: one put empty on the map and filled later could stay empty, when both fell on the same moment.
func _on_drawn() -> void:
	if not is_inside_tree():
		return
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_transform(_region, square.global_transform)
	NavigationServer3D.region_set_navigation_mesh(_region, _mesh)
	NavigationServer3D.region_set_map(_region, _map)


## The ways are drawn in the background, a moment after the square opens. Before that a click would lead nowhere.
func is_drawn() -> bool:
	return _map.is_valid() and NavigationServer3D.map_get_closest_point_owner(_map, player.global_position).is_valid()


func turn_on() -> void:
	is_on = true
	_pointer = get_viewport().get_visible_rect().size * 0.5
	_ears.make_current()
	if not _room.has_area():
		_find_aside()
	_step_aside(true)
	_lamp.show()
	_rig.pan = _rest()
	changed.emit()


func turn_off() -> void:
	if not is_on:
		return
	is_on = false
	halt()
	_hover(&"")
	_ears.clear_current()
	_step_aside(false)
	_lamp.hide()
	changed.emit()


func halt() -> void:
	_way = []
	_wanted = &""
	_is_held = false
	if player != null:
		player.input.led = Vector2.ZERO


func is_walking() -> bool:
	return not _way.is_empty()


## The place that was clicked, while he is on the way to it.
func wanted() -> StringName:
	return _wanted


## False when there is no way to that point.
func go_to(where: Vector3, id: StringName = &"") -> bool:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(_map, player.global_position, where, true)
	if way.is_empty() or _flat(where - way[-1]).length() > 1.5:
		return false
	_way = way
	_step = 1 if way.size() > 1 else 0
	_wanted = id
	_best = INF
	_stuck = 0
	return true


## The spot under this ray, or "".
func spot_under(from: Vector3, way: Vector3) -> StringName:
	var found: StringName = &""
	var best: float = INF
	for id: StringName in _boxes:
		var touch: Variant = _boxes[id].intersects_ray(from, way)
		if touch != null and from.distance_to(touch) < best:
			best = from.distance_to(touch)
			found = id
	return found


## The top of a wall is flat too, but no way leads there.
func _is_reached(place: Vector3) -> bool:
	var way: PackedVector3Array = NavigationServer3D.map_get_path(_map, player.global_position, place, true)
	return not way.is_empty() and way[-1].distance_to(place) < 0.5


## The first floor under this ray where somebody can walk; walls in front of it do not count. INF when there is none.
func ground_under(from: Vector3, way: Vector3) -> Vector3:
	var here: Vector3 = from
	for i: int in 64:
		var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(here, from + way * REACH, 1))
		if hit.is_empty():
			break
		var place: Vector3 = hit["position"]
		if (hit["normal"] as Vector3).y > 0.6:
			var near: Vector3 = NavigationServer3D.map_get_closest_point(_map, place)
			if near.distance_to(place) < NEAR_WAY and _is_reached(near):
				return near
		here = place + way * 0.05
	return Vector3.INF


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer = (event as InputEventMouse).position


func _unhandled_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if not is_on or button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	_is_held = false
	if button.pressed and player.has_controls:
		_click(button.position)
	get_viewport().set_input_as_handled()


func _click(at: Vector2) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var from: Vector3 = camera.project_ray_origin(at)
	var way: Vector3 = camera.project_ray_normal(at)
	var id: StringName = spot_under(from, way)
	if id != &"":
		if go_to(square.spot_point(id), id):
			_show_mark(square.spot_point(id))
		return
	var place: Vector3 = ground_under(from, way)
	if place.is_finite() and go_to(place):
		_is_held = true
		_held = 0
		_show_mark(place)


func _physics_process(_delta: float) -> void:
	if not is_on:
		return
	if not player.has_controls or player.is_dead():
		halt()
		return
	if player.input.is_walking_by_hand():
		halt()
	if _is_held:
		_follow_pointer()
	if _way.is_empty():
		player.input.led = Vector2.ZERO
		return
	var left: Vector3 = _flat(_way[_step] - player.global_position)
	while _step < _way.size() - 1 and left.length() < PASS:
		_step += 1
		_best = INF
		left = _flat(_way[_step] - player.global_position)
	var is_last: bool = _step == _way.size() - 1
	if left.length() < _best - 0.02:
		_best = left.length()
		_stuck = 0
	else:
		_stuck += 1
	if is_last and left.length() < STOP or _stuck > PATIENCE:
		var id: StringName = _wanted
		var is_there: bool = left.length() < 1.5 and is_last
		halt()
		if id != &"" and is_there:
			arrived.emit(id)
		return
	var push: float = clampf(left.length() / BRAKE, 0.35, 1.0) if is_last else 1.0
	var side: Vector3 = left.normalized().rotated(Vector3.UP, -player.view_yaw) * push
	player.input.led = Vector2(side.x, side.z)


func _follow_pointer() -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_is_held = false
		return
	_held += 1
	if _held % HELD_EVERY != 0:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var at: Vector2 = _pointer
	var place: Vector3 = ground_under(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if place.is_finite() and place.distance_to(player.global_position) > 1.0:
		go_to(place)


func _process(delta: float) -> void:
	if not is_on:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	_ears.global_transform = Transform3D(camera.global_basis, player.get_global_transform_interpolated().origin + Vector3.UP * 1.6)
	# In front of the mirror he is seen from near, and the ring would lie at his feet.
	_lamp.visible = player.has_controls
	_lamp.global_position = player.get_global_transform_interpolated().origin
	if not player.has_controls:
		_hover(&"")
		return
	_slide(delta)
	var at: Vector2 = _pointer
	_hover(spot_under(camera.project_ray_origin(at), camera.project_ray_normal(at)))
	_label.position = (at + Vector2(44.0, 18.0)).min(get_viewport().get_visible_rect().size - _label.size - Vector2(16.0, 16.0))


func _rest() -> Vector3:
	var middle: Vector2 = _room.get_center()
	return _flat(square.to_global(Vector3(middle.x, 0.0, middle.y)) - player.global_position) * LEAN


## Back to the hero as soon as he walks.
func _slide(delta: float) -> void:
	if is_walking() or player.input.is_walking_by_hand():
		_rig.pan = _rig.pan.lerp(_rest(), 1.0 - exp(-3.0 * delta))
		return
	var size: Vector2 = get_viewport().get_visible_rect().size
	var push: Vector2 = Vector2(float(_pointer.x > size.x - BORDER) - float(_pointer.x < BORDER), float(_pointer.y > size.y - BORDER) - float(_pointer.y < BORDER))
	if push.is_zero_approx():
		return
	var here: Vector3 = square.to_local(player.global_position)
	var goal: Vector3 = here + _rig.pan + ViewMath.ground_direction(push, _rig.get_view_yaw()) * SLIDE * delta
	_rig.pan = Vector3(clampf(goal.x, _room.position.x, _room.end.x) - here.x, 0.0, clampf(goal.z, _room.position.y, _room.end.y) - here.z)


## Every tall piece that hides some ground of the court from the lens.
func _find_aside() -> void:
	var points: PackedVector3Array = []
	var corners: PackedVector3Array = _mesh.get_vertices()
	for i: int in _mesh.get_polygon_count():
		var middle: Vector3 = Vector3.ZERO
		var polygon: PackedInt32Array = _mesh.get_polygon(i)
		for corner: int in polygon:
			middle += corners[corner] / polygon.size()
		if not _is_reached(square.to_global(middle)):
			continue
		for corner: int in polygon:
			points.append(square.to_global(corners[corner]) + Vector3.UP)
		points.append(square.to_global(middle) + Vector3.UP)
	if points.is_empty():
		return
	var first: Vector3 = square.to_local(points[0])
	_room = Rect2(first.x, first.z, 0.0, 0.0)
	for point: Vector3 in points:
		var here: Vector3 = square.to_local(point)
		_room = _room.expand(Vector2(here.x, here.z))
	var way: Vector3 = _rig.high_way()
	for node: Node in square.find_children("*", "GeometryInstance3D", true, false):
		var piece: GeometryInstance3D = node as GeometryInstance3D
		if node.name.begins_with(GATE):
			_aside.append(piece)
		if not ASIDE.any(func(word: String) -> bool: return node.name.begins_with(word)):
			continue
		# Only the heart of the wall: its rough sides reach over the ground in front of it.
		var box: AABB = (piece.global_transform * piece.get_aabb())
		box = AABB(box.position + Vector3(minf(1.0, box.size.x * 0.4), 0.0, minf(1.0, box.size.z * 0.4)), box.size - Vector3(minf(2.0, box.size.x * 0.8), 1.0, minf(2.0, box.size.z * 0.8)))
		for point: Vector3 in points:
			if not box.has_point(point) and box.intersects_ray(point, way) != null:
				_aside.append(piece)
				break


func _step_aside(is_aside: bool) -> void:
	for piece: GeometryInstance3D in _aside:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if is_aside else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _hover(id: StringName) -> void:
	if id == hovered:
		return
	if hovered != &"":
		_light(hovered, false)
	hovered = id
	_label.visible = id != &""
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if id != &"" else Input.CURSOR_ARROW)
	if id == &"":
		return
	_light(id, true)
	var data: Dictionary = Lobby.spot(id)
	_label.text = tr(data["name"]) if data["ready"] else "%s  ·  %s" % [tr(data["name"]), tr(&"SQUARE_SOON")]
	_label.reset_size()


func _piece_of(id: StringName) -> Node3D:
	if id == &"mirror":
		return square.get_node_or_null(^"Mirror") as Node3D
	var piece: Node3D = square.get_node_or_null("Pieces/" + id) as Node3D
	# The portal of the Captive Sky is a gate of its own.
	return square.get_node_or_null(^"Gate") as Node3D if piece == null and id == &"portal" else piece


func _meshes_of(id: StringName) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	var pieces: Array[Node] = []
	var piece: Node3D = _piece_of(id)
	if piece != null:
		pieces.append(piece)
	# What the square puts there by script, and who works there, is in the group of the place.
	for node: Node in get_tree().get_nodes_in_group(Lobby.SPOT_GROUP + id):
		if square.is_ancestor_of(node):
			pieces.append(node)
	for one: Node in pieces:
		if one is MeshInstance3D:
			found.append(one as MeshInstance3D)
		for node: Node in one.find_children("*", "MeshInstance3D", true, false):
			found.append(node as MeshInstance3D)
	return found


## Its box in the world, a little larger so that it is easy to hit.
func _learn(id: StringName) -> void:
	var box: AABB = AABB()
	for mesh: MeshInstance3D in _meshes_of(id):
		var part: AABB = mesh.global_transform * mesh.get_aabb()
		box = part if box.size == Vector3.ZERO else box.merge(part)
	if box.size != Vector3.ZERO:
		_boxes[id] = box.grow(0.3)


func _light(id: StringName, is_lit: bool) -> void:
	if not _glows.has(id):
		_glows[id] = ShaderMaterial.new()
		_glows[id].shader = GLOW
	for mesh: MeshInstance3D in _meshes_of(id):
		mesh.material_overlay = _glows[id] if is_lit else null


func _show_mark(where: Vector3) -> void:
	if _mark_tween != null:
		_mark_tween.kill()
	var gold: StandardMaterial3D = (_mark.mesh as TorusMesh).material
	gold.albedo_color.a = 1.0
	_mark.global_position = where + Vector3.UP * 0.12
	_mark.scale = Vector3(1.7, 0.4, 1.7)
	_mark.show()
	_mark_tween = create_tween().set_parallel()
	_mark_tween.tween_property(_mark, ^"scale", Vector3(0.7, 0.4, 0.7), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_mark_tween.tween_property(gold, ^"albedo_color:a", 0.0, 0.45).set_delay(0.35)
	_mark_tween.chain().tween_callback(_mark.hide)


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)
