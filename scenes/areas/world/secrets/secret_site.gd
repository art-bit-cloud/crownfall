class_name SecretSite
extends Node3D
## One hidden place of the open world: something to find, what comes out of it, and what it leaves. It has no mark on the map.

signal done(site: SecretSite)

const ODDS: DropTable = preload("res://data/loot/chest.tres")
const LEAVES: float = 58.0
const EACH_TICKS: int = 12
const ROCKS: String = "res://assets/map/meshes/rock_moss_set_01_%s.res"
const ROCK_PAINT: String = "res://assets/map/field/day_rock_moss_set_01_rock_moss_set_01.tres"

var at: Vector2
var world: OpenWorld
var player: Player
var arena: Arena
var hud: Hud
## What the key does here now, or empty.
var near: StringName = &""
var is_done: bool = false
var foes: Array[Enemy] = []

## Who is still to come: [scene, place, health, harm]. One at a time, and whoever finds no room waits.
var _to_come: Array[Array] = []
var _ticks: int = 0


## Called by Secrets before it enters the tree.
func settle(p_world: OpenWorld, p_player: Player, p_arena: Arena, p_hud: Hud, p_at: Vector2) -> void:
	world = p_world
	player = p_player
	arena = p_arena
	hud = p_hud
	at = p_at


func _ready() -> void:
	global_position = world.ground_point(at.x, at.y)
	_build()


## Once in each tick, with how far the hero is.
func watch(distance: float) -> void:
	_ticks += 1
	if not _to_come.is_empty() and _ticks % EACH_TICKS == 0:
		_bring_next()
	_tick(distance)


#region For each kind

func _build() -> void:
	pass


func _tick(_distance: float) -> void:
	pass


## The key, while near is not empty.
func use() -> void:
	pass


## The hero fell or went away: what was not finished begins again.
func gather() -> void:
	_dismiss()

#endregion


func finish() -> void:
	if is_done:
		return
	is_done = true
	near = &""
	done.emit(self)


## They rise in a circle around a place.
func _call(scenes: Array, middle: Vector2, room: float, health: float = 1.0, harm: float = 1.0) -> void:
	for i: int in scenes.size():
		_to_come.append([scenes[i], middle + Vector2(room, 0.0).rotated(TAU * i / scenes.size() + 0.4), health, harm])


func _bring_next() -> void:
	var next: Array = _to_come[0]
	var spot: Vector2 = next[1]
	var body: Enemy = arena.spawn_enemy(arena.to_local(world.ground_point(spot.x, spot.y)) + Vector3.UP * 0.05, next[0],
			next[2] * Session.quest.enemy_health(), next[3] * Session.quest.enemy_harm(), true, Session.quest.enemy_level())
	if body == null:
		return
	_to_come.pop_front()
	foes.append(body)


func _is_clear() -> bool:
	return _to_come.is_empty() and not foes.any(lives)


## The fallen ones stay on the ground; who still stands goes away.
func _dismiss() -> void:
	_to_come.clear()
	for body: Variant in foes:
		if lives(body):
			(body as Enemy).remove_from_group(&"enemies")
			(body as Enemy).queue_free()
	foes.clear()


static func lives(one: Variant) -> bool:
	return is_instance_valid(one) and (one as Enemy).is_alive()


func _rock(kind: String, offset: Vector2, size: float, yaw: float) -> void:
	var rock: MeshInstance3D = MeshInstance3D.new()
	rock.mesh = load(ROCKS % kind)
	rock.set_surface_override_material(0, load(ROCK_PAINT))
	var box: AABB = rock.mesh.get_aabb()
	var share: float = size / maxf(box.size.x, box.size.z)
	add_child(rock)
	rock.rotation.y = yaw
	rock.scale = Vector3.ONE * share
	rock.global_position = world.ground_point(at.x + offset.x, at.y + offset.y) + Vector3.DOWN * box.size.y * share * 0.18
	rock.visibility_range_end = 90.0


func _lamp(color: Color, power: float, reach: float, height: float) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = power
	light.omni_range = reach
	light.position.y = height
	light.distance_fade_enabled = true
	light.distance_fade_begin = 50.0
	add_child(light)
	return light


## Gold in a few piles, and the items of a table.
func _pay(where: Vector3, gold: int, table: DropTable = null) -> void:
	gold = Session.quest.more_gold(gold)
	var piles: int = clampi(gold / 8, 1, 12) if gold > 0 else 0
	for i: int in piles:
		arena.drop(Pickup.Kind.GOLD, where, gold / piles + (1 if i < gold % piles else 0))
	if table != null:
		for item: ItemInstance in Session.roll_drops(table):
			arena.drop(Pickup.Kind.ITEM, where, 0, item)


## One weapon or one amulet of this rarity or better, with the odds of the chest of the ruin between them.
static func prize(rarity: int) -> DropTable:
	var table: DropTable = DropTable.new()
	var odds: PackedFloat32Array = ODDS.weights.duplicate()
	for low: int in rarity:
		odds[low] = 0.0
	table.item_chance = 1.0
	table.weights = odds
	return table
