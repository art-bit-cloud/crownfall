extends TestCase
## The four abilities of the Mago dos Corvos: what each one does to the enemies.

const MAGE: int = 7

var _arena: Arena


func _open() -> void:
	Session.reset()
	Session.choose(Session.CLASSES[MAGE])
	HitStop.clear()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame
	await tree.process_frame
	Session.reset()


## Still, at that way from the hero.
func _enemy(away: Vector3) -> Enemy:
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = _arena.player.global_position + away
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(1000000)
	enemy.call(&"_change_state", Enemy.State.CHASE)
	enemy.set_physics_process(false)
	# A parried blow is the game at work, but not what is tried here.
	enemy.hurtbox.guard = Callable()
	return enemy


func _use(action: StringName, ticks: int) -> void:
	Input.action_press(action)
	await wait_ticks(1)
	Input.action_release(action)
	await wait_ticks(ticks)


func _rites() -> int:
	return _arena.effects.find_children("*", "SkyRite", true, false).size() + _arena.find_children("*", "SkyRite", true, false).size()


func test_the_mage_clips_last_what_the_attacks_say() -> void:
	await _open()
	var hero: HeroClass = Session.CLASSES[MAGE]
	check(hero.id == &"crow_mage", "the last class")
	var player: AnimationPlayer = _arena.player.find_children("*", "AnimationPlayer", true, false)[0]
	for attack: AttackData in hero.combo + hero.skills():
		check_near(player.get_animation(attack.animation).length * 60.0, attack.total_ticks(), 1.1, String(attack.animation))
	await _close()


func test_the_three_blows_reach_from_far() -> void:
	await _open()
	var ahead: Vector3 = _arena.player.get_facing()
	var enemy: Enemy = _enemy(ahead * 7.0)
	await wait_ticks(3)
	for blow: int in 3:
		var before: int = enemy.health.health
		_arena.player._combo_memory = 60
		_arena.player._combo_index = blow
		await _use(&"attack", 75)
		check(enemy.health.health < before, "blow %d" % blow)
	await _close()


func test_the_disc_breaks_on_everyone_near() -> void:
	await _open()
	var ahead: Vector3 = _arena.player.get_facing()
	var side: Vector3 = ahead.cross(Vector3.UP)
	var pack: Array[Enemy] = [_enemy(ahead * 6.0), _enemy(ahead * 8.0 + side * 4.0), _enemy(ahead * 7.0 - side * 4.5), _enemy(ahead * 11.0)]
	var away: Enemy = _enemy(ahead * -14.0)
	await wait_ticks(3)
	await _use(&"spin", 150)
	for i: int in pack.size():
		check(pack[i].health.health < pack[i].health.max_health, "the number %d" % i)
	check(away.health.health == away.health.max_health, "not the one far away")
	check(_rites() == 0, "and nothing stays")
	await _close()


func test_all_the_pieces_go_to_the_only_one() -> void:
	await _open()
	var alone: Enemy = _enemy(_arena.player.get_facing() * 6.0)
	await wait_ticks(3)
	var hits: Array[int] = [0]
	alone.health.changed.connect(func(_now: int, _most: int) -> void: hits[0] += 1)
	await _use(&"spin", 150)
	check(hits[0] == 1 + BrokenDisc.SHARDS, "the disc and its %d pieces, got %d" % [BrokenDisc.SHARDS, hits[0]])
	await _close()


func test_the_eclipse_slows_and_opens_who_is_inside() -> void:
	await _open()
	var ahead: Vector3 = _arena.player.get_facing()
	var inside: Enemy = _enemy(ahead * 6.0)
	var outside: Enemy = _enemy(ahead * -9.0)
	await wait_ticks(3)
	await _use(&"skill_2", 90)
	check(inside.is_cursed() and not outside.is_cursed(), "only inside")
	check_near(inside.frailty(), Eclipse.HARM, 0.001, "hurt more")
	check_near(outside.frailty(), 1.0, 0.001, "the other the same")
	inside.velocity = Vector3.ZERO
	inside._walk_to(inside.global_position + ahead * 5.0, 4.0, 10.0)
	outside._walk_to(outside.global_position + ahead * -5.0, 4.0, 10.0)
	check(inside.velocity.length() < outside.velocity.length() * 0.6, "half of the speed: %.1f and %.1f" % [inside.velocity.length(), outside.velocity.length()])
	await wait_ticks(Eclipse.STAY + 60)
	check(not inside.is_cursed(), "then it is over")
	await wait_ticks(60)
	check(_rites() == 0, "and nothing stays")
	await _close()


func test_the_star_falls_when_the_staff_touches_the_ground() -> void:
	await _open()
	var ahead: Vector3 = _arena.player.get_facing()
	var pack: Array[Enemy] = [_enemy(ahead * 6.0), _enemy(ahead * 8.0)]
	await wait_ticks(3)
	await _use(&"skill_3", 40)
	check(pack[0].health.health == pack[0].health.max_health, "still in the sky")
	await wait_ticks(14)
	for enemy: Enemy in pack:
		check(enemy.health.health < enemy.health.max_health, "under the star")
	await wait_ticks(70)
	check(_rites() == 0, "and nothing stays")
	await _close()


func test_the_planets_fall_on_all_of_them() -> void:
	await _open()
	var ahead: Vector3 = _arena.player.get_facing()
	var side: Vector3 = ahead.cross(Vector3.UP)
	var pack: Array[Enemy] = [_enemy(ahead * 5.0), _enemy(ahead * 8.0 + side * 6.0), _enemy(ahead * 8.0 - side * 6.0), _enemy(ahead * -5.0)]
	await wait_ticks(3)
	await _use(&"skill_4", 60)
	check(pack[0].health.health == pack[0].health.max_health, "first they turn")
	await wait_ticks(125)
	for i: int in pack.size():
		check(pack[i].health.health < pack[i].health.max_health, "the number %d" % i)
	await wait_ticks(130)
	check(_rites() == 0, "and nothing stays")
	await _close()
