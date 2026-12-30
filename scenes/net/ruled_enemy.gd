class_name RuledEnemy
extends Enemy
## An enemy in the server. It thinks and walks as always, and says what it does. It touches nobody: whoever is near a blow feels it in his own
## computer, where he sees it, so that a dodge in time always counts.

var number: int = 0
## Something new to tell. See HuntHost.
var has_news: bool = false

var _clip: StringName = &""
var _has_stars: bool = false


static func make(scene: PackedScene) -> RuledEnemy:
	var body: Enemy = scene.instantiate() as Enemy
	var kind: EnemyData = body.data
	(body as Node).set_script(load("res://scenes/net/ruled_enemy.gd"))
	var enemy: RuledEnemy = (body as Node) as RuledEnemy
	enemy.data = kind
	enemy.is_announced = false
	return enemy


func way_of_standing() -> int:
	return _way


## The blow of somebody, as it was in his computer.
func endure(hit: Hit, is_parried: bool) -> void:
	if not is_alive():
		return
	if is_parried:
		if state == State.GUARD:
			_counter()
		return
	_on_hit_taken(hit)
	health.damage(hit.damage)


## What the others need to show this state. See FoeNews.ACT.
func act(time: float) -> Array:
	var news: Array = [FoeNews.Kind.ACT, number, time, state]
	match state:
		State.ATTACK:
			news.append_array([data.attacks.find(_attack), _clip, _landing if _attack.shape == AttackData.Shape.LEAP else _where_player_is()])
		State.ROLL:
			news.append_array([_roll_way, _roll_clip])
		State.HURT:
			news.append_array([_hurt_ticks, _is_dizzy, _has_stars])
		State.DOWN, State.DEAD:
			news.append(FoeNews.from_hit(number, _last_hit, false, global_position))
	return news


func _change_state(new_state: State) -> void:
	var before: State = state
	super(new_state)
	if before != State.DEAD and new_state != State.WAIT and not (new_state == State.CHASE and before == State.WAIT):
		has_news = true


func stun(ticks: int, has_stars: bool = true) -> void:
	_has_stars = has_stars
	super(ticks, has_stars)


func _blow_clip() -> StringName:
	_clip = super()
	return _clip


## Nobody holds a hero through the net yet.
func _is_ready(attack: AttackData) -> bool:
	return attack.shape != AttackData.Shape.GRAB and super(attack)


func _strike(_blow: AttackData) -> void:
	pass


func _throw(_blow: AttackData) -> void:
	if _warning != null:
		_warning.queue_free()
		_warning = null
