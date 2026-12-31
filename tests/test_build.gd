extends TestCase
## The points of the levels: how many there are, what each path does in the fight, and the fires where they are spent.


func _arena() -> Arena:
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	tree.root.add_child(arena)
	await wait_ticks(5)
	return arena


func _put(path: Build.Path, points: int) -> void:
	Session.level = 30
	Session.build = Build.new()
	Session.build.points[path] = points
	Session.stats_changed.emit()


func test_points_come_from_levels() -> void:
	Session.reset()
	check(not Session.spend_point(Build.Path.WALL), "the first level gives none")
	Session.add_xp(Formulas.xp_to_next(1) + Formulas.xp_to_next(2))
	check(Session.build.left(Session.level) == 2, "one for each new level")
	var health: int = Session.get_max_health()
	check(Session.spend_point(Build.Path.WALL) and Session.get_max_health() > health, "a point in the wall is more health")
	check(Session.spend_point(Build.Path.BLOOD) and not Session.spend_point(Build.Path.BLOOD), "and no more than there are")
	check(not Session.take_points_back(), "without gold they stay")
	Session.gold = Session.undo_price() + 7
	check(Session.take_points_back() and Session.gold == 7 and Session.build.left(Session.level) == 2, "with gold they come back")
	Session.level = 30
	for i: int in Build.MOST:
		Session.spend_point(Build.Path.RUPTURE)
	check(not Session.spend_point(Build.Path.RUPTURE) and Session.build.left(30) == 19, "a path has an end")
	Session.reset()


func test_the_build_is_kept() -> void:
	Session.reset()
	Session.level = 9
	Session.build.points.assign([3, 0, 5, 0])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	Session.reset()
	Session.from_data(saved)
	check(Session.build.points == ([3, 0, 5, 0] as Array[int]), "the same points")
	check(Build.from_data(null, 9).spent() == 0, "an old match has all of them to spend")
	check(Build.from_data([10.0, 10.0, 10.0, 10.0], 9).spent() == 0, "more than the level gives comes back")
	check(Build.from_data(["a", {}, 2.0, -4.0], 9).points == ([0, 0, 2, 0] as Array[int]), "what makes no sense is left out")
	Session.reset()


func test_what_multiplies_a_blow() -> void:
	var build: Build = Build.new()
	check(build.power(0.2, 0.1, true) == 1.0 and build.crit() == 0.0, "nothing without points")
	build.points.assign([5, 5, 10, 0])
	check_near(build.power(1.0, 1.0, false), 1.0, 0.001, "nothing without its moment")
	check_near(build.power(1.0, 0.2, false), 1.25, 0.001, "the weak one")
	check_near(build.power(1.0, 1.0, true), 1.25, 0.001, "the breach")
	check_near(build.power(0.4, 1.0, false), 1.2, 0.001, "the rage")


func test_blood_holds_the_last_blow() -> void:
	Session.reset()
	var arena: Arena = await _arena()
	var player: Player = arena.player
	_put(Build.Path.BLOOD, 10)
	await wait_ticks(2)
	player.health.damage(roundi(player.health.max_health * 0.9))
	var before: int = player.health.health
	player.hurtbox.invulnerable = false
	player.hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 1.0))
	check(not player.is_dead() and player.health.health > before, "the first one does not kill")
	player.hurtbox.invulnerable = false
	player.hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 1.0))
	check(player.is_dead(), "the second one does")
	arena.queue_free()
	await wait_ticks(2)
	Session.reset()


func test_the_wall_takes_less_and_explodes() -> void:
	Session.reset()
	var arena: Arena = await _arena()
	var player: Player = arena.player
	_put(Build.Path.WALL, 5)
	player.health.setup(10000)
	player.hurtbox.invulnerable = false
	player.hurtbox.take(Hit.new(1000, Vector3.FORWARD, 1.0))
	check(player.health.health == 10000 - 880, "12%% less, got %d" % player.health.health)
	_put(Build.Path.WALL, 10)
	player.health.setup(10000)
	var enemy: Enemy = arena.spawn_enemy(arena.to_local(player.global_position) + Vector3(0.0, 0.05, -2.0))
	await wait_ticks(2)
	var full: int = enemy.health.health
	player.hurtbox.invulnerable = false
	player.hurtbox.take(Hit.new(3000, Vector3.FORWARD, 1.0))
	await wait_ticks(3)
	check(player.health.health > 10000 - 2640, "the guard rises before the blow")
	check(enemy.health.health < full, "and explodes when it breaks")
	arena.queue_free()
	await wait_ticks(2)
	Session.reset()


func test_the_abilities_come_back_sooner() -> void:
	Session.reset()
	var arena: Arena = await _arena()
	var player: Player = arena.player
	_put(Build.Path.RUPTURE, 10)
	player.skill_ticks.assign([1000, 1000, 1000, 1000])
	var last: int = player.skill_ticks[3]
	await wait_ticks(100)
	var gone: int = last - player.skill_ticks[3]
	check(absi((1000 - player.skill_ticks[0]) - roundi(gone * 1.25)) <= 2, "a quarter faster: %d in %d" % [1000 - player.skill_ticks[0], gone])
	_put(Build.Path.EXECUTIONER, 10)
	player.skill_ticks.assign([600, 600, 600, 600])
	player._reap_build(true)
	check(player.skill_ticks == ([300, 300, 300, 600] as Array[int]), "a critical death cuts the wait of the first three")
	arena.queue_free()
	await wait_ticks(2)
	Session.reset()


## Real game: he walks to each fire, stands there, rests and opens the paths.
func test_the_fires_of_the_world() -> void:
	Session.reset()
	Session.is_saving = false
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(5)
	main._enter_world(false)
	await wait_ticks(5)
	var world: OpenWorld = main.field
	var marks: Array = main.expedition.map.marks.filter(func(mark: Dictionary) -> bool: return mark["kind"] == MiniMap.Kind.FIRE)
	check(marks.map(func(mark: Dictionary) -> Vector2: return mark["at"]) == Array(WorldFires.FIRES), "each fire is on the map")
	for i: int in WorldFires.FIRES.size():
		var place: Vector2 = WorldFires.FIRES[i]
		for pack: Array in Expedition.PACKS:
			check(place.distance_to(pack[0]) > float(pack[1]) + Expedition.CAMP_REACH + 4.0, "whoever rests at fire %d wakes no pack" % i)
		world.prepare(place)
		main.player.respawn(world.ground_point(place.x + 3.0, place.y) + Vector3.UP * 0.1)
		await wait_ticks(30)
		check(main.expedition.fire == i and main.player.is_on_floor(), "stands beside fire %d" % i)
		check(absf(main.player.global_position.y - world.ground_point(place.x + 3.0, place.y).y) < 0.6, "and does not fall there, %d" % i)
		# where he stands up again after a fall
		main.player.respawn(world.ground_point(main.expedition._safe.x, main.expedition._safe.y) + Vector3.UP * 0.1)
		await wait_ticks(30)
		check(main.expedition.fire == i and main.player.is_on_floor(), "stands up again beside fire %d" % i)
	main.player.health.damage(100)
	main.player.potion_ticks = 500
	var press: InputEventAction = InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	main._unhandled_input(press)
	check(main.screens.top() == main.build_screen, "the paths open")
	check(main.player.health.health == main.player.health.max_health and main.player.potion_ticks == 0, "healed, with a potion")
	main.screens.close_all()
	tree.paused = false
	main.queue_free()
	await wait_ticks(3)
	Session.reset()
