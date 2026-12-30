class_name Expedition
extends Node3D
## One way out into the open world: two packs, a fire that keeps the hero, a chest in the ruin and the small map.
## Whoever is beaten stays down until the next way out. A fall only sends the hero back to the last fire, and the pack that was left standing is whole again.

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
## A pack, a battle and the herds may stand at the same time.
const MOST_ACTIVE: int = 19

var world: OpenWorld
var map: MiniMap = MiniMap.new()
var beaten: Array[bool] = [false, false]
var packs: Array[Array] = [[], []]
var herds: Herds = Herds.new()
var battles: Battles = Battles.new()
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


func begin(p_world: OpenWorld, player: Player, arena: Arena, hud: Hud) -> void:
	world = p_world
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
	herds.begin(world, player, arena)
	hud.add_child(map)
	map.follow(player, world)
	map.add_mark(CAMP, &"MAP_FIRE", MiniMap.Kind.FIRE)
	map.add_mark(RUIN, &"MAP_RUIN", MiniMap.Kind.PLACE)
	map.add_mark(CHEST, &"", MiniMap.Kind.CHEST)
	arena.most = MOST_ACTIVE
	add_child(battles)
	battles.begin(world, player, arena, map)


func _exit_tree() -> void:
	map.queue_free()
	if _player != null and _player.visual.stepped.is_connected(_on_stepped):
		_player.visual.stepped.disconnect(_on_stepped)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0:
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
	_watch_packs(at)


func _watch_packs(at: Vector2) -> void:
	for i: int in PACKS.size():
		if beaten[i]:
			continue
		var home: Vector2 = PACKS[i][0]
		if packs[i].is_empty():
			if at.distance_to(home) < float(PACKS[i][1]):
				_raise(i)
		elif packs[i].all(func(enemy: Variant) -> bool: return not is_instance_valid(enemy) or not (enemy as Enemy).is_alive()):
			beaten[i] = true
			_arena.effects.play(&"wave_clear")
		elif at.distance_to(home) > PACK_LEAVES:
			_send_away(i)


func _raise(index: int) -> void:
	var scenes: Array = PACKS[index][2]
	for i: int in scenes.size():
		var place: Vector2 = PACKS[index][0] + Vector2(PACK_ROOM, 0.0).rotated(TAU * i / scenes.size() + 0.4)
		var enemy: Enemy = _arena.spawn_enemy(_arena.to_local(world.ground_point(place.x, place.y)) + Vector3.UP * 0.05, scenes[i])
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
	herds.gather()
	battles.gather()
	_arena.clear_enemies()
	for i: int in packs.size():
		if not beaten[i]:
			packs[i] = []
	world.prepare(_safe)
	_player.respawn(world.ground_point(_safe.x, _safe.y) + Vector3.UP * 0.05)
	_before = _safe


func _open_chest() -> void:
	has_opened = true
	map.drop_mark(CHEST)
	var where: Vector3 = _chest.global_position + Vector3.UP * 0.1
	_arena.effects.play_at(&"inventory_open", where)
	for i: int in CHEST_COINS:
		_arena.drop(Pickup.Kind.GOLD, where, CHEST_GOLD)
	_arena.drop(Pickup.Kind.ITEM, where, 0, Journey._find_of(ItemData.Slot.ARMOR, &"armor", Rarity.EPIC, 6))


func _on_stepped(is_running: bool) -> void:
	_arena.effects.play_at(StringName("footstep_%s" % world.surface_at(_player.global_position)), _player.global_position, 1.0 if is_running else 0.92)
