class_name HunterSite
extends QuestSite
## "O inquisidor": he has no place of his own. He finds the hero on his way, wherever he is, and at a third of his life gone he leaves in wax
## and comes back later, with something new. Only the third time he stays until the end.
## First he comes with two others; then with candles that heal him; then the bell answers him, and nobody helps.

const DATA: EnemyData = preload("res://data/enemies/overseer.tres")
const CRUST: Shader = preload("res://scenes/areas/world/quest/drip.gdshader")
const MEETINGS: int = 3
const HEALTH: float = 2.1
const POWER: float = 1.1
## Ticks of walking until he finds the hero: the first time, after each escape, and when the hero was the one who left.
const FIRST: int = 60 * 14
const AGAIN: int = 60 * 40
const LEFT: int = 60 * 15
const AHEAD: float = 13.0
## No meeting with somebody else this near, nor beside a place of rest.
const CLEAR: float = 26.0
const QUIET: float = 24.0
## He hunts deep in the valley, never near the way in.
const DEEP: float = 170.0
const SHARE: float = 0.022
const TOLLS: int = 210

static var _mask: EnemyData

var world: OpenWorld
var hunter: Enemy

var _left: int = FIRST
var _is_here: bool = false


## Who he is, with a voice of his own.
static func data_of() -> EnemyData:
	if _mask == null:
		_mask = DATA.duplicate()
		_mask.voice = "INQUISITOR"
	return _mask


static func wax(body: Node3D, tall: float = 2.45) -> void:
	var crust: ShaderMaterial = ShaderMaterial.new()
	crust.shader = CRUST
	crust.set_shader_parameter(&"tall", tall)
	for piece: Node in body.find_children("*", "MeshInstance3D", true, false):
		(piece as MeshInstance3D).material_overlay = crust


func meeting() -> int:
	return mini(Session.quest.done, MEETINGS - 1)


func words() -> String:
	return "" if is_awake else tr(&"HUNTER_COMES")


func wake_at() -> float:
	return 60.0 if _is_here else -1.0


func _physics_process(delta: float) -> void:
	if _player != null and not is_awake and not is_done and not _player.is_dead() and not HitStop.is_active():
		_seek()
	super(delta)


func _seek() -> void:
	if not _player.has_controls or not _is_alone():
		return
	_left -= 1
	if _left > 0:
		return
	var spot: Vector2 = _spot()
	if not spot.is_finite():
		_left = 40
		return
	global_position = world.ground_point(spot.x, spot.y)
	_is_here = true


func _at() -> Vector2:
	var here: Vector3 = world.to_local(_player.global_position)
	return Vector2(here.x, here.z)


static func is_deep(at: Vector2) -> bool:
	return at.distance_to(OpenWorld.START) >= DEEP


func _is_alone() -> bool:
	var at: Vector2 = _at()
	if WorldFires.near(at, QUIET) >= 0 or not is_deep(at) or at.distance_to(FortPlan.AT) < 60.0 or at.distance_to(Church.AT) < 40.0:
		return false
	for one: Node in get_tree().get_nodes_in_group(&"enemies"):
		if not one is Animal and (one as Enemy).is_alive() and (one as Node3D).global_position.distance_to(_player.global_position) < CLEAR:
			return false
	return true


## In front of him, on dry and even ground.
func _spot() -> Vector2:
	var at: Vector2 = _at()
	var way: Vector3 = _player.get_facing()
	var ahead: Vector2 = Vector2(way.x, way.z).normalized() * AHEAD
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
		var spot: Vector2 = at + ahead.rotated(turn)
		if absf(spot.x) > 232.0 or spot.y < 500.0 or spot.y > 1010.0 or absf(world.height(spot.x, spot.y) - world.height(at.x, at.y)) > 2.4:
			continue
		var ground: Vector3 = world.ground_point(spot.x, spot.y)
		if world.life.water_at(spot) > 0.05:
			continue
		var ball: SphereShape3D = SphereShape3D.new()
		ball.radius = 1.3
		var ask: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		ask.shape = ball
		ask.collision_mask = 1
		ask.transform.origin = ground + Vector3.UP * 3.0
		if get_world_3d().direct_space_state.intersect_shape(ask, 1).is_empty():
			return spot
	return Vector2.INF


