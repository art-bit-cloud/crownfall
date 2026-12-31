class_name Expedition
extends Node3D
## One way out into the open world: two packs, a fire that keeps the hero, a chest in the ruin and the small map.
## Whoever is beaten stays down until the next way out. In the game a gate leads back to the square, and so does a fall. In the trial (-- --mundo)
## there is no gate: a fall only sends the hero back to the last fire, and the pack that was left standing is whole again.

signal pack_fell
## He fell, and there is a square to go back to.
signal fell
## He stood up again without leaving the valley.
signal rose

const CAMP: Vector2 = Vector2(-22.0, 640.0)
const CHEST: Vector2 = Vector2(41.5, 868.5)
const FORD: Vector2 = Vector2(14.0, 714.0)
const RUIN: Vector2 = Vector2(40.0, 864.0)
## Where its middle is, how near the hero wakes it, and who is in it.
const PACKS: Array[Array] = [
	[Vector2(-20.0, 790.0), 25.0, [Arena.THIEF, Arena.THIEF, Arena.ZOMBIE, Arena.EMBER]],
	[Vector2(38.0, 862.0), 21.0, [Arena.MINOTAUR, Arena.THIEF, Arena.THIEF, Arena.ZOMBIE]],
]
const PACK_ROOM: float = 3.0
## Farther than this from its place, a pack gives up.
const PACK_LEAVES: float = 62.0
const CAMP_REACH: float = 6.0
const CHEST_REACH: float = 2.6
const CHEST_COINS: int = 10
const CHEST_GOLD: int = 6
const FALL_SECONDS: float = 2.6
## Behind the hero when he arrives.
const GATE: Vector2 = Vector2(4.0, 489.5)
const GATE_REACH: float = 4.2
const GATE_SIZE: float = 0.5
const GATE_LIGHT: Color = Color(0.50, 0.36, 1.0)
## A pack, a battle and the herds may stand at the same time.
const MOST_ACTIVE: int = 19
## No battle this near to the fort while it is taken.
const FORT_QUIET: float = 70.0

## Turned on by the owner of the game on 2026-12-30.
static var has_animals: bool = true

var world: OpenWorld
var map: MiniMap = MiniMap.new()
var list: MissionList = MissionList.new()
var is_at_gate: bool = false
var beaten: Array[bool] = [false, false]
var packs: Array[Array] = [[], []]
var herds: Herds = Herds.new()
var battles: Battles = Battles.new()
var errands: MageErrands = MageErrands.new()
var secrets: Secrets = Secrets.new()
var fort: Fort = Fort.new()
## The hero rested at the fort in this way out: there he rises again.
var has_shelter: bool = false
var has_opened: bool = false
var has_rested: bool = false

var _player: Player
var _arena: Arena
var _hud: Hud
var _chest: Node3D
var _fire: Node3D
var _safe: Vector2 = OpenWorld.START
var _before: Vector2 = OpenWorld.START
var _fall_left: float = 0.0
var _has_home: bool = false


func begin(p_world: OpenWorld, player: Player, arena: Arena, hud: Hud, has_home: bool = false) -> void:
	world = p_world
	_has_home = has_home
	_player = player
	_arena = arena
	_hud = hud
	arena.effects.surface_at = world.surface_at
	player.visual.stepped.connect(_on_stepped)
	_chest = (load("res://scenes/props/gothic_chest.tscn") as PackedScene).instantiate()
	add_child(_chest)
	_chest.global_position = world.ground_point(CHEST.x, CHEST.y) + Vector3.DOWN * 0.04
	_chest.rotation.y = PI + 0.2
	(_chest.get_node(^"Mesh") as MeshInstance3D).set_surface_override_material(0, load("res://assets/map/field/day_prop_chest.tres"))
	_fire = (load("res://scenes/props/brazier.tscn") as PackedScene).instantiate()
	add_child(_fire)
	_fire.global_position = world.ground_point(CAMP.x, CAMP.y)
	(_fire.get_node(^"Fire") as OmniLight3D).distance_fade_begin = 80.0
	add_child(herds)
	if has_animals:
		herds.begin(world, player, arena)
	hud.add_child(map)
	map.follow(player, world)
	map.add_mark(CAMP, &"MAP_FIRE", MiniMap.Kind.FIRE)
	map.add_mark(RUIN, &"MAP_RUIN", MiniMap.Kind.PLACE)
	map.add_mark(CHEST, &"", MiniMap.Kind.CHEST)
	hud.add_child(list)
	list.follow(player, world)
	if has_home:
		_make_gate()
		map.add_mark(GATE, &"MAP_GATE", MiniMap.Kind.PLACE)
	arena.most = MOST_ACTIVE
	add_child(battles)
	battles.begin(world, player, arena, map)
	herds.battles = battles
	add_child(errands)
	errands.changed.connect(_tell_missions)
	errands.begin(world, player, arena, hud, battles)
	add_child(secrets)
	secrets.begin(world, player, arena, hud, battles)
	fort.settle(world, player, arena, hud, FortPlan.AT)
	fort.freed.connect(_on_fort_freed)
	add_child(fort)
	if fort.state == Fort.State.FREE:
		map.add_mark(FortPlan.AT, &"MAP_FORT", MiniMap.Kind.FIRE)
	else:
		battles.quiet = Vector3(FortPlan.AT.x, FortPlan.AT.y, FORT_QUIET)
	_tell_missions()


