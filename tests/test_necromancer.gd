extends TestCase
## The abilities of the Necromante that go on by themselves (scenes/player/necro) and his dodge.

var _arena: Arena


func _open() -> Arena:
	Session.reset()
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	_arena.player.become(Session.CLASSES.filter(func(hero: HeroClass) -> bool: return hero.id == &"necromancer")[0])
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


func _soldiers() -> Array[Node]:
	return tree.get_nodes_in_group(&"cortege")


func test_the_dead_rise_fight_and_burst_when_called_again() -> void:
	await _open()
	var enemy: Enemy = _enemy(Vector3(0.0, 0.05, -5.0))
	await _press(&"skill_2")
	await wait_ticks(40)
	check(_soldiers().size() == 3, "three dead, got %d" % _soldiers().size())
	await wait_ticks(170)
	var fought: int = 100000 - enemy.health.health
	check(fought > 0, "they strike by themselves")
	check(_arena.player.skill_ticks[1] == 0, "he can already call them again")
	await _press(&"skill_2")
	await wait_ticks(110)
	check(100000 - enemy.health.health > fought * 2, "the bursts weigh more than the blows, %d after %d" % [100000 - enemy.health.health, fought])
	check(_soldiers().filter(func(node: Node) -> bool: return (node as DeadSoldier).obeys()).is_empty(), "nobody is left")
	check(_arena.player.skill_ticks[1] > 500, "now it waits, got %d" % _arena.player.skill_ticks[1])
	await _close()


func test_the_dead_leave_when_their_time_is_over() -> void:
	await _open()
	await _press(&"skill_2")
	await wait_ticks(40)
	await wait_ticks(DeadSoldier.LIFE_TICKS + 60)
	check(_soldiers().is_empty(), "gone, got %d" % _soldiers().size())
	check(_arena.player.skill_ticks[1] > 0, "and the ability waits")
	await _close()


func test_the_spine_pierces_the_line_and_closes_on_the_last() -> void:
	await _open()
	var near: Enemy = _enemy(Vector3(0.0, 0.05, -3.0), Arena.GUARDIAN)
	var last: Enemy = _enemy(Vector3(0.2, 0.05, -7.0), Arena.GUARDIAN)
	var aside: Enemy = _enemy(Vector3(5.0, 0.05, -4.0), Arena.GUARDIAN)
	for enemy: Enemy in [near, last, aside]:
		enemy.set_physics_process(false)
	await _press(&"skill_3")
	await wait_ticks(80)
	check(near.health.health < 100000, "the one on the way")
	check(last.health.health < near.health.health, "the last one takes the ribs too")
	check(aside.health.health == 100000, "nobody out of the line")
	await wait_ticks(150)
	check(_arena.effects.find_children("*", "GreatSpine", true, false).is_empty(), "the bones go back")
	await _close()


func test_the_buried_king_strikes_once_and_goes_back() -> void:
	await _open()
	var player: Player = _arena.player
	var hits: Array[int] = [0]
	for i: int in 4:
		var enemy: Enemy = _enemy(Vector3(-2.0 + i * 1.3, 0.05, -4.0), Arena.GUARDIAN)
		enemy.set_physics_process(false)
		enemy.hurtbox.hit_taken.connect(func(_hit: Hit) -> void: hits[0] += 1)
	var eye: Camera3D = _arena.get_viewport().get_camera_3d()
	var lens: float = eye.fov if eye != null else 0.0
	await _press(&"skill_4")
	await wait_ticks(50)
	check(player.is_invulnerable() and hits[0] == 0, "he is safe, and the hands are still up")
	await wait_ticks(60)
	check(hits[0] == 4, "each one once, got %d" % hits[0])
	await wait_ticks(120)
	check(_arena.effects.find_children("*", "BuriedKing", true, false).is_empty(), "under the ground again")
	check(eye == null or is_equal_approx(eye.fov, lens), "the lens comes back")
	check(player.state == Player.State.MOVE and not player.is_invulnerable(), "back to normal")
	await _close()


func test_the_dodge_leaves_a_body_and_brings_him_back() -> void:
	await _open()
	var player: Player = _arena.player
	await _press(&"dodge")
	await wait_ticks(8)
	check(not player.visual.visible and player.is_invulnerable(), "only souls")
	check(not _arena.effects.find_children("*", "SoulStep", true, false).is_empty(), "the body stays")
	await wait_ticks(25)
	check(player.visual.visible, "he is seen again")
	await wait_ticks(70)
	check(_arena.effects.find_children("*", "SoulStep", true, false).is_empty(), "nothing is left")
	await _press(&"dodge")
	await wait_ticks(8)
	player.call(&"_change_state", Player.State.KNOCKDOWN)
	check(player.visual.visible, "whoever stops him sees him")
	await _close()
