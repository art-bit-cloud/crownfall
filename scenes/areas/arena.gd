class_name Arena
extends Node3D
## Test room of M2 to M4: endless packs that get stronger and drop better items.

signal wave_started(wave: int)
signal wave_cleared(wave: int)
signal player_fell

const THIEF: PackedScene = preload("res://scenes/enemies/thief.tscn")
const PACK_SIZE: int = 7
const MAX_ACTIVE: int = 12
const WAVES_PER_DANGER: int = 8
const FIRST_WAIT_TICKS: int = 90
const NEXT_WAIT_TICKS: int = 150
const RESPAWN_TICKS: int = 150
const GROUPS: int = 3
const GROUP_RADIUS: float = 2.2
const SAFE_RADIUS: float = 7.0
const HALF_SIZE: float = 15.0

@export var spawns_waves: bool = true

var wave: int = 1

var _wait_ticks: int = 0
var _respawn_ticks: int = 0
var _is_fighting: bool = false
var _start: Vector3

@onready var player: Player = $Player
@onready var director: EncounterDirector = $EncounterDirector
@onready var effects: Effects = $Effects
@onready var _enemies: Node3D = $Enemies
@onready var _pickups: Node3D = $Pickups
@onready var _region: NavigationRegion3D = $NavigationRegion3D


func _ready() -> void:
	_start = player.global_position
	_wait_ticks = FIRST_WAIT_TICKS
	player.effects = effects
	player.died.connect(_on_player_died)
	Session.bonus_item_earned.connect(_on_bonus_item_earned)
	_region.bake_navigation_mesh(false)


func set_camera(camera: Camera3D) -> void:
	director.camera = camera
	player.camera = camera


func _physics_process(_delta: float) -> void:
	if _respawn_ticks > 0:
		_respawn_ticks -= 1
		if _respawn_ticks == 0:
			_restart_wave()
		return
	if not spawns_waves or _is_fighting:
		return
	_wait_ticks -= 1
	if _wait_ticks <= 0:
		_start_wave()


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


func spawn_enemy(where: Vector3) -> Enemy:
	if alive_enemies() >= MAX_ACTIVE:
		return null
	var enemy: Enemy = THIEF.instantiate()
	enemy.setup(player, director, effects, wave_health(wave), wave_damage(wave))
	enemy.position = where
	enemy.died.connect(_on_enemy_died)
	_enemies.add_child(enemy)
	return enemy


func drop(kind: Pickup.Kind, where: Vector3, amount: int = 0, item: ItemInstance = null) -> void:
	var pickup: Pickup = Pickup.new()
	pickup.kind = kind
	pickup.amount = amount
	pickup.item = item
	pickup.player = player
	pickup.effects = effects
	pickup.position = Vector3(where.x, 0.8, where.z)
	_pickups.add_child(pickup)


func _start_wave() -> void:
	_is_fighting = true
	Session.danger = wave_danger(wave)
	effects.play(&"wave")
	wave_started.emit(wave)
	# The pack comes from three sides, so that somebody is always behind the player.
	var side: float = randf() * TAU
	for attempt: int in 12:
		if _spot(side).distance_to(player.global_position) >= SAFE_RADIUS:
			break
		side += TAU / 12.0
	var size: int = mini(PACK_SIZE + (wave - 1) / WAVES_PER_DANGER, 10)
	for i: int in size:
		var group: Vector3 = _spot(side + TAU / GROUPS * (i % GROUPS))
		var around: Vector3 = Vector3(GROUP_RADIUS, 0.0, 0.0).rotated(Vector3.UP, i * 2.4)
		var enemy: Enemy = spawn_enemy(_free_place(group + around))
		if enemy != null:
			enemy.seat = TAU * i / size


func _spot(angle: float) -> Vector3:
	return Vector3(cos(angle), 0.0, sin(angle)) * 10.5


## Moves a spawn point out of walls and pillars.
func _free_place(wanted: Vector3) -> Vector3:
	var place: Vector3 = wanted.clamp(Vector3(-HALF_SIZE, 0.0, -HALF_SIZE), Vector3(HALF_SIZE, 0.0, HALF_SIZE))
	var closest: Vector3 = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, place)
	return Vector3(closest.x, 0.05, closest.z) if closest != Vector3.ZERO else Vector3(place.x, 0.05, place.z)


func _on_enemy_died(enemy: Enemy) -> void:
	var where: Vector3 = enemy.global_position
	var table: DropTable = enemy.data.drops
	drop(Pickup.Kind.GOLD, where, table.gold)
	if randf() < table.orb_chance:
		drop(Pickup.Kind.ORB, where)
	var item: ItemInstance = Session.roll_kill(table)
	if item != null:
		drop(Pickup.Kind.ITEM, where, 0, item)
	Session.add_xp(enemy.data.xp)
	if _is_fighting and alive_enemies() == 0 and not player.is_dead():
		_is_fighting = false
		_wait_ticks = NEXT_WAIT_TICKS
		wave_cleared.emit(wave)
		wave += 1
		_attract_all.call_deferred()


func _on_bonus_item_earned() -> void:
	drop(Pickup.Kind.ITEM, player.global_position, 0, Session.roll_bonus_item())


func _attract_all() -> void:
	for pickup: Node in _pickups.get_children():
		if (pickup as Pickup).kind != Pickup.Kind.ITEM:
			(pickup as Pickup).attract()


func _on_player_died() -> void:
	_respawn_ticks = RESPAWN_TICKS
	player_fell.emit()


## Dying costs time only: what is on the ground is collected and the same wave starts again.
func _restart_wave() -> void:
	for enemy: Node in _enemies.get_children():
		enemy.remove_from_group(&"enemies")
		enemy.queue_free()
	player.respawn(_start)
	for pickup: Node in _pickups.get_children():
		(pickup as Pickup).collect()
	_is_fighting = false
	_wait_ticks = FIRST_WAIT_TICKS
