class_name Arena
extends Node3D
## The room of the tests, and the rules that the kingdom shares: endless packs that get stronger and drop better items. The last of each eight is the boss.

signal wave_started(wave: int)
signal wave_cleared(wave: int)
signal player_fell
## The hunt is over and the hero goes back to the square. Only with ends_in_square.
signal hunt_ended(won: bool)
signal boss_came(king: King)
signal enemy_spoke(voice: String, line: StringName)
## share: how much of it the hero did.
signal enemy_fell(enemy: Enemy, share: float)
signal place_changed(place: StringName, ambience: StringName)

const THIEF: PackedScene = preload("res://scenes/enemies/thief.tscn")
const EMBER: PackedScene = preload("res://scenes/enemies/ember.tscn")
const ZOMBIE: PackedScene = preload("res://scenes/enemies/zombie.tscn")
const MINOTAUR: PackedScene = preload("res://scenes/enemies/minotaur.tscn")
const CYCLOPS: PackedScene = preload("res://scenes/enemies/cyclops/cyclops.tscn")
const DRAGON: PackedScene = preload("res://scenes/enemies/dragon/dragon.tscn")
const MAGE: PackedScene = preload("res://scenes/enemies/mage/smoke_mage.tscn")
const INQUISITOR: PackedScene = preload("res://scenes/enemies/inquisitor.tscn")
const PENITENT: PackedScene = preload("res://scenes/enemies/penitent/penitent.tscn")
const STUMP: PackedScene = preload("res://scenes/enemies/stump/stump.tscn")
const CROSSBOW: PackedScene = preload("res://scenes/enemies/crossbow/crossbow.tscn")
const OVERSEER: PackedScene = preload("res://scenes/enemies/overseer.tscn")
const DEVOURER: PackedScene = preload("res://scenes/enemies/devourer.tscn")
const GUARDIAN: PackedScene = preload("res://scenes/enemies/guardian.tscn")
const CHAINER: PackedScene = preload("res://scenes/enemies/chainer.tscn")
const KING: PackedScene = preload("res://scenes/enemies/king.tscn")
const FALLEN: PackedScene = preload("res://scenes/enemies/fallen/fallen_hero.tscn")
const SCAVENGER: PackedScene = preload("res://scenes/enemies/scavenger/scavenger.tscn")
## Who leads each pack of the eight: the Capataz in the forest and in the court, the Capataz das Correntes in the cemetery, the Guardião da Ruína on the bridge.
const LEADERS: Dictionary[int, PackedScene] = {3: OVERSEER, 5: CHAINER, 6: GUARDIAN, 7: OVERSEER}
const MINIONS: int = 4
## The packs of each place, three for each: t Ossada Ladra, l Lança-Brasa, d Devorador, z Zumbi, m Minotauro.
const PACKS: Dictionary[int, Array] = {
	1: ["tttttz", "ttttzz", "tttttt"],
	2: ["zzztld", "ttmlld", "tzzdll"],
	3: ["tmll", "tzzld", "ttmld"],
	4: ["mmtll", "zzzml", "ttmdl"],
	5: ["zzzl", "tzzd", "tzml"],
	6: ["tmll", "ttzd", "mzld"],
	7: ["mmtl", "tzzml", "tmzdl"]}
const LETTERS: Dictionary[String, PackedScene] = {"t": THIEF, "l": EMBER, "d": DEVOURER, "z": ZOMBIE, "m": MINOTAUR, "c": CYCLOPS, "f": MAGE, "a": DRAGON}
## One more enemy for each danger after the first.
const MAX_EXTRAS: int = 3
const MAX_ACTIVE: int = 12
## Below this share of the life taken by the hero, an enemy of a battle leaves no orb.
const ORB_SHARE: float = 0.25
const WAVES_PER_DANGER: int = 8
const FIRST_WAIT_TICKS: int = 90
const NEXT_WAIT_TICKS: int = 150
## After the boss there is time for the fall, the loot and the victory song.
const BOSS_WAIT_TICKS: int = 540
const RESPAWN_TICKS: int = 150
const GROUPS: int = 3
const GROUP_RADIUS: float = 2.2
const SAFE_RADIUS: float = 7.0
const HALF_SIZE: float = 15.0

