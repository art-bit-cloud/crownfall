class_name Battles
extends Node3D
## Battles that happen by themselves in the open world, one at a time: two sides that hate each other, and the hero who helps one of them,
## waits for the winner or walks away. Far from him a battle is only numbers (BattleSum); near, it has bodies.

## The mages won, and one of them stays because he has something to ask. Whoever listens lets him go.
signal helped(mage: SmokeMage)
signal body_fell(body: Enemy)
## One side won, and the hero had struck somebody.
signal won_with_hero

enum State { NONE, FAR, AWAKE, OVER }

## Glades without a trunk within some 9 m, flat, and away from the packs, the fire and the herds.
const PLACES: PackedVector2Array = [Vector2(-50.0, 530.0), Vector2(62.0, 530.0), Vector2(-2.0, 562.0), Vector2(62.0, 626.0),
	Vector2(-70.0, 622.0), Vector2(-34.0, 694.0), Vector2(86.0, 826.0), Vector2(74.0, 898.0)]
const FIRST: Vector2 = Vector2(40.0, 70.0)
const PAUSE: Vector2 = Vector2(150.0, 260.0)
## A battle that the hero never came to ends after this long.
const PATIENCE: float = 240.0
const NEAREST: float = 100.0
const FARTHEST: float = 260.0
const COMES: float = 92.0
const GOES: float = 122.0
const APART: float = 5.0
## How far the hero has to be to be of no interest, and how long a blow of his is remembered, in ticks.
const NOTICES: float = 9.0
const GRUDGE_TICKS: int = 300
## No more than this many leave their fight for him.
const MOST_ON_HERO: int = 2
## One fighter thinks again about whom to fight in each of these ticks.
const THINK_TICKS: int = 6
## Share of the experience of the fallen that the mages give.
const THANKS: float = 0.5
const REHEARSAL: float = 0.6
## What a blow does to another fighter, for each kind: the Minotaur is alone against many.
const HARM: Dictionary[PackedScene, float] = {Arena.MINOTAUR: 0.42, Arena.ZOMBIE: 0.13, Arena.THIEF: 0.2, Arena.CYCLOPS: 0.5, Arena.MAGE: 0.45, Arena.DRAGON: 0.5}
## Who is on each side, and what evens the fight: the share of the blows of the first side.
const SIDES: Array[Array] = [
	[[Arena.MINOTAUR, Arena.MINOTAUR], [Arena.THIEF, Arena.THIEF, Arena.THIEF, Arena.ZOMBIE, Arena.ZOMBIE], 1.0],
	[[Arena.MINOTAUR], [Arena.THIEF, Arena.THIEF, Arena.THIEF], 1.3],
	[[Arena.ZOMBIE, Arena.ZOMBIE, Arena.ZOMBIE], [Arena.THIEF, Arena.THIEF, Arena.THIEF], 0.87],
	[[Arena.CYCLOPS], [Arena.MAGE, Arena.MAGE, Arena.MAGE], 2.0],
	[[Arena.MAGE, Arena.MAGE, Arena.MAGE], [Arena.MINOTAUR, Arena.MINOTAUR, Arena.ZOMBIE], 1.2],
	[[Arena.CYCLOPS], [Arena.MINOTAUR, Arena.MINOTAUR], 0.68],
	[[Arena.DRAGON], [Arena.MAGE, Arena.MAGE, Arena.MAGE], 3.1],
	[[Arena.DRAGON], [Arena.CYCLOPS], 1.85],
]
## Nobody knows who wins: each time the first side is a little stronger or weaker.
const LUCK: Vector2 = Vector2(0.78, 1.28)
const NOISES: Array[StringName] = [&"brute_slam", &"brute_swing", &"brute_hurt", &"brute_windup"]
const NOISE_REACH: float = 190.0

## Places that are kept for something else.
var reserved: Array[Vector2] = []
## The same for something of the story: x and z of its middle, and how far it reaches.
var story: Vector3 = Vector3.ZERO
## No battle this near to a place: x, z and how far. Zero turns it off.
var quiet: Vector3 = Vector3.ZERO
## No new battle comes.
var is_off: bool = false
## This one was asked for: it waits for the hero as it is, for as long as he takes.
var is_awaited: bool = false
var state: State = State.NONE
var sum: BattleSum
var place: Vector2 = Vector2.INF
## The bodies, in the same order as sum.fighters. Null for who has none.
var bodies: Array[Enemy] = []

