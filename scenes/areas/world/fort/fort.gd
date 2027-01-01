class_name Fort
extends SecretSite
## The fort of the road, taken by the dead. Whoever beats its three watches and its captain frees it for good: the cloth on the keep changes,
## the fire of the yard is lit, and from then on it is a place to rest, to rise again after a fall and to travel from.

signal freed
## The key was pressed by the fire.
signal travel_wanted

enum State { HELD, FIGHT, FREE }

const ID: StringName = &"watch"
## Seen from here, its name is told. From here the first watch rises.
const TOLD: float = 62.0
const WAKES: float = 27.0
const FIRE: Vector2 = FortPlan.FIRE
const FIRE_REACH: float = 3.6
const RISE_AT: Vector2 = Vector2(0.5, 4.2)
const CHEST_AT: Vector2 = FortPlan.CHEST
const FAR: float = 105.0
## Where the trial begins ("-- --mundo --fortaleza"): the fort is taken, whatever the match says.
const TRIAL: Vector2 = Vector2(-44.0, 524.0)
const BUSY: float = 26.0
const KEEP_TOP: Vector3 = Vector3(-9.8, 12.0, -8.6)
const GOLD: int = 160
const FIRE_COLOR: Color = Color(1.0, 0.62, 0.25)
## Each watch: who comes and where, in the plan of the fort.
const WATCHES: Array[Array] = [
	[[Arena.THIEF, Vector2(-3.0, 14.8)], [Arena.THIEF, Vector2(3.0, 14.8)], [Arena.ZOMBIE, Vector2(0.0, 17.5)], [Arena.EMBER, Vector2(0.0, 4.6)]],
	[[Arena.THIEF, Vector2(-5.0, 4.0)], [Arena.THIEF, Vector2(7.0, 1.4)], [Arena.ZOMBIE, Vector2(6.6, -2.0)], [Arena.ZOMBIE, Vector2(-7.0, 0.5)], [Arena.EMBER, Vector2(4.5, -7.0)], [Arena.EMBER, Vector2(-3.0, -5.0)]],
	[[Arena.OVERSEER, Vector2(-1.5, -5.6)], [Arena.THIEF, Vector2(4.6, -5.0)], [Arena.THIEF, Vector2(-6.4, 3.4)]],
]
## The captain is stronger than the others of his kind.
const CAPTAIN_HEALTH: float = 1.35
const CAPTAIN_HARM: float = 1.1
## The next watch comes when so many of the last one still stand.
const LEFT: int = 1

static var _day: Dictionary[Material, ShaderMaterial] = {}

var state: State = State.HELD
var watch_index: int = -1
var captain: Enemy
var is_resting: bool = false

var _is_told: bool = false
var _cloths: Array[ShaderMaterial] = []
var _bonfire: Bonfire
var _chest: Node3D
var _solid: StaticBody3D = StaticBody3D.new()


func _init() -> void:
	at = FortPlan.AT