@export var spawns_waves: bool = true
## After a fall or after the boss the hunt ends, instead of going on by itself.
@export var ends_in_square: bool = false

var wave: int = 1
## How many may stand at once here. The open world raises it.
var most: int = MAX_ACTIVE

## Which pack each place had last, and the wave it was chosen for.
var _ways: Dictionary[int, int] = {}
var _way_wave: int = 0
var _wait_ticks: int = 0
var _respawn_ticks: int = 0
var _is_fighting: bool = false
## Who is still to come in this wave: [place, scene, seat]. One in each tick, so that the picture never stops.
var _to_come: Array[Array] = []
## Of the packs outside of the hunt, also one in each tick: [who has them, place, scene, seat, health, harm].
var _rising: Array[Array] = []
var _start: Vector3
var _end_ticks: int = 0
## The hero is in another place: this one is hidden and stands still.
var _is_away: bool = false
var _hidden: Array[Node3D] = []

@onready var player: Player = $Player
@onready var director: EncounterDirector = $EncounterDirector
@onready var effects: Effects = $Effects
@onready var _enemies: Node3D = $Enemies
@onready var _pickups: Node3D = $Pickups


func _ready() -> void:
	_start = player.global_position
	_wait_ticks = FIRST_WAIT_TICKS
	player.effects = effects
	player.died.connect(_on_player_died)
	_prepare()


## What only this place needs.
func _prepare() -> void:
	var region: NavigationRegion3D = $NavigationRegion3D
	region.bake_navigation_mesh(false)
	for piece: Node in $Scenery.get_children():
		if piece.name.begins_with("Brazier"):
			Sounds.add_loop(piece as Node3D, &"fire_loop", 1.2, 12.0)


## Comes back to the match at the beginning of a pack.
func start_at(number: int) -> void:
	wave = maxi(number, 1)
	spawns_waves = true
	_is_fighting = false
	_to_come.clear()
	_end_ticks = 0
	_wait_ticks = FIRST_WAIT_TICKS
	player.respawn(_start)


func first_view() -> Vector3:
	return Vector3.FORWARD


## Hides the scenery and stops the packs while the hero is in the square. The hero and the effects go with him.
func set_away(away: bool) -> void:
	if away == _is_away:
		return
	_is_away = away
	if not away:
		for piece: Node3D in _hidden:
			piece.show()
		_hidden.clear()
		return
	spawns_waves = false
	effects.scars.clear()
	clear_enemies()
	for child: Node in get_children():
		var piece: Node3D = child as Node3D
		if piece != null and piece.visible and not piece in [player, effects, _enemies, _pickups]:
			piece.hide()
			_hidden.append(piece)


## What is on the ground goes to the player, so that leaving loses nothing.
func collect_all() -> void:
	for pickup: Node in _pickups.get_children():
		(pickup as Pickup).collect()


func set_camera(camera: Camera3D) -> void:
	director.camera = camera
	player.camera = camera


func _physics_process(_delta: float) -> void:
	if not _rising.is_empty():
		_raise_next()
	if _is_away:
		return
	if _respawn_ticks > 0:
		_respawn_ticks -= 1
		if _respawn_ticks == 0:
			if ends_in_square:
				hunt_ended.emit(false)
			else:
				_restart_wave()
		return
	if _end_ticks > 0:
		_end_ticks -= 1
		if _end_ticks == 0:
			hunt_ended.emit(true)
		return
	if not _to_come.is_empty():
		_bring_next()
	if not spawns_waves or _is_fighting:
		return
	_wait_ticks -= 1
	if _wait_ticks <= 0 and _can_start():
		_start_wave()


func _can_start() -> bool:
	return true


func objective() -> String:
	return tr(&"OBJECTIVE_BOSS") if is_boss_wave(wave) else tr(&"OBJECTIVE") % [wave, alive_enemies()]


func alive_enemies() -> int:
	return get_tree().get_nodes_in_group(&"enemies").size()


## Each group of eight waves follows the stretches of the real map: x1, x1.4 and x1.8.
static func wave_health(number: int) -> float:
	return [1.0, 1.0, 1.0, 1.4, 1.4, 1.8, 1.8, 1.8][(number - 1) % WAVES_PER_DANGER] \
			* Formulas.danger_health(wave_danger(number))