var _world: OpenWorld
var _player: Player
var _arena: Arena
var _map: MiniMap
var _luck: float = 1.0
var _wait: float = randf_range(FIRST.x, FIRST.y)
var _left: float = 0.0
var _second: float = 0.0
var _ticks: int = 0
var _to_come: Array[int] = []
var _grudges: Dictionary[Enemy, int] = {}
## Whose turns are of the battle only, seen or not: they never take the turns of who attacks the hero.
var _turns: Array[EncounterDirector] = []
var _noise: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
var _noise_wait: float = 0.0
## The hero struck somebody who fought his friends.
var _hero_helped: bool = false
var _farewell: MageFarewell


func begin(world: OpenWorld, player: Player, arena: Arena, map: MiniMap) -> void:
	_world = world
	_player = player
	_arena = arena
	_map = map
	for i: int in 2:
		var director: EncounterDirector = EncounterDirector.new()
		add_child(director)
		_turns.append(director)
	_noise.bus = &"SFX"
	_noise.max_distance = NOISE_REACH
	_noise.unit_size = 26.0
	_noise.attenuation_filter_cutoff_hz = 2400.0
	add_child(_noise)
	_rehearse()
	if OS.get_cmdline_user_args().has("--batalha") or OS.get_cmdline_user_args().has("--dragao") or _wants_mages():
		_wait = 1.0


## Usage: Crownfall.exe -- --mundo --magos, or the build with the feature "mages_test".
static func _wants_mages() -> bool:
	return OS.has_feature("mages_test") or OS.get_cmdline_user_args().has("--magos")


## The first body of each kind stops the picture for some 0.4 s. So one of each comes at the start, under the ground, and goes away.
func _rehearse() -> void:
	var ahead: Vector3 = _player.global_position + _player.get_facing() * 7.0 + Vector3.DOWN * 7.0
	for scene: PackedScene in HARM:
		var body: Enemy = scene.instantiate()
		body.setup(_player, _arena.director, _arena.effects, 1.0, 1.0)
		body.is_announced = false
		body.process_mode = Node.PROCESS_MODE_DISABLED
		body.position = to_local(ahead)
		add_child(body)
		body.remove_from_group(&"enemies")
		_known[scene] = body.data
		get_tree().create_timer(REHEARSAL).timeout.connect(body.queue_free)


func _physics_process(delta: float) -> void:
	if _player == null or HitStop.is_active():
		return
	_ticks += 1
	var here: Vector3 = _world.to_local(_player.global_position)
	var distance: float = Vector2(here.x, here.z).distance_to(place) if state != State.NONE else INF
	match state:
		State.NONE:
			_wait -= 0.0 if is_off else delta
			if _wait <= 0.0 and not is_off:
				var next: Vector2 = pick_place(Vector2(here.x, here.z))
				if next == Vector2.INF:
					_wait = 10.0
				else:
					start(next, _pick_sides())
		State.FAR:
			if not is_awaited:
				_left -= delta
				_second += delta
			if _second >= 1.0:
				_second -= 1.0
				sum.pass_time(1.0)
			_make_noise(delta, distance)
			if _left <= 0.0:
				finish()
			elif distance < COMES and _has_ground():
				wake()
		State.AWAKE:
			_fight()
			if distance > GOES:
				rest()
		State.OVER:
			_fight()
			if distance > GOES or not bodies.any(_lives):
				finish()


## With "-- --mundo --dragao" the dragon is in all of them.
static func pick_sides(only_dragon: bool) -> Array:
	return SIDES.filter(func(sides: Array) -> bool: return not only_dragon or sides[0].has(Arena.DRAGON)).pick_random()


## A place that is not too near and not too far, and never the last one again.
func pick_place(hero: Vector2) -> Vector2:
	var fit: Array[Vector2] = []
	for spot: Vector2 in PLACES:
		var far: float = spot.distance_to(hero)
		if spot != place and not reserved.has(spot) and spot.distance_to(Vector2(quiet.x, quiet.y)) >= quiet.z and spot.distance_to(Vector2(story.x, story.y)) >= story.z and far > NEAREST and far < FARTHEST:
			fit.append(spot)
	return Vector2.INF if fit.is_empty() else fit.pick_random()


