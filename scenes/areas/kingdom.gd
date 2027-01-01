class_name Kingdom
extends Arena
## The ring of the kingdom. Each pack waits in its own place and closes the ways out while it lives.
## Trail, camp, forest (twice), climb, cemetery, bridge, court, back to the camp and then the throne.

## Rects on X and Z. The first that holds the player is his place.
## "fire" is how much of the light of its flames each place keeps: where there are many, they no longer paint all the stone orange.
const PLACES: Array[Dictionary] = [
	{"name": &"PLACE_THRONE", "rect": Rect2(-62, -22, 41, 44), "mood": &"throne", "sound": &"amb_court", "step": &"footstep_stone", "fire": 0.85},
	{"name": &"PLACE_COURT", "rect": Rect2(-24, -62, 32, 32), "mood": &"court", "sound": &"amb_court", "step": &"footstep_stone", "fire": 0.45},
	{"name": &"PLACE_BRIDGE", "rect": Rect2(8, -52, 14, 16), "mood": &"bridge", "sound": &"amb_court", "step": &"footstep_stone", "fire": 0.55},
	{"name": &"PLACE_CEMETERY", "rect": Rect2(22, -62, 36, 31.5), "mood": &"cemetery", "sound": &"amb_cemetery", "step": &"footstep_dirt", "fire": 0.9},
	{"name": &"PLACE_CLIMB", "rect": Rect2(28, -30.5, 22, 17), "mood": &"forest", "sound": &"amb_forest", "step": &"footstep_dirt", "fire": 0.7},
	{"name": &"PLACE_FOREST", "rect": Rect2(24, -13.5, 40, 30), "mood": &"forest", "sound": &"amb_forest", "step": &"footstep_dirt", "fire": 0.8},
	{"name": &"PLACE_STAIRS", "rect": Rect2(-6, -30, 12, 16.5), "mood": &"court", "sound": &"amb_court", "step": &"footstep_stone", "fire": 0.5},
	{"name": &"PLACE_CAMP", "rect": Rect2(-21, -13.5, 45, 27), "mood": &"camp", "sound": &"amb_forest", "step": &"footstep_dirt", "fire": 0.7},
	{"name": &"PLACE_TRAIL", "rect": Rect2(-12, 13.5, 24, 40), "mood": &"trail", "sound": &"amb_forest", "step": &"footstep_dirt", "fire": 0.95},
]
## Each wave of a lap: its place, where it wakes up, where its enemies come from and where the player returns after a fall.
const STAGES: Array[Dictionary] = [
	{"place": &"PLACE_TRAIL", "wakes": Rect2(-9, 12, 18, 21), "spawn": Rect2(-4.5, 14, 9, 15), "back": Vector3(0.5, 0.1, 39)},
	{"place": &"PLACE_FOREST", "wakes": Rect2(27, -13, 26, 27), "spawn": Rect2(27, -11, 23, 21), "back": Vector3(19, 0.1, 0)},
	{"place": &"PLACE_FOREST", "wakes": Rect2(24, -13, 34, 29), "spawn": Rect2(27, -11, 23, 21), "back": Vector3(19, 0.1, 0)},
	{"place": &"PLACE_CLIMB", "wakes": Rect2(32, -29, 12, 13), "spawn": Rect2(34, -29.5, 8, 13), "back": Vector3(38, 0.1, -9)},
	{"place": &"PLACE_CEMETERY", "wakes": Rect2(24.5, -58, 29.5, 23.5), "spawn": Rect2(27, -53, 22, 18), "back": Vector3(38, 2.6, -28)},
	{"place": &"PLACE_BRIDGE", "wakes": Rect2(9, -48, 11.5, 8), "spawn": Rect2(9, -47, 12, 6), "back": Vector3(25.5, 3.1, -44)},
	{"place": &"PLACE_COURT", "wakes": Rect2(-20, -58, 25, 25.5), "spawn": Rect2(-16, -51, 20, 17), "back": Vector3(12, 3.1, -44)},
	{"place": &"PLACE_THRONE", "wakes": Rect2(-58, -18, 32, 36), "spawn": Rect2(-48, -3, 6, 6), "back": Vector3(-17.5, 0.1, 0)},
]
## Curtains of mist: position, turn, width, the wave that opens each one and the waves that close it.
const CURTAINS: Array[Dictionary] = [
	{"at": Vector3(0, 0, 13.4), "turn": 0.0, "width": 13.0, "after": 1, "locks": [1]},
	{"at": Vector3(15.5, 0, 0), "turn": 90.0, "width": 12.0, "after": 1, "locks": [2, 3]},
	{"at": Vector3(38, 0, -14.2), "turn": 0.0, "width": 13.0, "after": 3, "locks": [2, 3, 4]},
	{"at": Vector3(38, 3, -31.6), "turn": 0.0, "width": 12.0, "after": 4, "locks": [4, 5]},
	{"at": Vector3(22.6, 3, -44), "turn": 90.0, "width": 9.5, "after": 5, "locks": [5, 6]},
	{"at": Vector3(7.4, 3, -44), "turn": 90.0, "width": 9.5, "after": 6, "locks": [6, 7]},
	{"at": Vector3(0, 3, -30.4), "turn": 0.0, "width": 9.0, "after": 7, "locks": [7]},
	{"at": Vector3(-22.6, 0, 0), "turn": 90.0, "width": 9.5, "after": 0, "locks": [8]},
]
## The air of each kind of place. Atmosphere goes from one to the other.
## fog: the far away; ambient and power: what reaches the shadows; mist: in the whole air; beams: moonlight that is seen in the mist;
## rim: light on the outline of the characters; dust, ash and embers: what floats, from 0 to 1; damp: wet stains on stone and earth.
const MOODS: Dictionary[StringName, Dictionary] = {
	&"trail": {"fog": Color(0.072, 0.090, 0.122), "haze": Color(0.030, 0.047, 0.080), "ambient": Color(0.40, 0.46, 0.59), "power": 0.48, "mist": 0.020, "moon": 1.90, "moon_color": Color(0.72, 0.81, 0.96),
			"beams": 1.0, "rim": 2.6, "dust": 0.8, "ash": 0.0, "embers": 0.0, "damp": 0.85},
	&"camp": {"fog": Color(0.070, 0.074, 0.090), "haze": Color(0.028, 0.035, 0.052), "ambient": Color(0.45, 0.47, 0.55), "power": 0.42, "mist": 0.014, "moon": 1.60, "moon_color": Color(0.77, 0.84, 0.97),
			"beams": 0.8, "rim": 2.2, "dust": 0.4, "ash": 0.0, "embers": 0.3, "damp": 0.6},
	&"forest": {"fog": Color(0.066, 0.086, 0.094), "haze": Color(0.030, 0.046, 0.055), "ambient": Color(0.43, 0.49, 0.53), "power": 0.42, "mist": 0.016, "moon": 1.75, "moon_color": Color(0.77, 0.86, 0.95),
			"beams": 0.8, "rim": 2.6, "dust": 0.9, "ash": 0.0, "embers": 0.0, "damp": 0.95},
	&"cemetery": {"fog": Color(0.070, 0.080, 0.104), "haze": Color(0.035, 0.045, 0.066), "ambient": Color(0.43, 0.47, 0.56), "power": 0.42, "mist": 0.015, "moon": 1.90, "moon_color": Color(0.76, 0.83, 0.94),
			"beams": 0.8, "rim": 2.8, "dust": 0.2, "ash": 1.0, "embers": 0.0, "damp": 0.85},
	&"bridge": {"fog": Color(0.066, 0.082, 0.114), "haze": Color(0.030, 0.044, 0.075), "ambient": Color(0.41, 0.46, 0.60), "power": 0.42, "mist": 0.012, "moon": 2.30, "moon_color": Color(0.74, 0.82, 0.95),
			"beams": 0.8, "rim": 2.6, "dust": 0.4, "ash": 0.2, "embers": 0.0, "damp": 0.9},
	&"court": {"fog": Color(0.072, 0.083, 0.110), "haze": Color(0.030, 0.040, 0.063), "ambient": Color(0.417, 0.461, 0.58), "power": 0.42, "mist": 0.012, "moon": 2.30, "moon_color": Color(0.748, 0.818, 0.944),
			"beams": 0.9, "rim": 2.8, "dust": 0.4, "ash": 0.15, "embers": 0.4, "damp": 1.0},
	&"throne": {"fog": Color(0.078, 0.058, 0.068), "haze": Color(0.030, 0.024, 0.034), "ambient": Color(0.42, 0.41, 0.52), "power": 0.44, "mist": 0.012, "moon": 1.50, "moon_color": Color(0.74, 0.77, 0.93),
			"beams": 1.1, "rim": 2.8, "dust": 0.1, "ash": 0.5, "embers": 1.0, "damp": 1.0},
}
const MIST: Material = preload("res://assets/map/materials/mist.tres")
const DOOR_DEPTH: float = 6.4
const MIN_DISTANCE: float = 6.0
const MIN_GAP: float = 1.9
const PLACE_TICKS: int = 10
## Farther than this from any way, the hero is out of the map.
const LOST_DISTANCE: float = 1.7
## Hidden behind the rocks of the forest. It pays once in each lap.
const CHEST: Vector3 = Vector3(57.4, 0.4, 8.7)
const CHEST_REACH: float = 2.6
const CHEST_COINS: int = 6
const CHEST_GOLD: int = 5