func _exit_tree() -> void:
	map.queue_free()
	list.queue_free()
	if is_at_gate or fort.near != &"":
		_hud.show_near(&"", false)
	if _player != null and _player.visual.stepped.is_connected(_on_stepped):
		_player.visual.stepped.disconnect(_on_stepped)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0 and _has_home and not has_shelter:
			set_physics_process(false)
			fell.emit()
		elif _fall_left <= 0.0:
			_stand_up()
		return
	var here: Vector3 = world.to_local(_player.global_position)
	var at: Vector2 = Vector2(here.x, here.z)
	var kept: Vector2 = OpenWorld.keep_in(at, _before)
	if kept != at:
		_player.global_position = world.to_global(Vector3(kept.x, here.y, kept.y))
		at = kept
	# whoever ends below the ground comes back to it
	var ground: float = world.height(at.x, at.y)
	if here.y < ground - 3.0:
		_player.global_position = world.ground_point(at.x, at.y) + Vector3.UP * 0.3
	_before = at
	if not has_rested and at.distance_to(CAMP) < CAMP_REACH:
		has_rested = true
		_safe = CAMP + Vector2(2.6, 1.6)
		_arena.effects.play(&"ui_confirm")
		_hud.say_place(&"MAP_FIRE")
	if not has_opened and beaten[1] and at.distance_to(CHEST) < CHEST_REACH:
		_open_chest()
	if _has_home and is_at_gate != (at.distance_to(GATE) < GATE_REACH):
		is_at_gate = not is_at_gate
		_hud.show_near(&"WORLD_GATE" if is_at_gate else &"", true)
	_watch_packs(at)
	_watch_fort(at)


func _watch_fort(at: Vector2) -> void:
	var before: StringName = fort.near
	fort.watch(at.distance_to(FortPlan.AT))
	if fort.near != before:
		_hud.show_near(fort.near, true)
	if fort.is_resting:
		has_shelter = true
		_safe = FortPlan.spot(Fort.RISE_AT)


## The hero came here behind the curtain.
func arrive(at: Vector2) -> void:
	_before = at


func _on_fort_freed() -> void:
	battles.quiet = Vector3.ZERO
	map.add_mark(FortPlan.AT, &"MAP_FORT", MiniMap.Kind.FIRE)
	_tell_missions()


## The places of the valley where he may go from the fire of the fort: [name, place].
func ways() -> Array[Array]:
	var all: Array[Array] = [[&"TRAVEL_GATE", OpenWorld.START]]
	if has_rested:
		all.append([&"TRAVEL_CAMP", CAMP + Vector2(2.6, 1.6)])
	return all


## What there is to do in this way out. For now only what the stretch already has: the owner has not decided the missions yet.
## Each one: its text, where it is, and if it is done. The chest is only asked for when nobody guards it any more.
func missions() -> Array[Dictionary]:
	var all: Array[Dictionary] = [
		{"title": &"MISSION_ROAD", "at": PACKS[0][0], "is_done": beaten[0]},
		{"title": &"MISSION_RUIN", "at": PACKS[1][0], "is_done": beaten[1]},
	]
	if beaten[1]:
		all.append({"title": &"MISSION_CHEST", "at": CHEST, "is_done": has_opened})
	if _has_home and all.all(func(mission: Dictionary) -> bool: return mission["is_done"]):
		all.append({"title": &"MISSION_HOME", "at": GATE, "is_done": false})
	# this one can wait for another day
	if fort.state != Fort.State.FREE:
		all.append({"title": &"MISSION_FORT", "at": FortPlan.AT, "is_done": false})
	all.append_array(errands.missions())
	return all