## Until the mages have asked for help, they are in every other battle, or somebody might never meet them.
func _pick_sides() -> Array:
	var is_unknown: bool = Session.errand.part == MageErrand.Part.NONE or Session.errand.part == MageErrand.Part.OFFERED
	if OS.get_cmdline_user_args().has("--dragao"):
		return pick_sides(true)
	if _wants_mages() or (is_unknown and randf() < 0.5):
		return SIDES.filter(func(sides: Array) -> bool: return sides[0].has(Arena.MAGE) or sides[1].has(Arena.MAGE)).pick_random()
	return pick_sides(false)


func start(where: Vector2, sides: Array, awaited: bool = false) -> void:
	is_awaited = awaited
	place = where
	_luck = float(sides[2]) * randf_range(LUCK.x, LUCK.y)
	sum = BattleSum.new()
	for i: int in 2:
		for scene: PackedScene in sides[i]:
			var kind: EnemyData = _data_of(scene)
			sum.fighters.append(BattleSum.Fighter.new(scene, i + 1, kind.max_health, kind.attacks[0].damage * _harm(scene, i + 1)))
	bodies.assign(sum.fighters.map(func(_one: BattleSum.Fighter) -> Enemy: return null))
	_left = PATIENCE
	_hero_helped = false
	state = State.FAR
	_map.add_mark(place, &"MAP_BATTLE", MiniMap.Kind.BATTLE)


func _harm(scene: PackedScene, side: int) -> float:
	return HARM.get(scene, 0.3) * (_luck if side == 1 else 1.0)


## Everybody gets a body, one in each tick, so that the picture never stops.
func wake() -> void:
	state = State.AWAKE
	_to_come.clear()
	for i: int in sum.fighters.size():
		if sum.fighters[i].life > 0.0:
			_to_come.append(i)


## Back to numbers, each one with the life it had.
func rest() -> void:
	_remember()
	_send_away()
	state = State.FAR
	_left = PATIENCE


func finish() -> void:
	_send_away()
	if state != State.NONE:
		_map.drop_mark(place)
	state = State.NONE
	is_awaited = false
	_wait = randf_range(PAUSE.x, PAUSE.y)


## As when the hero falls: the battle goes on without him.
func gather() -> void:
	if state == State.AWAKE:
		rest()
	elif state == State.OVER:
		finish()


func alive() -> int:
	return bodies.filter(_lives).size()


static func _lives(one: Variant) -> bool:
	return is_instance_valid(one) and (one as Enemy).is_alive()


## Reads the numbers of a kind once.
static var _known: Dictionary[PackedScene, EnemyData] = {}
static func _data_of(scene: PackedScene) -> EnemyData:
	if not _known.has(scene):
		var one: Enemy = scene.instantiate()
		_known[scene] = one.data
		one.free()
	return _known[scene]


## The ground and the ways of a place come with its piece.
func _has_ground() -> bool:
	for key: Vector2i in _world.pieces:
		if OpenWorld.rect_of(key).has_point(place):
			return true
	return false


func _bring_next() -> void:
	var index: int = _to_come[0]
	var one: BattleSum.Fighter = sum.fighters[index]
	var friends: Array[BattleSum.Fighter] = sum.alive(one.side)
	var row: float = friends.find(one) - (friends.size() - 1) * 0.5
	var at: Vector2 = place + Vector2(APART * 0.5 * (1.0 if one.side == 1 else -1.0), row * 2.6)
	var body: Enemy = _arena.spawn_enemy(_arena.to_local(_world.ground_point(at.x, at.y)) + Vector3.UP * 0.05, one.scene,
			WorldLevel.health(), WorldLevel.harm(), false)
	if body == null:
		return
	_to_come.pop_front()
	# they were fighting before the hero came: nobody climbs out of the ground
	body._change_state(Enemy.State.CHASE)
	body.side = one.side
	if body is SmokeMage:
		(body as SmokeMage).befriend()
	# all of them have more life as the contracts go on: the battle lasts the same
	body.rival_harm = _harm(one.scene, one.side) * WorldLevel.health()
	body.health.health = maxi(roundi(body.health.max_health * one.life), 1)
	body.visual.rotation.y = ViewMath.facing_yaw(Vector3(-signf(at.x - place.x), 0.0, 0.0))
	body.hurtbox.hit_taken.connect(_on_hit.bind(body))
	body.died.connect(body_fell.emit)
	if body is Dragon:
		(body as Dragon).middle = _world.ground_point(place.x, place.y)
	bodies[index] = body


