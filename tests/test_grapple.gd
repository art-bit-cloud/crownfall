extends TestCase
## The two zombies: one holds and the other one bites. How to get out of it, and how long until the next time.

const ZOMBIE: PackedScene = preload("res://scenes/enemies/zombie.tscn")

var _arena: Arena


func _open() -> void:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	Grapple.forget()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)
	_arena.player.health.setup(1000000)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	Engine.time_scale = 1.0
	_arena.queue_free()
	await tree.process_frame


func _zombie(offset: Vector3) -> Enemy:
	var enemy: Enemy = _arena.spawn_enemy(_arena.player.global_position + offset, ZOMBIE)
	enemy.health.setup(1000000)
	return enemy


func _grab(enemy: Enemy) -> void:
	for attack: AttackData in enemy.data.attacks:
		if attack.shape == AttackData.Shape.GRAB:
			enemy._attack = attack
	enemy._face(enemy._toward_player(), TAU)
	enemy._change_state(Enemy.State.ATTACK)


func _until_caught() -> bool:
	for i: int in 90:
		await wait_ticks(1)
		if _arena.player.is_caught():
			return true
	return false


func _lost_while_held() -> int:
	var before: int = _arena.player.health.health
	for i: int in 300:
		await wait_ticks(1)
		if not _arena.player.is_caught():
			break
	return before - _arena.player.health.health


func test_one_holds_and_the_other_bites() -> void:
	await _open()
	var holder: Enemy = _zombie(Vector3(0.0, 0.0, 1.4))
	var other: Enemy = _zombie(Vector3(3.0, 0.0, -4.4))
	await wait_ticks(40)
	_grab(holder)
	check(await _until_caught(), "the hands close on who stays there")
	check(other.state == Enemy.State.FEAST, "the other one is called: state %d, %.1f m" % [other.state, other.global_position.distance_to(_arena.player.global_position)])
	var place: Vector3 = _arena.player.global_position
	Input.action_press(&"move_left")
	await wait_ticks(20)
	Input.action_release(&"move_left")
	check(_arena.player.global_position.distance_to(place) < 0.3, "who is held does not walk: %.2f m, %s" % [_arena.player.global_position.distance_to(place), _arena.player.is_caught()])
	var together: int = await _lost_while_held()
	check(together > 0, "the bite hurts")
	check(not _arena.player.is_caught(), "after the bite he is free")
	check(not Grapple.is_free(_arena.player), "the pack waits until the next time")
	await _close()
	await _open()
	holder = _zombie(Vector3(0.0, 0.0, 1.4))
	await wait_ticks(40)
	_grab(holder)
	check(await _until_caught(), "alone he holds too")
	var alone: int = await _lost_while_held()
	check(alone > 0 and alone < together, "alone the bite is weaker: %d and %d" % [alone, together])
	await _close()


func test_out_of_the_hands() -> void:
	await _open()
	var holder: Enemy = _zombie(Vector3(0.0, 0.0, 1.4))
	await wait_ticks(40)
	_grab(holder)
	await wait_ticks(20)
	_arena.player.global_position += Vector3(0.0, 0.0, -4.0)
	check(not await _until_caught(), "who goes away is not held")
	await _close()


func test_a_friend_sets_him_free() -> void:
	await _open()
	var holder: Enemy = _zombie(Vector3(0.0, 0.0, 1.4))
	await wait_ticks(40)
	_grab(holder)
	check(await _until_caught(), "held")
	holder._change_state(Enemy.State.HURT)
	await wait_ticks(2)
	check(not _arena.player.is_caught(), "who is struck opens the hands")
	await _grab_dies()
	await _close()


func _grab_dies() -> void:
	Grapple.forget()
	await wait_ticks(80)
	var second: Enemy = _zombie(Vector3(0.0, 0.0, 1.4))
	await wait_ticks(40)
	_grab(second)
	if await _until_caught():
		second.queue_free()
		await wait_ticks(3)
		check(not _arena.player.is_caught(), "who goes away opens the hands")
