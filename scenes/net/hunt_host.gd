class_name HuntHost
extends Node3D
## The hunt of a match, in the server: the ground, the packs and the life of each enemy. It keeps a hero for each person who is in the hunt,
## so that the enemies see where he is and what he does.

const WORLD: PackedScene = preload("res://assets/map/kingdom_world.scn")
const PROPS: PackedScene = preload("res://scenes/areas/props_kingdom.tscn")
## In the order of the numbers that travel.
const KINDS: Array[PackedScene] = [Arena.THIEF, Arena.EMBER, Arena.ZOMBIE, Arena.MINOTAUR, Arena.OVERSEER, Arena.DEVOURER, Arena.GUARDIAN, Arena.CHAINER]
## Out of here somebody is in the square.
const GROUND: Rect2 = Rect2(-90, -90, 180, 180)
## Each person after the first makes the enemies last this much more.
const TOUGHNESS: float = 0.6
## And lets one more light blow come at the same time.
const MORE_BLOWS: int = 1
const AIM_TICKS: int = 15
## Who is being chased now only changes for somebody clearly nearer.
const LOYALTY: float = 1.5
## Farther than this from an enemy no blow is true.
const LONGEST_BLOW: float = 45.0
## Outside the place of the pack by more than this, an enemy comes back.
const LEASH: float = 12.0
## And beyond this they give up on whoever ran away, and go back to walk around their place.
const GIVES_UP: float = 7.0

var net: Node
var wave: int = 1
var heroes: Dictionary[int, GuestHero] = {}
var enemies: Dictionary[int, RuledEnemy] = {}
var effects: Effects = QuietEffects.new()
var director: EncounterDirector = EncounterDirector.new()

var _pack: Node3D = Node3D.new()
var _time: float = 0.0
var _ticks: int = 0
var _last_number: int = 0
var _wait_ticks: int = Arena.FIRST_WAIT_TICKS
var _is_fighting: bool = false
var _to_come: Array[Array] = []
var _news: Array = []


func _ready() -> void:
	if net == null:
		net = Net
	_lay_ground()
	add_child(effects)
	add_child(director)
	add_child(_pack)
	net.guest_moved.connect(_on_guest_moved)
	net.guest_changed.connect(func(number: int) -> void: if heroes.has(number): heroes[number].dress_as(_sheet_of(number)))
	net.guest_left.connect(_lose_hero)
	net.guest_acted.connect(func(number: int, deed: PackedFloat32Array) -> void: if heroes.has(number): heroes[number].hear_deed(deed))
	net.blow_claimed.connect(_on_blow_claimed)


## Only what stops a body or shows the way.
func _lay_ground() -> void:
	for scene: PackedScene in [WORLD, PROPS]:
		var ground: Node = scene.instantiate()
		for piece: Node in ground.find_children("*", "VisualInstance3D", true, false):
			if piece.get_child_count() == 0:
				piece.free()
		add_child(ground)


#region Who is here

func _sheet_of(number: int) -> HeroSheet:
	return HeroSheet.from_data(net.guests[number].sheet)


static func is_in_hunt(where: Vector3) -> bool:
	return where.y > -100.0 and GROUND.has_point(Vector2(where.x, where.z))


func _on_guest_moved(number: int, moment: PackedFloat32Array) -> void:
	if not is_in_hunt(Vector3(moment[1], moment[2], moment[3])):
		_lose_hero(number)
		return
	if not heroes.has(number):
		if net.guests[number].sheet.is_empty():
			return
		var hero: GuestHero = GuestHero.make(net.guests[number].nick, _sheet_of(number), effects)
		hero.position = Vector3(moment[1], moment[2], moment[3])
		heroes[number] = hero
		add_child(hero)
		_welcome(number)
	heroes[number].hear(moment)


## Who comes later finds the fight as it is.
func _welcome(number: int) -> void:
	var news: Array = [[FoeNews.Kind.WAVE, wave, _is_fighting]]
	for enemy: RuledEnemy in enemies.values():
		if enemy.is_alive():
			news.append(_birth(enemy, false))
	net.tell_foes(number, news)


