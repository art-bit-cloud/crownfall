class_name GuestEnemy
extends Enemy
## An enemy whose mind is in the server. Here it is seen a moment behind the news. Its blows count here, only for the hero of this computer.
## A blow of this hero shows at once and goes to the server, which takes the life away for everybody.

signal struck(hit: Hit, is_parried: bool)

## Seconds behind the newest news.
const BEHIND: float = 0.1
const JUMP: float = 4.0
## The own place after a fall slides to the one of the server, in metres per second.
const CATCH_UP: float = 3.0
## What happens to the body does not wait for the moment that is shown: whoever struck wants to see it.
const AT_ONCE: Array[State] = [State.HURT, State.DOWN, State.DEAD, State.HELD, State.GUARD]

var number: int = 0

var _birth: Array
## [seconds of the server, place, turn]
var _moments: Array[Array] = []
var _clock: float = 0.0
var _acts: Array[Array] = []
var _place: Vector3 = Vector3.ZERO
var _gap: Vector3 = Vector3.ZERO
var _goal: Vector3 = Vector3.ZERO
var _told_clip: StringName = &""


static func make(scene: PackedScene, birth: Array) -> GuestEnemy:
	var body: Enemy = scene.instantiate() as Enemy
	var kind: EnemyData = body.data
	(body as Node).set_script(load("res://scenes/net/guest_enemy.gd"))
	var enemy: GuestEnemy = (body as Node) as GuestEnemy
	enemy.data = kind
	enemy.number = birth[1]
	enemy._birth = birth
	enemy.is_announced = birth[9]
	enemy.position = birth[4]
	enemy._place = birth[4]
	return enemy


func _ready() -> void:
	super()
	_way = _birth[3]
	visual.rotation.y = _birth[5]
	health.setup(_birth[7])
	# Only the server takes the life away.
	health.guard = func(_amount: int) -> int: return 0
	_show_health(_birth[6])
	_stand(0.0)
	if not _birth[9]:
		_change_state(State.CHASE)


func _show_health(now: int) -> void:
	if now != health.health and now > 0:
		health.health = now
		health.changed.emit(now, health.max_health)


## News of where it is.
func hear(time: float, where: Vector3, yaw: float, life: int) -> void:
	if not is_alive() or (not _moments.is_empty() and time <= float(_moments.back()[0])):
		return
	if _moments.is_empty():
		_clock = time - BEHIND
	_moments.append([time, where, yaw])
	_show_health(life)


## News of what it does. See RuledEnemy.act.
func hear_act(news: Array) -> void:
	if int(news[3]) in AT_ONCE:
		# What it was going to do before that will not happen.
		_acts.clear()
		_do(news)
	else:
		_acts.append(news)