func _build() -> void:
	rotation.y = FortPlan.YAW
	state = State.FREE if Session.forts.has(ID) and not OS.get_cmdline_user_args().has("--fortaleza") else State.HELD
	var stone: ShaderMaterial = (load("res://assets/map/field/field_castle.tres") as ShaderMaterial).duplicate()
	stone.set_shader_parameter(&"field_at", Field.AWAY)
	for near_one: bool in [true, false]:
		var walls: MeshInstance3D = MeshInstance3D.new()
		walls.mesh = load(FortPlan.FILES + ("walls.res" if near_one else "walls_far.res"))
		walls.set_surface_override_material(0, stone)
		walls.set_surface_override_material(1, stone)
		if near_one:
			walls.visibility_range_end = FAR
		else:
			walls.visibility_range_begin = FAR
		add_child(walls)
	_solid.collision_layer = 1 | 64
	_solid.collision_mask = 0
	add_child(_solid)
	for wall: Array in FortPlan.SOLID:
		_wall(Vector3(wall[0].x, (float(wall[2]) + FortPlan.FOOT) * 0.5, wall[0].y), Vector3(wall[1].x, float(wall[2]) - FortPlan.FOOT, wall[1].y))
	for thing: Array in FortPlan.THINGS:
		_wall(Vector3(thing[0].x, _ground(thing[0]) + float(thing[3]) * 0.5 - 0.1, thing[0].y), Vector3(thing[1].x, thing[3], thing[1].y), thing[2])
	# over the gate
	_wall(Vector3(0.0, 6.2, 9.3), Vector3(4.4, 2.8, 3.8))
	_dress()
	_bonfire = Bonfire.new()
	add_child(_bonfire)
	var fire: Vector2 = FortPlan.spot(FIRE)
	_bonfire.lay(world, fire)
	_bonfire.global_rotation = Vector3.ZERO
	# the logs to sit on are too low to be seen by who chases him, and would hold a foe behind them
	for part: Node in _bonfire.get_children():
		if part is CollisionShape3D and (part as CollisionShape3D).shape is BoxShape3D:
			(part as CollisionShape3D).disabled = true
	_light_fire(state == State.FREE)
	_show_cloths(1.0 if state != State.FREE else 0.0)
	world.tread([FortPlan.AT], 6.8, 9.8)
	world.tread([FortPlan.spot(Vector2(0.0, 11.0)), FortPlan.spot(Vector2(0.0, 14.5))], 0.6, 3.6)
	world.tread([FortPlan.spot(Vector2(12.0, 0.2))], 0.4, 3.4)


func _wall(middle: Vector3, size: Vector3, turn: float = 0.0) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = middle
	shape.rotation.y = turn
	_solid.add_child(shape)


#region What is in it

func _dress() -> void:
	var bars: MeshInstance3D = _thing("res://assets/map/field/castle_bars.res", Vector3(0.0, 3.6, 10.2))
	bars.scale = Vector3(0.86, 0.62, 1.0)
	# one leaf of the gate still hangs, the other one lies in the yard
	var hung: MeshInstance3D = _thing("res://assets/map/field/castle_door_left.res", Vector3(-1.72, _ground(Vector2(-1.7, 6.4)) + 1.95, 7.3))
	hung.scale = Vector3(1.7, 1.62, 1.8)
	hung.rotation.y = 1.45
	var fallen: MeshInstance3D = _thing("res://assets/map/field/castle_door_right.res", Vector3(3.4, _ground(Vector2(3.4, 4.6)) + 0.16, 5.6))
	fallen.scale = Vector3(1.7, 1.62, 1.8)
	fallen.rotation = Vector3(-PI * 0.5 + 0.03, 0.5, 0.0)
	# it lost a wheel and lies on that side, as the one of the field
	var cart: Vector2 = FortPlan.THINGS[0][0]
	_thing("res://assets/map/field/cart.res", Vector3(cart.x, _ground(cart) - 0.13, cart.y)).basis = Basis(Vector3.UP, 2.2) * Basis(Vector3.BACK, -0.27) * Basis(Vector3.RIGHT, 0.05)
	var wheel: Vector2 = Vector2(5.0, 7.0)
	_thing("res://assets/map/field/cart_wheel.res", Vector3(wheel.x, _ground(wheel) + 0.08, wheel.y)).basis = Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, 1.45)
	for data: Array in [["old_crates", Vector2(-4.6, 6.6), 0.4], ["old_crates", Vector2(8.6, -7.6), 2.0], ["old_barrel", Vector2(-3.5, 7.0), 0.0], ["old_barrel", Vector2(-9.4, 6.6), 1.2], ["old_barrel", Vector2(-9.2, 5.6), 2.2], ["broken_crate", Vector2(7.4, -7.0), 0.8]]:
		var place: Vector2 = data[1]
		var thing: MeshInstance3D = _thing("res://assets/map/meshes/%s.res" % data[0], Vector3(place.x, _ground(place) - 0.03, place.y))
		thing.rotation.y = data[2]
		thing.material_override = _by_day(thing.mesh.surface_get_material(0))
	_chest = (load(BellSite.CHEST) as PackedScene).instantiate()
	(_chest.get_node(^"Mesh") as MeshInstance3D).set_surface_override_material(0, load(BellSite.CHEST_PAINT))
	add_child(_chest)
	_chest.position = Vector3(CHEST_AT.x, _ground(CHEST_AT) - 0.04, CHEST_AT.y)
	# the pole of the keep, and two cloths beside the gate
	var pole: MeshInstance3D = MeshInstance3D.new()
	var rod: CylinderMesh = CylinderMesh.new()
	rod.height = 10.4
	rod.top_radius = 0.045
	rod.bottom_radius = 0.09
	var iron: StandardMaterial3D = StandardMaterial3D.new()
	iron.albedo_color = Color(0.07, 0.06, 0.055)
	iron.roughness = 0.7
	rod.material = iron
	pole.mesh = rod
	pole.position = KEEP_TOP + Vector3.UP * 5.2
	add_child(pole)
	var flag: MeshInstance3D = make_cloth(Vector2(5.2, 3.0), false)
	add_child(flag)
	# the same wind for everybody, whatever way the fort looks
	flag.position = KEEP_TOP + Vector3.UP * 8.8
	flag.rotation.y = -FortPlan.YAW + 0.5
	_cloths.append(flag.material_override)
	for side: float in [-1.0, 1.0]:
		var cloth: MeshInstance3D = make_cloth(Vector2(3.4, 1.35), true)
		add_child(cloth)
		cloth.position = Vector3(side * 4.1, 6.6, 12.24)
		_cloths.append(cloth.material_override)


