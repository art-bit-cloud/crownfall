class_name King
extends Enemy
## Rei Migalha: one attack at a time, never interrupted. At half of the health it roars and calls help.

signal called_help

const FIRST_REST_TICKS: int = 70
const REST_TICKS: int = 60
const ANGRY_REST_TICKS: int = 42
const ROAR_TICKS: int = 90
const TURN_SPEED: float = 3.0
const FALL_TICKS: int = 60
const GONE_TICKS: int = 260
## Silence after any line, before a taunt or the shout of a strong blow.
const QUIET_TICKS: int = 420
const SLOW_SECONDS: float = 0.5

## What is written over his health. Empty for who has no name yet.
var title: StringName = &"BOSS_NAME"
var is_angry: bool = false

var _rest_ticks: int = FIRST_REST_TICKS
var _quiet_ticks: int = QUIET_TICKS
var _has_won: bool = false
var _recent: Array[AttackData] = []


func _ready() -> void:
	super()
	health.changed.connect(_on_health_changed)
	_enter()


func _enter() -> void:
	visual.play(&"roar", ROAR_TICKS)
	effects.play(&"king_roar")


func speak(moment: String) -> void:
	super(moment)
	_quiet_ticks = QUIET_TICKS


func _physics_process(delta: float) -> void:
	super(delta)
	_quiet_ticks = maxi(_quiet_ticks - 1, 0)


func _approach(delta: float) -> void:
	var offset: Vector3 = player.global_position - global_position
	offset.y = 0.0
	var distance: float = offset.length()
	if player.is_dead():
		if not _has_won:
			_has_won = true
			speak("VICTORY")
		_brake(delta, 20.0)
		visual.play(&"idle")
		return
	if has_lost_player():
		_search(delta)
		return
	var toward: Vector3 = offset / distance if distance > 0.01 else get_facing()
	_face(toward, TURN_SPEED * delta)
	_rest_ticks -= 1
	if _rest_ticks <= 0 and get_facing().angle_to(toward) < 0.6:
		var next: AttackData = _pick(distance)
		if next != null:
			_attack = next
			_recent.append(next)
			if _recent.size() > 2:
				_recent.pop_front()
			_rest_ticks = ANGRY_REST_TICKS if is_angry else REST_TICKS
			director.claim(self, next.cost)
			_change_state(State.ATTACK)
			if next.heavy and _quiet_ticks == 0:
				speak("STRONG")
			return
	if _quiet_ticks == 0 and _rest_ticks > ANGRY_REST_TICKS / 2:
		speak("TAUNT")
	if distance > data.preferred_range:
		visual.play(&"walk")
		_walk_to(player.global_position, data.speed, delta)
	else:
		visual.play(&"idle", 0, 0.2)
		_brake(delta, 24.0)


## Any attack that fits, but never the same one three times in a row.
func _pick(distance: float) -> AttackData:
	var fitting: Array[AttackData] = []
	for attack: AttackData in data.attacks:
		var repeats: bool = _recent.size() == 2 and _recent[0] == attack and _recent[1] == attack
		if distance <= attack.max_range and (is_angry or not attack.when_angry) and not repeats:
			fitting.append(attack)
	if fitting.is_empty() or not _can_see_player():
		return null
	return fitting[randi() % fitting.size()]


func _on_health_changed(now: int, maximum: int) -> void:
	if is_angry or now <= 0 or now * 2 > maximum:
		return
	is_angry = true
	hurtbox.invulnerable = true
	_change_state(State.ROAR)
	visual.play(&"roar", ROAR_TICKS)
	speak("HALF")
	effects.play(&"king_enrage")
	effects.quake(global_position, 3.0)
	called_help.emit()


func _roar_tick(delta: float) -> void:
	super(delta)
	if _state_ticks >= ROAR_TICKS:
		hurtbox.invulnerable = false
		_rest_ticks = ANGRY_REST_TICKS
		_change_state(State.CHASE)


func _on_died() -> void:
	super()
	velocity = Vector3.ZERO
	effects.slow_time(0.35, SLOW_SECONDS)


## Too heavy to be thrown: falls on its back, stays for a while and sinks.
func _dead_tick(delta: float) -> void:
	if _state_ticks < data.impact.limp_from_ticks or _ragdoll_began:
		super(delta)
		return
	if _state_ticks == data.impact.limp_from_ticks:
		_fall_limp()
		if _ragdoll_began:
			return
	var fall: float = clampf(float(_state_ticks - FALL_TICKS * 0.4) / (FALL_TICKS * 0.6), 0.0, 1.0)
	visual.rotation.x = 1.45 * fall * fall
	visual.position.y = 0.45 * fall
	if _state_ticks == FALL_TICKS:
		effects.quake(global_position - get_facing() * 1.5, 3.0)
	if _state_ticks > GONE_TICKS - 60:
		visual.position.y = 0.45 - 1.6 * float(_state_ticks - GONE_TICKS + 60) / 60.0
	if _state_ticks >= GONE_TICKS:
		queue_free()