var place: StringName = &""

var _curtains: Array[Dictionary] = []
var _doors: Array[Dictionary] = []
var _flames: Array[OmniLight3D] = []
var _flame_power: PackedFloat32Array = []
var _time: float = 0.0
var _chest_lap: int = -1

@onready var _air: Atmosphere = $Atmosphere
@onready var _world: Node3D = $World


func _prepare() -> void:
	Grade.mark(_air.environment, &"night", 1.25)
	for data: Dictionary in CURTAINS:
		_curtains.append(_make_curtain(data))
	for title: String in ["StairsDoor", "BossDoor"]:
		_doors.append(_make_door(_world.get_node(title) as Node3D))
	for light: Node in _in_world(&"flicker"):
		_flames.append(light as OmniLight3D)
		_flame_power.append((light as OmniLight3D).light_energy)
	for fire: Node in _in_world(&"fires"):
		Sounds.add_loop(fire as Node3D, &"fire_loop", 1.2, 11.0)
	var bonfire: MeshInstance3D = MeshInstance3D.new()
	bonfire.mesh = load("res://assets/map/meshes/bonfire1.res")
	bonfire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It comes out of the dark little by little, after its halo.
	bonfire.visibility_range_end = 50.0
	bonfire.visibility_range_end_margin = 26.0
	bonfire.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(bonfire)
	player.visual.stepped.connect(_on_player_stepped)
	effects.surface_at = _surface_at
	_refresh_ways(true)