## size.x: how far it goes from what holds it.
static func make_cloth(size: Vector2, hangs: bool) -> MeshInstance3D:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const LONG: int = 18
	const WIDE: int = 5
	for j: int in WIDE + 1:
		for i: int in LONG + 1:
			var uv: Vector2 = Vector2(float(i) / LONG, float(j) / WIDE)
			tool.set_uv(uv)
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3((uv.y - 0.5) * size.y, -uv.x * size.x, 0.0) if hangs else Vector3(uv.x * size.x, (0.5 - uv.y) * size.y, 0.0))
	for j: int in WIDE:
		for i: int in LONG:
			var a: int = j * (LONG + 1) + i
			for corner: int in [a, a + 1, a + LONG + 2, a, a + LONG + 2, a + LONG + 1]:
				tool.add_index(corner)
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = preload("res://scenes/areas/world/fort/flag.gdshader")
	paint.set_shader_parameter(&"noise", Vfx.NOISE)
	paint.set_shader_parameter(&"hangs", hangs)
	paint.set_shader_parameter(&"seed", randf() * 9.0)
	var cloth: MeshInstance3D = MeshInstance3D.new()
	cloth.mesh = tool.commit()
	cloth.material_override = paint
	cloth.extra_cull_margin = 0.6
	return cloth


## Height of the ground over the middle of the fort, by a place of the plan.
func _ground(place: Vector2) -> float:
	var where: Vector2 = FortPlan.spot(place)
	return world.height(where.x, where.y) - world.height(FortPlan.AT.x, FortPlan.AT.y)


func _thing(file: String, where: Vector3) -> MeshInstance3D:
	var thing: MeshInstance3D = MeshInstance3D.new()
	thing.mesh = load(file)
	thing.position = where
	thing.visibility_range_end = 90.0
	add_child(thing)
	return thing


## The things of the hunt were painted for the night.
static func _by_day(night: Material) -> ShaderMaterial:
	if not _day.has(night):
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = load("res://scenes/areas/shaders/field_thing.gdshader")
		for image: StringName in [&"color_map", &"normal_map", &"orm_map"]:
			paint.set_shader_parameter(image, (night as ShaderMaterial).get_shader_parameter(image))
		paint.set_shader_parameter(&"tint", Vector3(1.9, 1.75, 1.5))
		paint.set_shader_parameter(&"field_at", Field.AWAY)
		_day[night] = paint
	return _day[night]


func _show_cloths(taken: float) -> void:
	for cloth: ShaderMaterial in _cloths:
		cloth.set_shader_parameter(&"taken", taken)