func _do(news: Array) -> void:
	if not is_alive():
		return
	var next: State = int(news[3]) as State
	if state == State.HELD:
		collision_layer = _body_layer
		visual.rotation = Vector3(0.0, visual.rotation.y, 0.0)
	if state == State.DOWN and next not in [State.DOWN, State.DEAD]:
		_get_up()
		_gap = global_position - _place
	match next:
		State.ATTACK:
			_attack = data.attacks[news[4]] if int(news[4]) >= 0 else data.temper.counter
			_told_clip = news[5]
			_goal = news[6]
			_change_state(State.ATTACK)
		State.ROLL:
			_roll_way = news[4]
			_roll_clip = news[5]
			_change_state(State.ROLL)
		State.HURT:
			_hurt_ticks = news[4]
			effects.play_at(data.sound_hurt, global_position)
			_change_state(State.HURT)
			_is_dizzy = news[5]
			if _is_dizzy:
				visual.play(_hurt_clip(), HURT_TICKS + 6, 0.02 if _way < 0 else 0.05)
				if news[6]:
					effects.dizzy(self, data.height - 0.02, _hurt_ticks / 60.0)
		State.DOWN:
			var hit: Hit = FoeNews.to_hit(news[4])
			_last_hit = hit
			if state != State.DOWN and not knock_down(hit):
				_hurt_ticks = data.impact.broken_ticks
				_change_state(State.HURT)
		State.DEAD:
			_last_hit = FoeNews.to_hit(news[4])
			health.guard = Callable()
			health.damage(health.max_health)
		State.RISE:
			pass
		_:
			_change_state(next)


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_state_ticks += 1
	if state == State.DEAD:
		_dead_tick(delta)
		return
	_follow_news(delta)
	while not _acts.is_empty() and float(_acts[0][2]) <= _clock:
		_do(_acts.pop_front())
	match state:
		State.SPAWN:
			visual.position.y = lerpf(-data.height, 0.0, minf(float(_state_ticks) / SPAWN_TICKS, 1.0))
			if _state_ticks >= SPAWN_TICKS:
				_change_state(State.CHASE)
		State.CHASE, State.WAIT:
			if _way < 0:
				visual.play(&"walk" if Vector2(velocity.x, velocity.z).length() > 0.3 else &"idle", 0, 0.2)
			else:
				_roam()
		State.ATTACK:
			_attack_tick(delta)
		State.HURT:
			if _is_dizzy:
				_sway()
			if _state_ticks >= _hurt_ticks:
				_change_state(State.CHASE)
		State.GUARD:
			if _state_ticks >= data.temper.guard_ticks:
				_change_state(State.CHASE)
		State.ROLL:
			hurtbox.invulnerable = _state_ticks > 2 and _state_ticks <= 2 + data.temper.roll_safe_ticks
			if _state_ticks >= data.temper.roll_ticks:
				_change_state(State.CHASE)
		State.DOWN:
			global_position = effects.ground(_ragdoll.center())
			if _state_ticks > DOWN_LIMIT + 60:
				_get_up()
				_gap = global_position - _place
		State.RISE:
			if _way >= 0 and _state_ticks == RISE_TICKS[_rise_clip] - 14:
				_stand(0.23)
			if _state_ticks >= RISE_TICKS[_rise_clip]:
				_change_state(State.CHASE)


## Where the server had it at the moment that is shown now.
func _follow_news(delta: float) -> void:
	if _moments.is_empty():
		return
	var late: float = float(_moments.back()[0]) - BEHIND - _clock
	_clock = float(_moments.back()[0]) - BEHIND if absf(late) > 0.6 else _clock + delta + late * 0.05
	while _moments.size() > 2 and float(_moments[1][0]) <= _clock:
		_moments.pop_front()
	var a: Array = _moments[0]
	var b: Array = _moments[mini(1, _moments.size() - 1)]
	var share: float = clampf((_clock - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0)
	var before: Vector3 = _place
	var is_jump: bool = (a[1] as Vector3).distance_to(b[1]) > JUMP
	_place = b[1] if is_jump else (a[1] as Vector3).lerp(b[1], share)
	if state == State.DOWN:
		return
	_gap = _gap.move_toward(Vector3.ZERO, CATCH_UP * delta)
	global_position = _place + _gap
	velocity = Vector3.ZERO if is_jump else (_place - before) / delta
	if is_jump:
		reset_physics_interpolation()
	if state != State.RISE or _state_ticks > BLEND_TICKS:
		visual.rotation.y = rotate_toward(visual.rotation.y, lerp_angle(a[2], b[2], share), 14.0 * delta if state == State.RISE else TAU)


## The hero of this computer struck it.
func _on_hit_taken(hit: Hit) -> void:
	_show_hit(hit)
	struck.emit(hit, false)


func _parries(hit: Hit) -> bool:
	if not _stops(hit):
		return false
	_ring_out(hit)
	struck.emit(hit, true)
	return true


## The hero of somebody else struck it. by and own: who opened a crack and who may close it.
func show_blow(hit: Hit, by: StatusComponent, own: StatusComponent) -> void:
	if not is_alive():
		return
	_show_hit(hit)
	if by == null:
		return
	if hit.attack.breach == AttackData.BreachUse.OPENS:
		breach.open(by, Breach.next_cast())
	elif hit.attack.breach == AttackData.BreachUse.CLOSES:
		var author: StatusComponent = breach.author
		if breach.close(by, Breach.next_cast()) and author == own:
			own.rallied.emit(Breach.RALLY)


#region What the server decides

func _face(_direction: Vector3, _max_step: float) -> void:
	pass


func _move_in_attack(_blow: AttackData, _delta: float) -> void:
	pass


func _where_player_is() -> Vector3:
	return _goal


func _blow_clip() -> StringName:
	return _told_clip


## A hero takes it from the ground only in the server.
func can_be_held() -> bool:
	return false


func blind(_ticks: int, _around: Vector3) -> void:
	pass

#endregion
