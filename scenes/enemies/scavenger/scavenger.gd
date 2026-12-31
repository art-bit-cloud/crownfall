class_name Scavenger
extends Enemy
## Carniceiro: eats who fell in the fights. When the hero comes near he snatches gold from him and runs, and whoever catches him gets twice as much.
## He strikes only when there is nothing to steal. A roll makes him miss.

signal stole(amount: int)
## He got away with this much.
signal escaped(amount: int)

enum Mood { EAT, COME, SNATCH, RUN, FIGHT }

const SEES: float = 11.0
const HAND: float = 1.5
const SNATCH_SPEED: float = 8.4
## The hero runs 6 m in a second.
const RUN_SPEED: float = 5.3
const TIRED_SPEED: float = 3.6
## He runs this long, then looks back for a moment.
const RUN_TICKS: int = 200
const TIRED_TICKS: int = 55
const GIVES_UP: int = 60 * 26
const SAFE: float = 46.0
const SNATCH_LIMIT: int = 240
const COME_LIMIT: int = 60 * 14
## Of the gold of the hero.
const SHARE: float = 0.15
const LEAST: int = 8
const MOST: int = 80
const PAYS: int = 2
## What he has when he took nothing.
const OWN_GOLD: int = 12
const SINKS: int = 40

var mood: Mood = Mood.EAT
var loot: int = 0

var _toward: Vector3 = Vector3.FORWARD
var _goal: Vector3 = Vector3.INF
var _mood_ticks: int = 0
var _run_ticks: int = 0
var _swerve: float = 0.0
var _sinking: int = 0


func _ready() -> void:
	is_announced = false
	super()
	visual.position.y = 0.0
	_change_state(State.CHASE)
	died.connect(func(_me: Enemy) -> void: _leave_gold())


## How much he can take from a purse.
static func bite_of(gold: int) -> int:
	return mini(clampi(roundi(gold * SHARE), LEAST, MOST), gold)


func is_busy() -> bool:
	return mood == Mood.SNATCH or mood == Mood.RUN


func eat(toward: Vector3) -> void:
	_set_mood(Mood.EAT)
	_toward = toward


## After a fight: goes to where the bodies are.
func come(where: Vector3) -> void:
	_set_mood(Mood.COME)
	_goal = where


func _set_mood(next: Mood) -> void:
	mood = next
	_mood_ticks = 0


func can_be_held() -> bool:
	return false


func _on_hit_taken(hit: Hit) -> void:
	super(hit)
	if is_alive() and (mood == Mood.EAT or mood == Mood.COME):
		_wake()


func _wake() -> void:
	effects.play_at(data.sound_windup, global_position, 1.25)
	_set_mood(Mood.SNATCH if Session.gold > 0 else Mood.FIGHT)


func _approach(delta: float) -> void:
	_mood_ticks += 1
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	var far: float = offset.length()
	match mood:
		Mood.EAT:
			_brake(delta, 20.0)
			_face(_toward, 6.0 * delta)
			_bow(0.62 + sin(_mood_ticks * 0.13) * 0.10, delta)
			visual.play(&"idle", 0, 0.2, 1.6)
			if far < SEES and not player.is_dead() and not has_lost_player() and _can_see_player():
				_wake()
			return
		Mood.COME:
			_go(_goal, data.speed, delta)
			if (far < SEES or _flat(_goal - global_position).length() < 1.2 or _mood_ticks > COME_LIMIT) and not player.is_dead():
				_wake()
		Mood.SNATCH:
			_go(player.global_position, SNATCH_SPEED, delta)
			if far < HAND:
				_snatch()
			elif _mood_ticks > SNATCH_LIMIT or player.is_dead():
				_flee()
		Mood.RUN:
			_run(offset, far, delta)
		Mood.FIGHT:
			_bow(0.0, delta)
			super(delta)
			return
	_bow(0.22, delta)


func _snatch() -> void:
	# who rolls keeps the purse
	if not player.is_invulnerable():
		loot = bite_of(Session.gold)
		if loot > 0:
			Session.add_gold(-loot)
			effects.coin_burst(player.global_position + Vector3.UP, Color(1.0, 0.8, 0.3), 14)
			effects.play_at(&"coin_pile", player.global_position)
			stole.emit(loot)
	_flee()


func _flee() -> void:
	_set_mood(Mood.RUN)
	_run_ticks = 0
	_swerve = randf_range(-0.5, 0.5)


func _run(offset: Vector3, far: float, delta: float) -> void:
	if _sinking > 0:
		_sink()
		return
	if far > SAFE or _mood_ticks > GIVES_UP:
		_sinking = 1
		return
	_run_ticks = (_run_ticks + 1) % (RUN_TICKS + TIRED_TICKS)
	if is_on_wall():
		_swerve = wrapf(_swerve + _strafe * 2.6 * delta, -PI, PI)
	else:
		_swerve = move_toward(_swerve, sin(_mood_ticks * 0.021) * 0.55, 0.6 * delta)
	var away: Vector3 = -offset / far if far > 0.1 else get_facing()
	_go(global_position + away.rotated(Vector3.UP, _swerve) * 7.0, RUN_SPEED if _run_ticks < RUN_TICKS else TIRED_SPEED, delta)
	if loot > 0 and _mood_ticks % 24 == 0:
		effects.coin_burst(global_position + Vector3.UP * 0.9, Color(1.0, 0.8, 0.3), 2)


## Into the ground, with what he took.
func _sink() -> void:
	velocity = Vector3(0.0, velocity.y, 0.0)
	if _sinking == 1:
		effects.unearth(global_position, 0.8)
		effects.play_at(&"enemy_spawn", global_position)
		hurtbox.invulnerable = true
	_sinking += 1
	visual.position.y = -data.height * _sinking / SINKS
	if _sinking >= SINKS:
		escaped.emit(loot)
		remove_from_group(&"enemies")
		queue_free()


func _leave_gold() -> void:
	var gold: int = loot * PAYS if loot > 0 else OWN_GOLD
	loot = 0
	var arena: Arena = effects.get_parent() as Arena
	if arena == null:
		return
	var piles: int = clampi(gold / 6, 1, 10)
	for i: int in piles:
		arena.drop(Pickup.Kind.GOLD, effects.ground(global_position), gold / piles + (1 if i < gold % piles else 0))


func _go(goal: Vector3, speed: float, delta: float) -> void:
	_walk_to(goal, speed, delta)
	var ground: Vector3 = _flat(velocity)
	if ground.length() > 0.3:
		_face(ground.normalized(), 9.0 * delta)
	visual.play(&"walk" if ground.length() > 0.3 else &"idle", 0, 0.15, clampf(ground.length() / data.clip_walk_speed, 0.6, 1.9))


## Bent over what he eats, and low when he runs.
func _bow(angle: float, delta: float) -> void:
	visual.rotation.x = lerp_angle(visual.rotation.x, -angle, minf(6.0 * delta, 1.0))


static func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)
