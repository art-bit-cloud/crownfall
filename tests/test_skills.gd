extends TestCase
## The abilities of the keys 2, 3 and 4 of the Guerreiro.

var _arena: Arena


func _open() -> Arena:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)
	return _arena


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame
	Session.reset()


func _enemy(where: Vector3, scene: PackedScene = Arena.THIEF, life: int = 100000) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	# The one that rolls out of an ability is measured in test_wits.gd.
	enemy.data = enemy.data.duplicate()
	enemy.data.temper = null
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = where
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(life)
	# Nobody is touched while it is still coming out of the ground.
	enemy.call(&"_change_state", Enemy.State.CHASE)
	return enemy


func _press(action: StringName) -> void:
	Input.action_press(action)
	await wait_ticks(1)
	Input.action_release(action)


func test_the_slam_leaves_everyone_ahead_dizzy() -> void:
	await _open()
	var near: Enemy = _enemy(Vector3(0.0, 0.05, -2.2))
	var side: Enemy = _enemy(Vector3(1.2, 0.05, -2.4))
	await _press(&"skill_2")
	await wait_ticks(60)
	check(near.state == Enemy.State.HURT and side.state == Enemy.State.HURT, "both are dizzy")
	check(_arena.player.skill_ticks[1] > 300, "the ability is waiting")
	await wait_ticks(60)
	check(near.state == Enemy.State.HURT, "still dizzy after 1.5 s")
	await wait_ticks(80)
	check(near.state != Enemy.State.HURT, "and then it is over")
	check(is_zero_approx(near.visual.rotation.z), "on its feet again")
	await _close()


func test_the_blade_holds_and_throws_the_light_ones() -> void:
	await _open()
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.2), Arena.THIEF, 130)
	var deaths: Array[int] = [0]
	enemy.died.connect(func(_who: Enemy) -> void: deaths[0] += 1)
	await _press(&"skill_3")
	await wait_ticks(45)
	check(enemy.state == Enemy.State.HELD and deaths[0] == 0, "alive on the blade")
	check(enemy.global_position.y > 0.6, "off the ground, got %.2f" % enemy.global_position.y)
	await wait_ticks(45)
	check(deaths[0] == 1, "the throw decides it, got %d" % deaths[0])
	await _close()


func test_whoever_is_on_the_blade_falls_when_the_hero_is_stopped() -> void:
	await _open()
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.2))
	await _press(&"skill_3")
	await wait_ticks(40)
	check(enemy.state == Enemy.State.HELD, "on the blade")
	_arena.player.call(&"_change_state", Player.State.KNOCKDOWN)
	check(enemy.state == Enemy.State.CHASE, "free again")
	check(enemy.collision_layer != 0, "solid again")
	await wait_ticks(60)
	check(enemy.global_position.y < 0.3, "and on the ground, got %.2f" % enemy.global_position.y)
	await _close()


func test_the_heavy_ones_take_the_blade_twice_on_the_ground() -> void:
	await _open()
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -2.6), Arena.GUARDIAN)
	var hits: Array[int] = [0]
	enemy.hurtbox.hit_taken.connect(func(_hit: Hit) -> void: hits[0] += 1)
	await _press(&"skill_3")
	for i: int in 60:
		await wait_ticks(1)
		check(enemy.state != Enemy.State.HELD, "never lifted")
	check(hits[0] == 2, "two blows, got %d" % hits[0])
	await _close()


func test_nothing_stops_the_last_ability() -> void:
	await _open()
	var player: Player = _arena.player
	var all: Array[Enemy] = []
	for i: int in 6:
		all.append(_enemy(Vector3(0.0, 0.05, -4.0) + Vector3(2.0, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 6.0), Arena.THIEF, 1000000))
	await _press(&"skill_4")
	await wait_ticks(30)
	check(player.is_invulnerable(), "nothing hurts him")
	await _press(&"dodge")
	await wait_ticks(20)
	check(player.state == Player.State.ATTACK, "he does not roll out of it")
	await wait_ticks(30)
	var hurt: int = all.filter(func(enemy: Enemy) -> bool: return enemy.health.health < 1000000).size()
	check(hurt == 6, "everyone around is hit, got %d" % hurt)
	await wait_ticks(60)
	check(player.state == Player.State.MOVE and not player.is_invulnerable(), "back to normal")
	await _close()


func test_q_e_f_and_r_are_the_abilities_and_1_is_the_potion() -> void:
	for pair: Array in [[KEY_Q, &"spin"], [KEY_E, &"skill_2"], [KEY_F, &"skill_3"], [KEY_R, &"skill_4"], [KEY_1, &"potion"]]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = pair[0]
		event.pressed = true
		check(InputMap.event_is_action(event, pair[1]), "key of %s" % pair[1])


func test_the_list_of_keys_follows_the_controls() -> void:
	var text: String = Settings.with_prompts(tr(&"HINT_KEYS"))
	check("Q, E, F e R" in text and "1: poção" in text and "WASD" in text, "got %s" % text)
	check(not "{" in text, "every action has its key, got %s" % text)