func start_at(number: int) -> void:
	super(number)
	# The trail only has enemies in the first lap.
	if wave > 1:
		if stage() == 1:
			wave += 1
		_start = STAGES[stage() - 1]["back"]
		player.respawn(_start)
	_chest_lap = Session.chest_lap
	_refresh_ways(true)


## The way from where the player comes back to where the pack waits.
func first_view() -> Vector3:
	var goal: Vector2 = (STAGES[stage() - 1]["spawn"] as Rect2).get_center()
	return Vector3(goal.x - player.global_position.x, 0.0, goal.y - player.global_position.z).normalized()


func _in_world(group: StringName) -> Array[Node]:
	return get_tree().get_nodes_in_group(group).filter(func(node: Node) -> bool: return _world.is_ancestor_of(node))


func _process(delta: float) -> void:
	_time += delta
	for i: int in _flames.size():
		var beat: float = sin(_time * 7.0 + i * 1.7) * 0.06 + sin(_time * 13.0 + i * 3.1) * 0.05 + sin(_time * 23.0 + i) * 0.03
		_flames[i].light_energy = _flame_power[i] * (1.0 + beat)


## The air of the square takes the place of this one: there is only one in the world.
func set_away(away: bool) -> void:
	super(away)
	if away:
		_air.rest()
	else:
		($WorldEnvironment as WorldEnvironment).environment = Grade.mark(_air.environment, &"night", 1.25)
		effects.surface_at = _surface_at
	# The next place is announced and brings its own air and sound.
	place = &""


func _physics_process(delta: float) -> void:
	super(delta)
	if _is_away:
		return
	# The trail only has enemies in the first lap.
	if spawns_waves and wave > 1 and stage() == 1:
		wave += 1
	if Engine.get_physics_frames() % PLACE_TICKS == 0:
		_find_place()
		_refresh_ways()
		_bring_back_lost()
		_open_chest()
		_keep_player_inside()


## Number of the wave inside the lap, from 1 to 8.
func stage() -> int:
	return (wave - 1) % WAVES_PER_DANGER + 1