func _tell_missions() -> void:
	var all: Array[Dictionary] = missions()
	list.show_all(all)
	map.goals.assign(all.filter(func(mission: Dictionary) -> bool: return not mission["is_done"]).map(func(mission: Dictionary) -> Vector2: return mission["at"]))


## The gate of the square, seen from this side.
func _make_gate() -> void:
	var gate: MeshInstance3D = MeshInstance3D.new()
	gate.mesh = load("res://assets/map/lobby/portal.res")
	add_child(gate)
	gate.global_position = world.ground_point(GATE.x, GATE.y) + Vector3.DOWN * 0.15
	gate.scale = Vector3.ONE * GATE_SIZE
	var veil: MeshInstance3D = MeshInstance3D.new()
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(6.6, 6.6)
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = load("res://scenes/areas/shaders/portal.gdshader")
	sheet.material = glow
	veil.mesh = sheet
	veil.position.y = 4.75
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate.add_child(veil)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = GATE_LIGHT
	light.light_energy = 3.0
	light.omni_range = 8.0
	add_child(light)
	light.global_position = gate.global_position + Vector3(0.0, 2.4, 1.6)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	body.global_position = gate.global_position
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(9.2, 8.0, 3.6) * GATE_SIZE
	shape.shape = box
	shape.position.y = 4.0 * GATE_SIZE
	body.add_child(shape)


func _watch_packs(at: Vector2) -> void:
	for i: int in PACKS.size():
		if beaten[i]:
			continue
		var home: Vector2 = PACKS[i][0]
		if packs[i].is_empty():
			if at.distance_to(home) < float(PACKS[i][1]):
				_raise(i)
		elif not _arena.is_rising(packs[i]) and packs[i].all(func(enemy: Variant) -> bool: return not is_instance_valid(enemy) or not (enemy as Enemy).is_alive()):
			beaten[i] = true
			_arena.effects.play(&"wave_clear")
			pack_fell.emit()
			secrets.smell(world.ground_point(home.x, home.y))
			_tell_missions()
		elif at.distance_to(home) > PACK_LEAVES:
			_send_away(i)


func _raise(index: int) -> void:
	var scenes: Array = PACKS[index][2]
	var places: PackedVector3Array = []
	for i: int in scenes.size():
		var place: Vector2 = PACKS[index][0] + Vector2(PACK_ROOM, 0.0).rotated(TAU * i / scenes.size() + 0.4)
		places.append(_arena.to_local(world.ground_point(place.x, place.y)) + Vector3.UP * 0.05)
	_arena.raise_pack(packs[index], scenes, places)


## The same as after a fall: who was left standing comes back whole when the hero does.
func _send_away(index: int) -> void:
	_arena.forget_pack(packs[index])
	for enemy: Variant in packs[index]:
		if is_instance_valid(enemy):
			(enemy as Enemy).queue_free()
	packs[index] = []


func _stand_up() -> void:
	herds.gather()
	errands.gather()
	secrets.gather()
	fort.gather()
	battles.gather()
	_arena.clear_enemies()
	for i: int in packs.size():
		if not beaten[i]:
			packs[i] = []
	world.prepare(_safe)
	_player.respawn(world.ground_point(_safe.x, _safe.y) + Vector3.UP * 0.05)
	_before = _safe
	rose.emit()


func _open_chest() -> void:
	has_opened = true
	map.drop_mark(CHEST)
	_tell_missions()
	var where: Vector3 = _chest.global_position + Vector3.UP * 0.1
	_arena.effects.play_at(&"inventory_open", where)
	for i: int in CHEST_COINS:
		_arena.drop(Pickup.Kind.GOLD, where, CHEST_GOLD)
	_arena.drop(Pickup.Kind.ITEM, where, 0, Journey._find_of(ItemData.Slot.ARMOR, &"armor", Rarity.EPIC, 6))


func _on_stepped(is_running: bool) -> void:
	_arena.effects.play_at(StringName("footstep_%s" % world.surface_at(_player.global_position)), _player.global_position, 1.0 if is_running else 0.92)
