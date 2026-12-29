class_name EnemyWits
extends RefCounted
## What an enemy notices and decides: when to raise the guard, when to roll and when to punish. Enemy does it.
## The bosses can use it too: give a Temper to their EnemyData.

enum Answer { NOTHING, GUARD, ROLL }

## The whole pack shares these waits, so that they answer one at a time.
const PACK_GUARD_WAIT: int = 70
const PACK_ROLL_WAIT: int = 14
## The blows in a row are forgotten after this long.
const MEMORY_TICKS: int = 150
const PUNISH_TICKS: int = 110
const NEAR: float = 3.4
const ROLL_MARGIN: float = 1.2

static var _guard_wait_until: int = 0
static var _roll_wait_until: int = 0

var temper: Temper
var enemy: Enemy
var is_punishing: bool:
	get:
		return _punish_ticks > 0

var _blows: int = 0
var _memory: int = 0
var _guard_wait: int = 0
var _roll_wait: int = 0
var _punish_ticks: int = 0
var _seen: int = -1
var _was_drinking: bool = false
var _was_down: bool = false
var _next: Answer = Answer.NOTHING
var _next_in: int = 0


func _init(p_enemy: Enemy, p_temper: Temper) -> void:
	enemy = p_enemy
	temper = p_temper


## Once in a tick. What it says has already waited for the time of reaction.
func think() -> Answer:
	_guard_wait = maxi(_guard_wait - 1, 0)
	_roll_wait = maxi(_roll_wait - 1, 0)
	_punish_ticks = maxi(_punish_ticks - 1, 0)
	_memory = maxi(_memory - 1, 0)
	if _memory == 0:
		_blows = 0
	_watch()
	if _next == Answer.NOTHING:
		return Answer.NOTHING
	_next_in -= 1
	if _next_in > 0:
		return Answer.NOTHING
	var answer: Answer = _next
	_next = Answer.NOTHING
	return answer


func _watch() -> void:
	var player: Player = enemy.player
	var offset: Vector3 = player.global_position - enemy.global_position
	offset.y = 0.0
	var distance: float = offset.length()
	var is_down: bool = player.state == Player.State.KNOCKDOWN
	var is_drinking: bool = player.potion_ticks > Player.POTION_COOLDOWN - 30
	if ((is_down and not _was_down) or (is_drinking and not _was_drinking)) and randf() < temper.punish_chance:
		_punish_ticks = PUNISH_TICKS
	_was_down = is_down
	_was_drinking = is_drinking
	var blow: int = player.blow_count
	if blow == _seen:
		return
	var is_first: bool = _seen < 0
	_seen = blow
	var attack: AttackData = player.current_attack()
	if is_first or attack == null:
		return
	if player.is_using_skill():
		var reach: float = maxf(attack.radius + attack.travel + attack.aim_range, 2.0) + ROLL_MARGIN
		if _roll_wait == 0 and _pack_ticks() >= _roll_wait_until and distance < reach and randf() < temper.roll_chance:
			_plan(Answer.ROLL)
	elif distance < NEAR and _is_for_me(offset) and randf() < temper.parry_ready_chance:
		_plan_guard()


func _is_for_me(offset: Vector3) -> bool:
	return enemy.player.get_facing().dot(-offset.normalized()) > 0.5


## A common blow landed. True when it is tired of it and raises the guard at once.
func learns(hit: Hit) -> bool:
	if hit.skill:
		_blows = 0
		return false
	_blows += 1
	_memory = MEMORY_TICKS
	return _blows >= temper.parry_after and _can_guard() and randf() < temper.parry_chance


func _can_guard() -> bool:
	return temper.guard_ticks > 0 and _guard_wait == 0 and _pack_ticks() >= _guard_wait_until


func _plan_guard() -> void:
	if _can_guard():
		_plan(Answer.GUARD)


func _plan(answer: Answer) -> void:
	_next = answer
	_next_in = (temper.roll_reaction if answer == Answer.ROLL else temper.reaction_ticks) + randi_range(-1, 3)


func guarded() -> void:
	_blows = 0
	_guard_wait = temper.parry_cooldown
	_guard_wait_until = _pack_ticks() + PACK_GUARD_WAIT


func rolled() -> void:
	_roll_wait = temper.roll_cooldown
	_roll_wait_until = _pack_ticks() + PACK_ROLL_WAIT


func calm() -> void:
	_punish_ticks = 0
	_next = Answer.NOTHING


func _pack_ticks() -> int:
	return Engine.get_physics_frames()