func objective() -> String:
	var data: Dictionary = STAGES[stage() - 1]
	if alive_enemies() > 0:
		return super()
	return tr(&"OBJECTIVE_GO") % tr(data["place"])


func _can_start() -> bool:
	return (STAGES[stage() - 1]["wakes"] as Rect2).has_point(_flat(player.global_position))


func _start_wave() -> void:
	_start = STAGES[stage() - 1]["back"]
	super()
	_refresh_ways()


## Spread over the place, away from the player and from each other, always on ground that has a way to him.
func _places(count: int) -> PackedVector3Array:
	var area: Rect2 = STAGES[stage() - 1]["spawn"]
	var map: RID = get_world_3d().navigation_map
	var places: PackedVector3Array = []
	var gap: float = MIN_GAP
	var far: float = MIN_DISTANCE
	for attempt: int in 600:
		if places.size() == count:
			break
		if attempt % 100 == 99:
			gap *= 0.7
			far *= 0.85
		var wanted: Vector3 = Vector3(randf_range(area.position.x, area.end.x), player.global_position.y, randf_range(area.position.y, area.end.y))
		var spot: Vector3 = NavigationServer3D.map_get_closest_point(map, wanted)
		if _flat(spot).distance_to(_flat(wanted)) > 0.3 or spot.distance_to(player.global_position) < far or _is_cut_off(spot):
			continue
		var is_free: bool = true
		for other: Vector3 in places:
			is_free = is_free and other.distance_to(spot) >= gap
		if is_free:
			places.append(_ground_below(spot) + Vector3.UP * 0.05)
	while places.size() < count:
		places.append(_free_place(Vector3(area.get_center().x, player.global_position.y, area.get_center().y)))
	return places


## The king calls his guards around the hall.
func _spot(angle: float) -> Vector3:
	return Vector3(-40.0, 0.05, 0.0) + Vector3(10.0, 0.0, 0.0).rotated(Vector3.UP, angle)


func _free_place(wanted: Vector3) -> Vector3:
	return _ground_below(NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, wanted)) + Vector3.UP * 0.05


func _find_place() -> void:
	var here: Vector2 = _flat(player.global_position)
	for data: Dictionary in PLACES:
		if (data["rect"] as Rect2).has_point(here):
			if place != data["name"]:
				var is_first: bool = place == &""
				place = data["name"]
				_air.turn_to(MOODS[data["mood"]], 0.0 if is_first else 2.5)
				place_changed.emit(place, data["sound"])
			return


func _surface_at(where: Vector3) -> StringName:
	for data: Dictionary in PLACES:
		if (data["rect"] as Rect2).has_point(_flat(where)):
			return StringName(String(data["step"]).trim_prefix("footstep_"))
	return &"dirt"


func _on_player_stepped(is_running: bool) -> void:
	for data: Dictionary in PLACES:
		if data["name"] == place:
			effects.play_at(data["step"], player.global_position, 1.0 if is_running else 0.92)


func _make_curtain(data: Dictionary) -> Dictionary:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_mask = 0
	body.position = data["at"]
	body.rotation_degrees.y = data["turn"]
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(data["width"], 8.0, 0.5)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(data["width"], 4.2)
	quad.orientation = PlaneMesh.FACE_Z
	var sheets: Array[ShaderMaterial] = []
	for i: int in 2:
		var sheet: MeshInstance3D = MeshInstance3D.new()
		sheet.mesh = quad
		sheet.position = Vector3(0.0, 1.9, 0.35 - 0.7 * i)
		sheet.material_override = MIST.duplicate()
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(sheet)
		(sheet.material_override as ShaderMaterial).set_shader_parameter(&"strength", 1.0)
		sheets.append(sheet.material_override)
	add_child(body)
	return {"body": body, "shape": shape, "sheets": sheets, "after": data["after"], "locks": data["locks"], "closed": true}


func _make_door(door: Node3D) -> Dictionary:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1 | CameraRig.CAMERA_LAYER
	body.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.6, 8.0, 0.7)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_transform = Transform3D(door.global_basis.orthonormalized(), door.global_position + door.global_basis.orthonormalized() * Vector3(0.0, 4.0, 1.35))
	return {"door": door, "shape": shape, "height": door.position.y, "closed": true}