func _light_fire(is_lit: bool) -> void:
	for part: Node in _bonfire.get_children():
		if part is OmniLight3D or (part is MeshInstance3D and (part as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):
			(part as Node3D).visible = is_lit
		elif part is AudioStreamPlayer3D:
			(part as AudioStreamPlayer3D).volume_linear = 1.0 if is_lit else 0.0

#endregion


func _tick(distance: float) -> void:
	near = &""
	match state:
		State.HELD:
			if distance > TOLD * 1.6:
				_is_told = false
			elif distance < TOLD and not _is_told:
				_is_told = true
				hud.say_place(&"FORT_HELD")
			if distance < WAKES:
				state = State.FIGHT
				_next_watch()
		State.FIGHT:
			if distance > LEAVES:
				gather()
			elif _to_come.is_empty():
				_watch_captain()
				var standing: int = foes.filter(lives).size()
				if watch_index < WATCHES.size() - 1:
					if standing <= LEFT:
						_next_watch()
				elif standing == 0:
					_free()
		State.FREE:
			var here: Vector3 = world.to_local(player.global_position)
			var is_near: bool = Vector2(here.x, here.z).distance_to(FortPlan.spot(FIRE)) < FIRE_REACH
			near = &"FORT_TRAVEL" if is_near else &""
			if is_near and not is_resting:
				rest()
			is_resting = is_near


func _next_watch() -> void:
	watch_index += 1
	if watch_index > 0:
		hud.say_text(tr(&"FORT_WATCH") if watch_index < WATCHES.size() - 1 else tr(&"FORT_CAPTAIN_COMES"))
	arena.effects.play(&"wave")
	for one: Array in WATCHES[watch_index]:
		var is_captain: bool = one[0] == Arena.OVERSEER
		_to_come.append([one[0], FortPlan.spot(one[1]), CAPTAIN_HEALTH if is_captain else 1.0, CAPTAIN_HARM if is_captain else 1.0])


func _watch_captain() -> void:
	if captain != null or watch_index < WATCHES.size() - 1:
		return
	for foe: Enemy in foes.filter(lives):
		if foe.data.is_elite:
			captain = foe
			hud.show_boss(foe, &"FORT_CAPTAIN")
			# his life is on top of the screen
			for bar: Node in foe.get_children():
				if bar is EnemyBar:
					bar.queue_free()


func _free() -> void:
	state = State.FREE
	captain = null
	foes.clear()
	if not Session.forts.has(ID):
		Session.forts.append(ID)
	arena.effects.play(&"wave_clear")
	hud.say_place(&"FORT_FREE")
	_show_cloths(0.0)
	_light_fire(true)
	arena.effects.lamp(_bonfire.global_position + Vector3.UP * 1.2, FIRE_COLOR, 5.0, 12.0, 1.2)
	arena.effects.coin_burst(_bonfire.global_position + Vector3.UP * 0.6, FIRE_COLOR, 26)
	arena.effects.play_at(&"inventory_open", _chest.global_position)
	_pay(_chest.global_position + Vector3.UP * 0.1, GOLD, prize(Rarity.RARE))
	Session.save_now()
	freed.emit()


## Beside the fire: whole again, and the match is kept.
func rest() -> void:
	player.health.heal(player.health.max_health)
	player.flask_ticks.fill(0)
	arena.effects.play(&"ui_confirm")
	hud.say_text(tr(&"FORT_REST"))
	Session.save_now()


## Nobody travels with an enemy at his back.
func use() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var foe: Enemy = node as Enemy
		if foe != null and foe.is_alive() and not (foe is Animal and not (foe as Animal).is_hunting()) and foe.global_position.distance_to(player.global_position) < BUSY:
			hud.say_text(tr(&"TRAVEL_BUSY"))
			return
	arena.effects.play(&"ui_confirm")
	travel_wanted.emit()


func gather() -> void:
	super()
	captain = null
	if state == State.FIGHT:
		state = State.HELD
	watch_index = -1
