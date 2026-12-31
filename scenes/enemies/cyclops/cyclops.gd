class_name Cyclops
extends Enemy
## Ciclope: a giant who strikes slow and wide. From afar he tears a stone from the ground and throws it where his only eye was looking.

const ROCK: StringName = &"attack_rock"
## Share of the warning in which the hands reach the ground, and in which the mark stops following who he looks at.
const TEARS_AT: float = 0.19
const AIMS_UNTIL: float = 0.72
## How well he guesses where who flies will be: 1 is exactly there.
const GUESS: Vector2 = Vector2(0.45, 1.25)

var _boulder: Boulder


func _attack_tick(delta: float) -> void:
	if _attack.animation == ROCK and _state_ticks <= _attack.startup_ticks:
		if _state_ticks <= _attack.startup_ticks * AIMS_UNTIL:
			_landing = _mark()
			if _warning != null:
				_warning.global_position = _landing + Vector3.UP * 0.06
		if _state_ticks == roundi(_attack.startup_ticks * TEARS_AT):
			_boulder = Boulder.new(self, _attack)
			effects.add_child(_boulder)
	super(delta)


## He fights somebody who is in the air now.
func _aims_up() -> bool:
	return has_rival() and rival is Dragon and (rival as Dragon).is_flying()


func _mark() -> Vector3:
	var offset: Vector3 = _where_player_is() - global_position
	offset.y = 0.0
	return effects.ground(global_position + offset.limit_length(_attack.reach) + Vector3.UP * (0.0 if _aims_up() else _where_player_is().y - global_position.y))


func _warn() -> Node3D:
	if _attack.animation != ROCK:
		return super()
	_landing = _mark()
	return effects.spot_warning(_landing, _attack.radius, _attack.startup_ticks)


func _throw(attack: AttackData) -> void:
	if _warning != null:
		# it goes when the stone falls
		var mark: Node3D = _warning
		_warning = null
		mark.create_tween().tween_callback(mark.queue_free).set_delay(global_position.distance_to(_landing) / Boulder.SPEED / 60.0)
	if is_instance_valid(_boulder):
		effects.play_at(&"swing_heavy", global_position, 0.6)
		# at who flies he throws up, and brings it down
		_boulder.is_high = _aims_up()
		var goal: Vector3 = _landing
		if _boulder.is_high:
			var flight: float = _boulder.global_position.distance_to(rival.global_position) / Boulder.SPEED
			goal = (rival as Dragon).ahead_of(flight * randf_range(GUESS.x, GUESS.y)) + Vector3.UP * 0.6
		_boulder.throw(goal, roundi(attack.damage * damage_mult), roundi(attack.damage * rival_harm), side)
	_boulder = null
