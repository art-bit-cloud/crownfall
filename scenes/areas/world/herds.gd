class_name Herds
extends Node3D
## The game of the open world, in small herds that live far enough from the road of the packs. A herd stands only while the hero is around,
## and comes back some time after the last of it fell, when he is not looking at the place.

const WOLF: PackedScene = preload("res://scenes/enemies/wolf.tscn")
const STAG: PackedScene = preload("res://scenes/enemies/stag.tscn")
const BOAR: PackedScene = preload("res://scenes/enemies/boar.tscn")
## Its place and who is in it. The places are glades out of the stream: no trunk within some 9 m, or the pines hide the animals.
const PLACES: Array[Array] = [
	[Vector2(94.0, 560.0), [STAG, STAG, STAG]],
	[Vector2(-110.0, 686.0), [BOAR, BOAR]],
	[Vector2(52.0, 644.0), [WOLF, WOLF, WOLF]],
	[Vector2(-68.0, 620.0), [STAG, STAG, STAG]],
	[Vector2(52.0, 764.0), [BOAR, BOAR]],
	[Vector2(-80.0, 842.0), [WOLF, WOLF, WOLF]],
	[Vector2(-26.0, 902.0), [STAG, STAG]],
	[Vector2(130.0, 878.0), [WOLF, WOLF, WOLF, WOLF]],
]
const COMES: float = 72.0
const GOES: float = 104.0
## Seconds until a hunted herd comes back, and how far the hero has to be then.
const RETURNS: float = 90.0
const UNSEEN: float = 42.0
const ROOM: float = 3.2
## All the herds together: the packs need their own places among the ones that may stand at once.
const MOST: int = 8
## No herd stands this near to a battle: the noise drove it away.
const NOISY: float = 34.0

var herds: Array[Array] = []
var waits: Array[float] = []
## What the wolves of each place eat, null at the others.
var carcasses: Array[Carcass] = []
## Null where nobody fights.
var battles: Battles
## Where a pack or a quest stands now. Several glades are of both: the animals come back when the pack is gone.
var taken: Array[Vector2] = []

var _world: OpenWorld
var _player: Player
var _arena: Arena


func begin(world: OpenWorld, player: Player, arena: Arena) -> void:
	_world = world
	_player = player
	_arena = arena
	for place: Array in PLACES:
		herds.append([])
		waits.append(0.0)
		carcasses.append(null)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	var here: Vector3 = _world.to_local(_player.global_position)
	for i: int in PLACES.size():
		_watch(i, Vector2(here.x, here.z).distance_to(PLACES[i][0]), delta)
	var nearest: Carcass = null
	for meal: Carcass in carcasses:
		if meal != null and (nearest == null or meal.global_position.distance_to(_player.global_position) < nearest.global_position.distance_to(_player.global_position)):
			nearest = meal
	if nearest != null:
		nearest.press_grass()


func alive() -> int:
	var total: int = 0
	for herd: Array in herds:
		total += herd.filter(_lives).size()
	return total


## Takes everybody away, as when the hero falls. Nobody counts as hunted.
func gather() -> void:
	for i: int in herds.size():
		_send_away(i)


func _watch(index: int, distance: float, delta: float) -> void:
	if herds[index].is_empty():
		if distance > GOES:
			_take_carcass(index)
		waits[index] = maxf(waits[index] - delta, 0.0)
		var is_near: bool = distance < COMES and (waits[index] == 0.0)
		var size: int = PLACES[index][1].size()
		if is_near and distance > UNSEEN and not _hears_battle(index) and alive() + size <= MOST and _arena.alive_enemies() + size <= Arena.MAX_ACTIVE:
			_raise(index)
	elif not herds[index].any(_lives):
		herds[index] = []
		waits[index] = RETURNS
	elif (distance > GOES or _hears_battle(index)) and herds[index].filter(_lives).all(func(one: Animal) -> bool: return one.global_position.distance_to(_player.global_position) > UNSEEN):
		_send_away(index)


## A battle or a pack near it, or a place that the errand of the mages keeps for itself.
func _hears_battle(index: int) -> bool:
	var busy: Array[Vector2] = taken.duplicate()
	if battles != null:
		busy.append_array(battles.reserved)
	if battles != null and battles.state != Battles.State.NONE:
		busy.append(battles.place)
	return busy.any(func(spot: Vector2) -> bool: return spot.distance_to(PLACES[index][0]) < NOISY)


static func _lives(one: Variant) -> bool:
	return is_instance_valid(one) and (one as Animal).is_alive()


func _raise(index: int) -> void:
	var scenes: Array = PLACES[index][1]
	var herd: Array[Animal] = []
	var meal: Carcass = _lay_carcass(index) if scenes[0] == WOLF else null
	for i: int in scenes.size():
		var at: Vector2 = PLACES[index][0] + Vector2(ROOM, 0.0).rotated(TAU * i / scenes.size() + randf())
		if meal != null:
			var seat: Vector3 = _world.to_local(meal.seat(i))
			at = Vector2(seat.x, seat.z)
		var animal: Animal = _arena.spawn_enemy(_arena.to_local(_world.ground_point(at.x, at.y)) + Vector3.UP * 0.05, scenes[i],
				Session.quest.enemy_health(), Session.quest.enemy_harm(), true, Session.quest.enemy_level()) as Animal
		if animal != null:
			animal.seat = TAU * i / scenes.size()
			if meal != null:
				animal.dine(meal, i)
			herd.append(animal)
	for animal: Animal in herd:
		animal.herd = herd
	herds[index] = herd


## The one that is still there from the last pack serves the next.
func _lay_carcass(index: int) -> Carcass:
	if carcasses[index] != null:
		return carcasses[index]
	var meal: Carcass = Carcass.new()
	add_child(meal)
	meal.lay(_world, PLACES[index][0], randf() * TAU)
	carcasses[index] = meal
	return meal


func _take_carcass(index: int) -> void:
	if carcasses[index] != null:
		carcasses[index].queue_free()
		carcasses[index] = null


func _send_away(index: int) -> void:
	_take_carcass(index)
	for one: Variant in herds[index]:
		if is_instance_valid(one) and (one as Animal).is_alive():
			(one as Animal).remove_from_group(&"enemies")
			(one as Animal).queue_free()
	herds[index] = []