func _lose_hero(number: int) -> void:
	if not heroes.has(number):
		return
	var hero: GuestHero = heroes[number]
	heroes.erase(number)
	if heroes.is_empty():
		_clear()
	else:
		for enemy: RuledEnemy in enemies.values():
			if enemy.player == hero:
				enemy.player = _nearest(enemy.global_position, null)
	hero.queue_free()
	if net.guests.is_empty():
		wave = 1


## Everybody left: the pack goes away and waits for the next ones.
func _clear() -> void:
	for enemy: RuledEnemy in enemies.values():
		enemy.queue_free()
	enemies.clear()
	_to_come.clear()
	_is_fighting = false
	_wait_ticks = Arena.FIRST_WAIT_TICKS


## The nearest one on his feet. now: who is being chased already.
func _nearest(where: Vector3, now: Player) -> Player:
	var best: Player = null
	var least: float = INF
	for hero: GuestHero in heroes.values():
		var far: float = hero.global_position.distance_to(where) - (LOYALTY if hero == now else 0.0) \
				+ (1000.0 if hero.is_unseen() else 0.0) + (100000.0 if hero.is_dead() else 0.0)
		if far < least:
			least = far
			best = hero
	return best

#endregion


func _physics_process(delta: float) -> void:
	_time += delta
	_ticks += 1
	_look_after()
	if not heroes.is_empty():
		_run_waves()
		if _ticks % AIM_TICKS == 0:
			_aim()
	_tell()


func _aim() -> void:
	director.capacity = EncounterDirector.CAPACITY + MORE_BLOWS * (heroes.size() - 1)
	for enemy: RuledEnemy in enemies.values():
		if enemy.state in [Enemy.State.CHASE, Enemy.State.WAIT]:
			enemy.player = _nearest(enemy.global_position, enemy.player)
			if not (_stage()["wakes"] as Rect2).grow(GIVES_UP).has_point(_flat(enemy.player.global_position)):
				var home: Vector2 = (_stage()["spawn"] as Rect2).get_center()
				enemy.blind(AIM_TICKS + 4, Vector3(home.x, enemy.global_position.y, home.y))


## The dead ones leave the count, and nobody stays out of reach.
func _look_after() -> void:
	var area: Rect2 = (_stage()["wakes"] as Rect2).grow(LEASH)
	for number: int in enemies.keys():
		if not is_instance_valid(enemies[number]):
			enemies.erase(number)
			continue
		var enemy: RuledEnemy = enemies[number]
		if _ticks % 10 == 0 and enemy.is_alive() and enemy.state != Enemy.State.HELD \
				and (enemy.global_position.y < enemy.player.global_position.y - 6.0 or not area.has_point(_flat(enemy.global_position))):
			enemy.global_position = _places(1)[0]
			enemy.velocity = Vector3.ZERO


#region The packs

func _stage() -> Dictionary:
	return Kingdom.STAGES[(wave - 1) % Arena.WAVES_PER_DANGER]


func alive() -> int:
	return enemies.values().filter(func(enemy: RuledEnemy) -> bool: return is_instance_valid(enemy) and enemy.is_alive()).size()


func _run_waves() -> void:
	if not _to_come.is_empty():
		var next: Array = _to_come.pop_front()
		_bring(next[0], next[1], next[2])
	elif _is_fighting:
		if alive() == 0:
			_is_fighting = false
			_news.append([FoeNews.Kind.WAVE, wave, false])
			_go_on()
			_news.append([FoeNews.Kind.WAVE, wave, false])
			_wait_ticks = Arena.NEXT_WAIT_TICKS
	else:
		_wait_ticks -= 1
		if _wait_ticks <= 0 and heroes.values().any(func(hero: GuestHero) -> bool: return not hero.is_dead() and (_stage()["wakes"] as Rect2).has_point(_flat(hero.global_position))):
			_start()


## The boss still waits for its turn, and the trail only has enemies in the first lap.
func _go_on() -> void:
	wave += 1
	while Arena.is_boss_wave(wave) or (wave > 1 and wave % Arena.WAVES_PER_DANGER == 1):
		wave += 1


func _start() -> void:
	_is_fighting = true
	_news.append([FoeNews.Kind.WAVE, wave, true])
	var scenes: Array[PackedScene] = Arena.pack(wave, randi() % 3)
	var places: PackedVector3Array = _places(scenes.size())
	for i: int in scenes.size():
		_to_come.append([places[i], KINDS.find(scenes[i]), TAU * i / scenes.size()])


