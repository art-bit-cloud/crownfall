class_name Expedition
extends Node3D
## One way out into the open world: two packs that rise again some time after they fall, fires that keep the hero and where he spends the points of his levels, a chest in the ruin and the small map.
## In the game a gate leads back to the square, and so does a fall. In the trial (-- --mundo)
## there is no gate: a fall only sends the hero back to the last fire, and the pack that was left standing is whole again.

signal pack_fell
## He fell, and there is a square to go back to.
signal fell

const CAMP: Vector2 = WorldFires.FIRES[0]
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
## Seconds until a beaten pack may rise again. The mission counts only the first time.
const PACK_RESTS: float = 40.0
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

var world: OpenWorld
var map: MiniMap = MiniMap.new()
var list: MissionList = MissionList.new()
var is_at_gate: bool = false
## The fire within reach, or -1.
var fire: int = -1
var beaten: Array[bool] = [false, false]
var packs: Array[Array] = [[], []]
## Seconds that each beaten pack still stays down.
var rests: Array[float] = [0.0, 0.0]
var has_opened: bool = false
var has_rested: bool = false

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _player: Player
var _arena: Arena
var _hud: Hud
var _chest: Node3D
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
	for place: Vector2 in WorldFires.FIRES:
		var brazier: Node3D = (load("res://scenes/props/brazier.tscn") as PackedScene).instantiate()
		add_child(brazier)
		brazier.global_position = world.ground_point(place.x, place.y)
		(brazier.get_node(^"Fire") as OmniLight3D).distance_fade_begin = 80.0
	hud.add_child(map)
	map.follow(player, world)
	for place: Vector2 in WorldFires.FIRES:
		map.add_mark(place, &"MAP_FIRE", MiniMap.Kind.FIRE)
	map.add_mark(RUIN, &"MAP_RUIN", MiniMap.Kind.PLACE)
	map.add_mark(CHEST, &"", MiniMap.Kind.CHEST)
	hud.add_child(list)
	list.follow(player, world)
	if has_home:
		_make_gate()
		map.add_mark(GATE, &"MAP_GATE", MiniMap.Kind.PLACE)
	_tell_missions()


func _exit_tree() -> void:
	map.queue_free()
	list.queue_free()
	if is_at_gate or fire >= 0:
		_hud.show_near(&"", false)
	if _player != null and _player.visual.stepped.is_connected(_on_stepped):
		_player.visual.stepped.disconnect(_on_stepped)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0 and _has_home:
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
	var by: int = WorldFires.near(at, CAMP_REACH)
	if by != fire:
		fire = by
		_hud.show_near(&"WORLD_REST" if fire >= 0 else &"", true)
		if fire >= 0:
			_reach_fire()
	if not has_opened and beaten[1] and at.distance_to(CHEST) < CHEST_REACH:
		_open_chest()
	if _has_home and is_at_gate != (at.distance_to(GATE) < GATE_REACH):
		is_at_gate = not is_at_gate
		_hud.show_near(&"WORLD_GATE" if is_at_gate else &"", true)
	_watch_packs(at, delta)


## The last fire that he came to is where he stands up again.
func _reach_fire() -> void:
	var safe: Vector2 = WorldFires.FIRES[fire] + Vector2(2.6, 1.6)
	if safe == _safe:
		return
	has_rested = true
	_safe = safe
	_arena.effects.play(&"ui_confirm")
	_hud.say_place(&"MAP_FIRE")


## Health and potion come back, and the match is kept.
func rest() -> void:
	_player.health.heal(_player.health.max_health)
	_player.potion_ticks = 0
	_arena.effects.play(&"potion")
	Session.save_now()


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


func _watch_packs(at: Vector2, delta: float) -> void:
	for i: int in PACKS.size():
		rests[i] -= delta
		if rests[i] > 0.0:
			continue
		var home: Vector2 = PACKS[i][0]
		if packs[i].is_empty():
			if at.distance_to(home) < float(PACKS[i][1]):
				_raise(i)
		elif packs[i].all(func(enemy: Variant) -> bool: return not is_instance_valid(enemy) or not (enemy as Enemy).is_alive()):
			packs[i] = []
			rests[i] = PACK_RESTS
			beaten[i] = true
			_arena.effects.play(&"wave_clear")
			pack_fell.emit()
			_tell_missions()
		elif at.distance_to(home) > PACK_LEAVES:
			_send_away(i)


func _raise(index: int) -> void:
	var scenes: Array = PACKS[index][2]
	for i: int in scenes.size():
		var place: Vector2 = PACKS[index][0] + Vector2(PACK_ROOM, 0.0).rotated(TAU * i / scenes.size() + 0.4)
		var enemy: Enemy = _arena.spawn_wild(_arena.to_local(world.ground_point(place.x, place.y)) + Vector3.UP * 0.05, scenes[i],
				WorldAreas.roll_level(place, _rng), MobRank.roll(_rng))
		if enemy != null:
			enemy.seat = TAU * i / scenes.size()
			packs[index].append(enemy)


## The same as after a fall: who was left standing comes back whole when the hero does.
func _send_away(index: int) -> void:
	for enemy: Variant in packs[index]:
		if is_instance_valid(enemy):
			(enemy as Enemy).queue_free()
	packs[index] = []


func _stand_up() -> void:
	_arena.clear_enemies()
	for i: int in packs.size():
		packs[i] = []
	world.prepare(_safe)
	_player.respawn(world.ground_point(_safe.x, _safe.y) + Vector3.UP * 0.05)
	_before = _safe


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