func _wake() -> void:
	var turn: int = meeting()
	chime(&"bell", global_position + Vector3.UP * 2.0, 0.72, 4.0)
	effects.arrival(global_position, 2.4, AMBER)
	hunter = Arena.OVERSEER.instantiate()
	hunter.data = data_of()
	var wave: int = _arena.wave
	hunter.setup(_player, _arena.director, effects, HEALTH * Arena.wave_health(wave) * WorldLevel.health(), POWER * Arena.wave_damage(wave) * WorldLevel.harm())
	_arena.take_in(hunter, global_position + Vector3.UP * 0.05)
	wax(hunter.visual)
	foes.append(hunter)
	# what he lost the last time does not come back
	var most: int = hunter.health.max_health
	hunter.health.health = ceili(most * float(MEETINGS - turn) / MEETINGS)
	hunter.health.least = floori(most * float(MEETINGS - turn - 1) / MEETINGS)
	hunter.health.held.connect(_leave, CONNECT_ONE_SHOT)
	_hud.show_boss(hunter, &"INQUISITOR_NAME")
	hunter.health.changed.emit(hunter.health.health, most)
	match turn:
		0:
			call_foes([Arena.THIEF, Arena.THIEF])
		1:
			_light_candles(3, 7.0)


func _go_on() -> void:
	if meeting() == 1:
		_heal(hunter, SHARE)
	elif meeting() == 2 and _ticks >= 120 and _ticks % TOLLS == 0 and is_instance_valid(hunter) and hunter.is_alive():
		chime(&"bell", hunter.global_position + Vector3.UP * 2.0, 1.0, 2.0)
		hand(_player.global_position + _player.velocity * 0.25, HAND_DAMAGE, HAND_WAIT)
	if not is_instance_valid(hunter) or not hunter.is_alive():
		if Session.quest.done >= MEETINGS - 1:
			for foe: Variant in foes:
				if is_instance_valid(foe) and (foe as Enemy).is_alive():
					(foe as Enemy).perish()
			_finish()
		else:
			# nobody takes him down before his time, but if it ever happens the hunt goes on
			_leave()


## The life of this meeting is over: wax where he stood, and he is gone.
func _leave() -> void:
	if not is_awake:
		return
	# the blow that did it ends first
	_go_away.call_deferred()


func _go_away() -> void:
	if not is_awake:
		return
	Session.note_quest(&"inquisitor")
	Session.save_now()
	var where: Vector3 = hunter.global_position if is_instance_valid(hunter) else global_position
	_arena.enemy_spoke.emit("INQUISITOR", StringName("SAY_INQUISITOR_LEAVES_%d" % Session.quest.done))
	effects.arrival(where, 2.2, AMBER)
	effects.quake(where, 1.8, &"brute_slam", AMBER)
	chime(&"wax", where, 0.8, 3.0)
	for foe: Variant in foes + candles:
		if is_instance_valid(foe) and foe != hunter and (foe as Enemy).is_alive():
			(foe as Enemy).perish()
	foes.assign([hunter] if is_instance_valid(hunter) else [])
	candles.clear()
	for i: int in 3:
		_arena.drop(Pickup.Kind.GOLD, where + Vector3(0.9, 0.1, 0.0).rotated(Vector3.UP, TAU * i / 3.0), WorldLevel.gold(12))
	rest()
	_left = AGAIN
	_hud.say_text(tr(&"HUNTER_LEFT"), 3.5)


func rest() -> void:
	super()
	hunter = null
	_is_here = false
	_left = LEFT