## Opens and closes the ways according to the wave.
func _refresh_ways(at_once: bool = false) -> void:
	var now: int = stage()
	for curtain: Dictionary in _curtains:
		var is_closed: bool = spawns_waves and (now <= int(curtain["after"]) or (_is_fighting and (curtain["locks"] as Array).has(now)))
		if at_once or is_closed != curtain["closed"]:
			_set_curtain(curtain, is_closed, 0.0 if at_once else 0.7)
	var here: StringName = place
	var is_open: bool = now == WAVES_PER_DANGER or not spawns_waves
	for door: Dictionary in _doors:
		# It never closes with the player on the other side.
		if door["closed"] == is_open and (is_open or at_once or (here == &"PLACE_CAMP" and _flat(player.global_position).length() < 9.0) or here == &"PLACE_FOREST"):
			_move_door(door, is_open, at_once)


func _set_curtain(curtain: Dictionary, is_closed: bool, seconds: float) -> void:
	curtain["closed"] = is_closed
	(curtain["shape"] as CollisionShape3D).set_deferred(&"disabled", not is_closed)
	var body: Node3D = curtain["body"]
	body.show()
	if seconds == 0.0:
		body.visible = is_closed
	var tween: Tween = body.create_tween()
	for sheet: ShaderMaterial in curtain["sheets"]:
		tween.parallel().tween_property(sheet, ^"shader_parameter/strength", 1.0 if is_closed else 0.0, maxf(seconds, 0.01))
	if not is_closed:
		tween.tween_callback(body.hide)


func _move_door(door: Dictionary, is_open: bool, at_once: bool) -> void:
	door["closed"] = not is_open
	(door["shape"] as CollisionShape3D).set_deferred(&"disabled", is_open)
	var leaf: Node3D = door["door"]
	var height: float = float(door["height"]) - (DOOR_DEPTH if is_open else 0.0)
	if at_once:
		leaf.position.y = height
		return
	if is_open:
		effects.play_at(&"gate_open", leaf.global_position)
	leaf.create_tween().tween_property(leaf, ^"position:y", height, 2.4 if is_open else 1.2).set_trans(Tween.TRANS_SINE)


func _keep_player_inside() -> void:
	var here: Vector3 = player.global_position
	# In the first moments the map of ways is still empty and answers the origin to everything.
	if not NavigationServer3D.map_get_closest_point_owner(get_world_3d().navigation_map, here).is_valid():
		return
	var way: Vector3 = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, here)
	if player.is_dead() or (_flat(way).distance_to(_flat(here)) < LOST_DISTANCE and here.y > way.y - 3.0):
		return
	player.velocity = Vector3.ZERO
	player.global_position = _free_place(here)
	player.reset_physics_interpolation()


func _open_chest() -> void:
	var lap: int = wave_danger(wave)
	if _chest_lap == lap or _flat(player.global_position).distance_to(_flat(CHEST)) > CHEST_REACH:
		return
	_chest_lap = lap
	Session.chest_lap = lap
	effects.play_at(&"inventory_open", CHEST)
	for i: int in CHEST_COINS:
		drop(Pickup.Kind.GOLD, CHEST, CHEST_GOLD * lap)


## True when a curtain of this fight stands between the place and the player.
func _is_cut_off(where: Vector3) -> bool:
	for i: int in CURTAINS.size():
		if not (CURTAINS[i]["locks"] as Array).has(stage()):
			continue
		var body: Node3D = _curtains[i]["body"]
		var a: Vector3 = body.to_local(where)
		var b: Vector3 = body.to_local(player.global_position)
		if a.z * b.z < 0.0 and absf(lerpf(a.x, b.x, a.z / (a.z - b.z))) < float(CURTAINS[i]["width"]) * 0.5 + 1.0:
			return true
	return false


## Nobody stays out of reach: who falls or leaves the place comes back to it.
func _bring_back_lost() -> void:
	if not _is_fighting:
		return
	var area: Rect2 = (STAGES[stage() - 1]["wakes"] as Rect2).grow(12.0)
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy.is_alive() and (enemy.global_position.y < player.global_position.y - 6.0 or not area.has_point(_flat(enemy.global_position)) or _is_cut_off(enemy.global_position)):
			enemy.global_position = _places(1)[0]
			enemy.velocity = Vector3.ZERO
			enemy.reset_physics_interpolation()


static func _flat(where: Vector3) -> Vector2:
	return Vector2(where.x, where.z)
