extends TestCase
## How one thing goes into the next: ability and dodge, ability and ability, run and blow. All the classes.

var _arena: Arena
var _player: Player


func _open(hero: HeroClass) -> void:
	Session.reset()
	Session.choose(hero)
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	_player = _arena.player
	await wait_ticks(10)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	Input.action_release(&"move_forward")
	_arena.queue_free()
	await tree.process_frame
	Session.reset()


func _enemy(where: Vector3) -> Enemy:
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.data = enemy.data.duplicate()
	enemy.data.temper = null
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = where
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(1000000)
	enemy.call(&"_change_state", Enemy.State.CHASE)
	return enemy


func _press(action: StringName) -> void:
	Input.action_press(action)
	await wait_ticks(1)
	Input.action_release(action)


func _rest() -> void:
	for i: int in 260:
		if _player.state == Player.State.MOVE and _player._dodge_cooldown == 0:
			break
		await wait_ticks(1)
	_player.respawn(Vector3(0.0, 0.05, 6.0))
	_player.skill_ticks.fill(0)
	_player._buffered = &""
	await wait_ticks(4)


## The dodge asked at any moment of an ability never spends it for nothing, and comes as soon as it is out.
func test_a_dodge_never_throws_an_ability_away() -> void:
	for hero: HeroClass in Session.CLASSES:
		await _open(hero)
		for index: int in 4:
			var skill: AttackData = hero.skills()[index]
			for early: int in [2, maxi(skill.startup_ticks - 3, 3)]:
				var tag: String = "%s %d at %d" % [hero.id, index, early]
				await _rest()
				await _press(Player.SKILLS[index])
				await wait_ticks(2)
				# Alone, the dance ends sooner: the tick comes from what she is really doing.
				while _player.state == Player.State.ATTACK and _player._state_ticks < mini(early, _player._done_at - 3):
					await wait_ticks(1)
				check(_player.state == Player.State.ATTACK, "%s: it began" % tag)
				await _press(&"dodge")
				var last: int = 0
				var done_at: int = 0
				for i: int in 200:
					if _player.state != Player.State.ATTACK:
						break
					last = _player._state_ticks
					done_at = _player._done_at
					await wait_ticks(1)
				check(last >= done_at, "%s: left at %d, it does its part until %d" % [tag, last, done_at])
				check(_player.skill_ticks[index] > 0, "%s: the wait began" % tag)
				if not skill.is_safe:
					check(_player.state == Player.State.DODGE and last <= done_at + 2, "%s: and then the dodge, at %d of %d" % [tag, last, done_at])
		await _close()


## An ability asked during another one does not wait for the end of it.
func test_one_ability_goes_into_the_next() -> void:
	for hero: HeroClass in Session.CLASSES:
		await _open(hero)
		for index: int in 4:
			var next: int = (index + 1) % 4
			var tag: String = "%s %d to %d" % [hero.id, index, next]
			await _rest()
			await _press(Player.SKILLS[index])
			await wait_ticks(4)
			await _press(Player.SKILLS[next])
			var last: int = 0
			var done_at: int = 0
			for i: int in 200:
				if _player._attack == hero.skills()[next] or _player.state != Player.State.ATTACK:
					break
				last = _player._state_ticks
				done_at = _player._done_at
				await wait_ticks(1)
			check(_player.state == Player.State.ATTACK and _player._attack == hero.skills()[next], "%s: the second one came" % tag)
			check(last >= done_at and last <= done_at + Player.CUT_TICKS + 1, "%s: cut at %d, done at %d" % [tag, last, done_at])
		await _close()


## A blow of the combo gives way to an ability right after it lands.
func test_a_blow_goes_into_an_ability() -> void:
	for hero: HeroClass in Session.CLASSES:
		await _open(hero)
		await _rest()
		await _press(&"attack")
		await wait_ticks(3)
		await _press(Player.SKILLS[1])
		var last: int = 0
		var done_at: int = 0
		for i: int in 80:
			if _player._attack != hero.combo[0]:
				break
			last = _player._state_ticks
			done_at = _player._done_at
			await wait_ticks(1)
		check(_player._attack == hero.skills()[1], "%s: the ability came" % hero.id)
		check(last >= done_at and last <= done_at + Player.CUT_TICKS + 1, "%s: cut at %d, done at %d" % [hero.id, last, done_at])
		await _close()


## The slam cut by a dodge still hits, and the blade cut by a dodge still throws.
func test_what_was_cut_still_hits() -> void:
	await _open(Session.CLASSES[0])
	for index: int in [1, 2]:
		await _rest()
		var enemy: Enemy = _enemy(_player.global_position + _player.get_facing() * 2.2)
		var before: int = enemy.health.health
		await _press(Player.SKILLS[index])
		await wait_ticks(5)
		await _press(&"dodge")
		await wait_ticks(80)
		check(enemy.health.health < before, "ability %d hit" % index)
		check(enemy.state != Enemy.State.HELD, "nobody stays on the blade")
		enemy.queue_free()
		await wait_ticks(2)
	await _close()


## The run goes into the blow and dies out in it, instead of stopping at once.
func test_the_run_goes_into_the_blow() -> void:
	await _open(Session.CLASSES[0])
	await _rest()
	Input.action_press(&"move_forward")
	await wait_ticks(40)
	var from: Vector3 = _player.global_position
	await _press(&"attack")
	Input.action_release(&"move_forward")
	await wait_ticks(20)
	var way: float = Vector2(_player.global_position.x - from.x, _player.global_position.z - from.z).length()
	check(way > 0.35 and way < 1.6, "some steps ahead, got %.2f m" % way)
	await _close()


## A whole pack comes in some ticks, not in one, and the wave does not end before the last one is there.
func test_a_pack_comes_one_by_one() -> void:
	await _open(Session.CLASSES[0])
	_arena.wave = 3
	_arena.spawns_waves = true
	var most: int = 0
	var before: int = 0
	_arena.call(&"_start_wave")
	var wanted: int = _arena.pack(3, _arena.call(&"_way_of", 3)).size()
	for i: int in 20:
		most = maxi(most, _arena.alive_enemies() - before)
		before = _arena.alive_enemies()
		await wait_ticks(1)
	check(most == 1, "one in each tick, got %d" % most)
	check(before == wanted, "all of them came, %d of %d" % [before, wanted])
	await _close()
