extends "res://tests/test_turns.gd"
## The Guerreiro turns where he stands: with a lock the feet step around, and without one only the head looks.

var _head_yaw: float = 0.0


## The pose with the look exists only while the skeleton tells it.
func _note() -> void:
	super()
	_head_yaw = _yaw_of(&"head")


func _yaw_of(bone: StringName) -> float:
	var bones: Skeleton3D = _hero.visual.skeleton()
	var at: int = bones.find_bone(bone)
	var turn: Basis = bones.get_bone_global_pose(at).basis.orthonormalized() * bones.get_bone_global_rest(at).basis.orthonormalized().inverse()
	return atan2(-(turn * Vector3.FORWARD).x, -(turn * Vector3.FORWARD).z)


func _enemy(at: Vector3) -> Enemy:
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.data = enemy.data.duplicate()
	enemy.data.temper = null
	enemy.setup(_hero, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = LongFloor.TOP + at
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(100000)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	return enemy


func test_only_the_pilot_has_it() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(not hero.turns_on_foot or hero.starts_on_foot, "%s: who looks and turns also steps" % hero.id)


func test_straight_ahead_nothing_is_changed() -> void:
	await _open()
	await wait_ticks(60)
	var before: float = _head_yaw
	var body: float = _hero.visual.rotation.y
	_slid = 0.0
	_hero.view_yaw = 1.0
	await wait_ticks(60)
	check(angle_difference(before, _head_yaw) > 0.4, "the head goes to where the camera looks: %.2f" % angle_difference(before, _head_yaw))
	check(_hero.visual.rotation.y == body and _slid < 0.05, "and the feet stay: %.3f m" % _slid)
	_hero.view_yaw = PI
	await wait_ticks(60)
	var lead: TurnLead = _hero.visual.skeleton().find_children("*", "TurnLead", false, false)[0] as TurnLead
	check(lead.look == 0.0 and absf(lead._look_head.x) < 0.02, "what is behind him he does not follow: %.3f (the head sways with the clip, %.2f)" % [lead._look_head.x, angle_difference(before, _head_yaw)])
	await _close()


func test_the_feet_slide_less_in_a_turn() -> void:
	var ways: PackedFloat32Array = []
	for on: bool in [false, true]:
		await _open(on)
		var enemy: Enemy = _enemy(Vector3(0.0, 0.05, 4.0))
		await wait_ticks(50)
		_slid = 0.0
		_hero._lock(enemy)
		await wait_ticks(24)
		check(_hero.get_facing().dot(Vector3.BACK) > 0.99, "he is turned as soon as before")
		await wait_ticks(40)
		ways.append(_slid)
		await _close()
	check(ways[1] < ways[0] * 0.3, "turning to the enemy: %.2f m, and %.2f m before" % [ways[1], ways[0]])


func test_he_goes_back_at_once_and_blows_do_not_wait() -> void:
	for command: Array in [[&"attack", Player.State.ATTACK], [&"dodge", Player.State.DODGE]]:
		await _open()
		var enemy: Enemy = _enemy(Vector3(0.0, 0.05, 4.0))
		await wait_ticks(20)
		_hero._lock(enemy)
		await wait_ticks(8)
		Input.action_press(command[0])
		await wait_ticks(2)
		check(_hero.state == command[1], "%s in the middle of it begins at once" % command[0])
		await _close()