static func wave_damage(number: int) -> float:
	return [1.0, 1.0, 1.0, 1.2, 1.2, 1.4, 1.4, 1.4][(number - 1) % WAVES_PER_DANGER] \
			* Formulas.danger_damage(wave_danger(number))


static func wave_danger(number: int) -> int:
	return 1 + (number - 1) / WAVES_PER_DANGER


static func is_boss_wave(number: int) -> bool:
	return number % WAVES_PER_DANGER == 0


## Who comes in each pack, after its leader. way: which of the three packs of that place.
static func pack(number: int, way: int = 0) -> Array[PackedScene]:
	if is_boss_wave(number):
		return [KING]
	var place: int = number % WAVES_PER_DANGER
	var scenes: Array[PackedScene] = []
	for letter: String in PACKS[place][way % (PACKS[place] as Array).size()]:
		scenes.append(LETTERS[letter])
	for i: int in mini((number - 1) / WAVES_PER_DANGER, MAX_EXTRAS):
		scenes.append([THIEF, ZOMBIE, MINOTAUR][(i + way) % 3])
	scenes.shuffle()
	if LEADERS.has(place):
		scenes.push_front(LEADERS[place])
	return scenes


## The pack of this wave stays the same after a fall, and is never the last one of that place.
func _way_of(number: int) -> int:
	if _way_wave != number:
		_way_wave = number
		var place: int = number % WAVES_PER_DANGER
		_ways[place] = (_ways[place] + randi_range(1, 2)) % 3 if _ways.has(place) else randi() % 3
	return _ways[number % WAVES_PER_DANGER]


## health and harm: a share of what it has in the hunts.
func spawn_enemy(where: Vector3, scene: PackedScene = THIEF, health: float = 1.0, harm: float = 1.0, is_announced: bool = true) -> Enemy:
	if alive_enemies() >= most:
		return null
	var enemy: Enemy = scene.instantiate()
	# The boss only follows the Danger, not the stretch of the map.
	var is_boss: bool = scene == KING
	enemy.setup(player, director, effects,
			health * (Formulas.danger_health(wave_danger(wave)) if is_boss else wave_health(wave)),
			harm * (Formulas.danger_damage(wave_danger(wave)) if is_boss else wave_damage(wave)))
	enemy.position = where
	enemy.is_announced = is_announced
	enemy.died.connect(_on_enemy_died)
	enemy.spoke.connect(enemy_spoke.emit)
	_enemies.add_child(enemy)
	return enemy


## One that was made by its own story, at a place of the world.
func take_in(enemy: Enemy, where: Vector3) -> void:
	enemy.position = _enemies.to_local(where)
	enemy.died.connect(_on_enemy_died)
	enemy.spoke.connect(enemy_spoke.emit)
	_enemies.add_child(enemy)


## One of the open world: its strength comes from its level and its rarity, not from the waves.
func spawn_wild(where: Vector3, scene: PackedScene, level: int, rank: int) -> Enemy:
	if alive_enemies() >= most:
		return null
	var enemy: Enemy = scene.instantiate()
	enemy.level = level
	enemy.rank = rank
	enemy.setup(player, director, effects, Formulas.wild_health(level) * MobRank.HEALTH[rank],
			Formulas.wild_harm(level) * MobRank.HARM[rank] * Formulas.level_edge(level, Session.level))
	enemy.position = where
	enemy.died.connect(_on_enemy_died)
	enemy.spoke.connect(enemy_spoke.emit)
	_enemies.add_child(enemy)
	return enemy


## A pack outside of the hunt: the first one rises now and the others right after. Each one goes into the list when it rises.
func raise_pack(into: Array, scenes: Array, places: PackedVector3Array, health: float = 1.0, harm: float = 1.0) -> void:
	for i: int in scenes.size():
		_rising.append([into, places[i], TAU * i / scenes.size(), spawn_enemy.bind(places[i], scenes[i], health, harm)])
	_raise_next()


## The same in the open world: each one with its level and its rarity.
func raise_wild_pack(into: Array, scenes: Array, places: PackedVector3Array, levels: PackedInt32Array, ranks: PackedInt32Array) -> void:
	for i: int in scenes.size():
		_rising.append([into, places[i], TAU * i / scenes.size(), spawn_wild.bind(places[i], scenes[i], levels[i], ranks[i])])
	_raise_next()