func _bring(where: Vector3, kind: int, seat: float) -> RuledEnemy:
	var enemy: RuledEnemy = RuledEnemy.make(KINDS[kind])
	_last_number += 1
	enemy.number = _last_number
	enemy.set_meta(&"kind", kind)
	enemy.setup(_nearest(where, null), director, effects, Arena.wave_health(wave) * (1.0 + TOUGHNESS * (heroes.size() - 1)), Arena.wave_damage(wave))
	enemy.position = where
	enemy.seat = seat
	enemies[enemy.number] = enemy
	_pack.add_child(enemy)
	enemy.has_news = false
	_news.append(_birth(enemy, true))
	return enemy


func _birth(enemy: RuledEnemy, is_new: bool) -> Array:
	return [FoeNews.Kind.BORN, enemy.number, enemy.get_meta(&"kind"), enemy.way_of_standing(), enemy.global_position, enemy.visual.rotation.y,
			enemy.health.health, enemy.health.max_health, enemy.damage_mult, is_new]


## Spread over the place, away from everybody and from each other.
func _places(count: int) -> PackedVector3Array:
	var area: Rect2 = _stage()["spawn"]
	var map: RID = get_world_3d().navigation_map
	var height: float = (_stage()["back"] as Vector3).y
	var places: PackedVector3Array = []
	var gap: float = Kingdom.MIN_GAP
	var far: float = Kingdom.MIN_DISTANCE
	for attempt: int in 600:
		if places.size() == count:
			return places
		if attempt % 100 == 99:
			gap *= 0.7
			far *= 0.85
		var wanted: Vector3 = Vector3(randf_range(area.position.x, area.end.x), height, randf_range(area.position.y, area.end.y))
		var spot: Vector3 = NavigationServer3D.map_get_closest_point(map, wanted)
		var is_free: bool = _flat(spot).distance_to(_flat(wanted)) <= 0.3
		for hero: GuestHero in heroes.values():
			is_free = is_free and hero.global_position.distance_to(spot) >= far
		for other: Vector3 in places:
			is_free = is_free and other.distance_to(spot) >= gap
		if is_free:
			places.append(effects.ground(spot) + Vector3.UP * 0.05)
	while places.size() < count:
		var middle: Vector3 = Vector3(area.get_center().x, height, area.get_center().y)
		places.append(effects.ground(NavigationServer3D.map_get_closest_point(map, middle)) + Vector3.UP * 0.05)
	return places

#endregion


func _on_blow_claimed(number: int, blow: PackedFloat32Array) -> void:
	var enemy: RuledEnemy = enemies.get(int(blow[0]))
	if not heroes.has(number) or not is_instance_valid(enemy) or not enemy.is_alive() \
			or heroes[number].global_position.distance_to(enemy.global_position) > LONGEST_BLOW:
		return
	var is_parried: bool = int(blow[2]) & FoeNews.PARRIED != 0
	if is_parried:
		enemy.player = heroes[number]
	enemy.endure(FoeNews.to_hit(blow), is_parried)
	if not is_parried:
		_news.append([FoeNews.Kind.STRUCK, number, blow])


## What happened goes at once; where each one is, some times in a second.
func _tell() -> void:
	for enemy: RuledEnemy in enemies.values():
		if is_instance_valid(enemy) and enemy.has_news:
			enemy.has_news = false
			_news.append(enemy.act(_time))
	if not _news.is_empty():
		for number: int in heroes:
			# He has already seen his own blow.
			net.tell_foes(number, _news.filter(func(news: Array) -> bool: return news[0] != FoeNews.Kind.STRUCK or news[1] != number))
		_news = []
	if _ticks % (Engine.physics_ticks_per_second / Net.RATE) != 0:
		return
	var places: PackedFloat32Array = []
	for enemy: RuledEnemy in enemies.values():
		if is_instance_valid(enemy) and enemy.is_alive():
			var at: Vector3 = enemy.global_position
			places.append_array([enemy.number, at.x, at.y, at.z, enemy.visual.rotation.y, enemy.health.health])
	if not places.is_empty():
		for number: int in heroes:
			net.move_foes(number, _time, places)


static func _flat(where: Vector3) -> Vector2:
	return Vector2(where.x, where.z)