func _on_hit(hit: Hit, body: Enemy) -> void:
	if hit.source == null:
		_grudges[body] = _ticks + GRUDGE_TICKS
		_hero_helped = true
		_choose_for(body)


func _fight() -> void:
	if not _to_come.is_empty():
		_bring_next()
	var living: Array[Enemy] = []
	for body: Variant in bodies:
		if _lives(body):
			living.append(body)
	if living.is_empty():
		return
	for body: Enemy in living:
		if not body.has_rival() and body.rival != null:
			_choose_for(body)
	if _ticks % THINK_TICKS == 0:
		_choose_for(living[(_ticks / THINK_TICKS) % living.size()])
	if state == State.AWAKE and _to_come.is_empty():
		var first: int = living[0].side
		if living.all(func(one: Enemy) -> bool: return one.side == first):
			state = State.OVER
			_map.drop_mark(place)
			if _hero_helped:
				won_with_hero.emit()
			if living[0].is_friend():
				_say_farewell(living)


## The nearest one of the other side whom few others fight. The hero, when he hurt it or stands beside it with nobody else to fight.
func _choose_for(body: Enemy) -> void:
	if _farewell != null or not _lives(body) or body.state not in [Enemy.State.CHASE, Enemy.State.WAIT, Enemy.State.HURT]:
		return
	var is_angry: bool = _grudges.get(body, 0) > _ticks and not _player.is_dead()
	var others_on_hero: int = bodies.filter(func(one: Variant) -> bool: return one != body and _lives(one) and (one as Enemy).rival == null and not (one as Enemy).stays).size()
	var best: Enemy = null
	if not is_angry or others_on_hero >= MOST_ON_HERO:
		var least: float = INF
		for other: Variant in bodies:
			if not _lives(other) or (other as Enemy).side == body.side:
				continue
			var far: float = (other as Enemy).global_position.distance_to(body.global_position)
			for friend: Variant in bodies:
				if friend != body and _lives(friend) and (friend as Enemy).rival == other:
					far += 2.5
			if other == body.rival:
				far -= 1.5
			if far < least:
				least = far
				best = other
	if best != null:
		body.stays = false
		body.fight(best, _turns[body.side - 1])
		return
	body.fight(null, _arena.director)
	body.stays = body.is_friend() or not is_angry and body.global_position.distance_to(_player.global_position) > NOTICES


## The mages thank who helped them, with a part of what the fallen were worth, and are gone. Nobody is thanked for watching.
func _say_farewell(living: Array[Enemy]) -> void:
	var worth: float = 0.0
	for one: BattleSum.Fighter in sum.fighters:
		if one.side != living[0].side:
			worth += _data_of(one.scene).xp
	_farewell = MageFarewell.new()
	_farewell.mages.assign(living)
	_farewell.player = _player
	_farewell.effects = _arena.effects
	_farewell.gift = roundi(worth * THANKS) if _hero_helped else 0
	_farewell.asks = _hero_helped and (Session.errand.part == MageErrand.Part.NONE or Session.errand.part == MageErrand.Part.OFFERED)
	_farewell.stays.connect(helped.emit)
	add_child(_farewell)


func _remember() -> void:
	for i: int in bodies.size():
		if _to_come.has(i):
			continue
		sum.fighters[i].life = float(bodies[i].health.health) / bodies[i].health.max_health if _lives(bodies[i]) else 0.0


func _send_away() -> void:
	if _farewell != null:
		_farewell.queue_free()
		_farewell = null
	_to_come.clear()
	_grudges.clear()
	for i: int in bodies.size():
		if _lives(bodies[i]):
			bodies[i].remove_from_group(&"enemies")
			bodies[i].remove_from_group(&"friends")
			bodies[i].queue_free()
		bodies[i] = null


## Heard from farther than the voices of the fights near the hero.
func _make_noise(delta: float, distance: float) -> void:
	_noise_wait -= delta
	if _noise_wait > 0.0 or distance > NOISE_REACH:
		return
	_noise_wait = randf_range(1.4, 3.6)
	var takes: Array = SoundBank.EFFECTS[NOISES.pick_random()]
	_noise.stream = takes.pick_random()[0]
	_noise.pitch_scale = randf_range(0.8, 1.0)
	_noise.global_position = _world.ground_point(place.x, place.y) + Vector3.UP * 2.0
	_noise.play()