## Who of this pack did not rise yet stays where he is.
func forget_pack(into: Array) -> void:
	_rising.assign(_rising.filter(func(next: Array) -> bool: return not is_same(next[0], into)))


func is_rising(into: Array) -> bool:
	return _rising.any(func(next: Array) -> bool: return is_same(next[0], into))


func _raise_next() -> void:
	var next: Array = _rising.pop_front()
	var enemy: Enemy = (next[3] as Callable).call()
	if enemy != null:
		enemy.seat = next[2]
		(next[0] as Array).append(enemy)


func drop(kind: Pickup.Kind, where: Vector3, amount: int = 0, item: ItemInstance = null) -> void:
	var pickup: Pickup = Pickup.new()
	pickup.kind = kind
	pickup.amount = amount
	pickup.item = item
	pickup.player = player
	pickup.effects = effects
	pickup.ground = where.y
	pickup.position = where + Vector3.UP * 0.8
	_pickups.add_child(pickup)


func _start_wave() -> void:
	_is_fighting = true
	Session.danger = wave_danger(wave)
	effects.play(&"wave")
	wave_started.emit(wave)
	var scenes: Array[PackedScene] = pack(wave, _way_of(wave))
	var places: PackedVector3Array = _places(scenes.size())
	if is_boss_wave(wave):
		_spawn_king(places[0])
		return
	for i: int in scenes.size():
		_to_come.append([places[i], scenes[i], TAU * i / scenes.size()])
	_bring_next()


func _bring_next() -> void:
	var next: Array = _to_come.pop_front()
	var enemy: Enemy = spawn_enemy(next[0], next[1])
	if enemy != null:
		enemy.seat = next[2]


## Where each one comes from: three sides, so that somebody is always behind the player.
func _places(count: int) -> PackedVector3Array:
	var side: float = randf() * TAU
	for attempt: int in 12:
		if _spot(side).distance_to(player.global_position) >= SAFE_RADIUS:
			break
		side += TAU / 12.0
	var places: PackedVector3Array = []
	for i: int in count:
		var group: Vector3 = _spot(side + TAU / GROUPS * (i % GROUPS))
		places.append(_free_place(group + Vector3(GROUP_RADIUS if count > 1 else 0.0, 0.0, 0.0).rotated(Vector3.UP, i * 2.4)))
	return places


func _spawn_king(where: Vector3) -> void:
	var king: King = spawn_enemy(where, KING) as King
	king.called_help.connect(_spawn_minions.bind(king))
	boss_came.emit(king)


func _spawn_minions(king: King) -> void:
	for i: int in MINIONS:
		var around: Vector3 = Vector3(4.0, 0.0, 0.0).rotated(Vector3.UP, TAU * i / MINIONS)
		var minion: Enemy = spawn_enemy(_free_place(king.global_position + around))
		if minion != null:
			minion.is_minion = true
			minion.seat = TAU * i / MINIONS


func _spot(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle)) * 10.5


## Moves a spawn point out of walls and pillars.
func _free_place(wanted: Vector3) -> Vector3:
	var place: Vector3 = wanted.clamp(Vector3(-HALF_SIZE, 0.0, -HALF_SIZE), Vector3(HALF_SIZE, 0.0, HALF_SIZE))
	var closest: Vector3 = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, place)
	return Vector3(closest.x, 0.05, closest.z) if closest != Vector3.ZERO else Vector3(place.x, 0.05, place.z)


func _on_enemy_died(enemy: Enemy) -> void:
	var where: Vector3 = _ground_below(enemy.global_position)
	var table: DropTable = enemy.data.drops
	var share: float = _share_of_hero(enemy)
	enemy_fell.emit(enemy, share)
	if share >= ORB_SHARE and randf() < table.orb_chance:
		drop(Pickup.Kind.ORB, where)
	if not enemy.is_minion:
		_reward(enemy, where, table, share)
	if _is_fighting and _to_come.is_empty() and alive_enemies() == 0 and not player.is_dead():
		_is_fighting = false
		_wait_ticks = BOSS_WAIT_TICKS if is_boss_wave(wave) else NEXT_WAIT_TICKS
		if not is_boss_wave(wave):
			effects.play(&"wave_clear")
		elif ends_in_square:
			_end_ticks = BOSS_WAIT_TICKS
		wave_cleared.emit(wave)
		wave += 1
		_attract_all.call_deferred()


