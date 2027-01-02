class_name Stump
extends Enemy
## Cepo: a woodcutter taken by the roots, with an arm that became a trunk. He is slow. The trunk falls on the ground and the root goes out
## ahead, in a line, after whoever thought that he was far enough.

const ROOT: StringName = &"attack_root"


func _warn() -> Node3D:
	if _attack.animation == ROOT:
		return effects.lane_warning(self, _attack.reach, RootLine.WIDTH, _attack.startup_ticks)
	return super()


func _attack_tick(delta: float) -> void:
	var attack: AttackData = _attack
	super(delta)
	if state == State.ATTACK and attack.animation == ROOT and _state_ticks == attack.startup_ticks + 2:
		var line: RootLine = RootLine.new()
		line.setup(self, attack)
		effects.add_child(line)