## Whoever watches a battle earns nothing: of its fighters, the hero is paid for the life that he took.
func _share_of_hero(enemy: Enemy) -> float:
	return 1.0 if enemy.side == 0 else clampf(float(enemy.hurt_by_player) / enemy.health.max_health, 0.0, 1.0)


func _reward(enemy: Enemy, where: Vector3, table: DropTable, share: float = 1.0) -> void:
	if enemy.side != 0:
		var paid: int = roundi(_gold_of(table.gold) * share)
		if paid > 0:
			drop(Pickup.Kind.GOLD, where, paid)
		var learned: int = roundi(_xp_of(enemy.data.xp) * share)
		if learned > 0:
			Session.add_xp(learned)
		return
	if enemy.level > 0:
		_reward_wild(enemy, where, table)
		return
	var is_boss: bool = enemy is King
	if is_boss:
		Session.count_boss_win()
		for minion: Node in get_tree().get_nodes_in_group(&"enemies"):
			(minion as Enemy).perish()
	var piles: int = 10 if is_boss else 1
	for i: int in piles:
		drop(Pickup.Kind.GOLD, where + _around(i, piles, 1.6), _gold_of(table.gold) / piles)
	var items: Array[ItemInstance] = Session.roll_drops(table) if pays_items else ([] as Array[ItemInstance])
	for i: int in items.size():
		drop(Pickup.Kind.ITEM, where + _around(i, items.size(), 2.4), 0, items[i])
	var xp: int = _xp_of(enemy.data.xp)
	Session.add_xp(xp)
	effects.xp_wisps(where, player, xp)


## Out of the hunt in the ring, who has no level of his own pays by the level of the world.
func _gold_of(base: int) -> int:
	return WorldLevel.gold(base) if _is_away else base


func _xp_of(base: int) -> int:
	return WorldLevel.xp(base) if _is_away else base


## Experience and coins, and now and then an item of a leader. The common enemies have a table without items.
func _reward_wild(enemy: Enemy, where: Vector3, table: DropTable) -> void:
	var gold: int = Formulas.wild_gold(table.gold, enemy.rank, enemy.level)
	var piles: int = mini([1, 2, 4, 8][enemy.rank], gold)
	for i: int in piles:
		drop(Pickup.Kind.GOLD, where + _around(i, piles, 1.0), gold / piles + (1 if i < gold % piles else 0))
	var items: Array[ItemInstance] = Session.roll_drops(table, enemy.level)
	for i: int in items.size():
		drop(Pickup.Kind.ITEM, where + _around(i, items.size(), 1.6), 0, items[i])
	var xp: int = Formulas.wild_xp(enemy.data.xp, enemy.rank, enemy.level, Session.level)
	Session.add_xp(xp)
	effects.xp_wisps(where, player, xp)


## A pack may die in the air.
func _ground_below(where: Vector3) -> Vector3:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(where + Vector3.UP, where + Vector3.DOWN * 8.0, HitQuery.WORLD_MASK)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"] if not hit.is_empty() else where


func _around(index: int, count: int, distance: float) -> Vector3:
	return Vector3(distance, 0.0, 0.0).rotated(Vector3.UP, TAU * index / count) if count > 1 else Vector3.ZERO


func _attract_all() -> void:
	for pickup: Node in _pickups.get_children():
		if (pickup as Pickup).kind != Pickup.Kind.ITEM:
			(pickup as Pickup).attract()


func _on_player_died() -> void:
	player_fell.emit()
	# in the field, the journey says where he stands up
	if _is_away:
		return
	_end_ticks = 0
	_respawn_ticks = RESPAWN_TICKS


## The memory of a king pays gold and experience, never what he left the first time.
var pays_items: bool = true


## Dying costs time only: what is on the ground is collected and the same wave starts again.
func _restart_wave() -> void:
	clear_enemies()
	player.respawn(_start)
	collect_all()
	_is_fighting = false
	_wait_ticks = FIRST_WAIT_TICKS


func clear_enemies() -> void:
	_to_come.clear()
	_rising.clear()
	for enemy: Node in _enemies.get_children():
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	for shot: Node in get_tree().get_nodes_in_group(&"shots"):
		shot.queue_free()
