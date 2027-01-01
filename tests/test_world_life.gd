extends TestCase
## What answers to the hero in the open world: the wind follows the weather, the grass keeps his path, the mud his prints, and the crows leave.


func _open() -> Main:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(2)
	main.start_world()
	await wait_ticks(10)
	return main


func _close(main: Main) -> void:
	Weather._left = Weather.Kind.CLEAR
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.reset()


func _put(main: Main, at: Vector2) -> void:
	main.field.prepare(at)
	main._put_hero(main.field.ground_point(at.x, at.y) + Vector3.UP * 0.05, Vector3.BACK, false)
	await wait_ticks(4)


func test_the_wind_follows_the_weather() -> void:
	var main: Main = await _open()
	var weather: Weather = main.field.weather
	weather.is_held = true
	var most: Dictionary[int, float] = {}
	var least: Dictionary[int, float] = {}
	for kind: Weather.Kind in [Weather.Kind.MIST, Weather.Kind.CLEAR, Weather.Kind.RAIN, Weather.Kind.STORM]:
		weather.be(kind)
		most[kind] = -INF
		least[kind] = INF
		for i: int in 900:
			weather._clock += 0.2
			weather._pour()
			most[kind] = maxf(most[kind], weather.wind)
			least[kind] = minf(least[kind], weather.wind)
	check(most[Weather.Kind.MIST] < 0.0 and least[Weather.Kind.STORM] > 0.6, "mist is calm and the storm is strong")
	check(most[Weather.Kind.CLEAR] < least[Weather.Kind.RAIN], "rain blows more than a clear day")
	check(most[Weather.Kind.CLEAR] - least[Weather.Kind.CLEAR] > 0.15, "and it never stands still")
	await _close(main)


func test_the_grass_keeps_the_path_and_rises() -> void:
	check(WorldLife.lies(0.0) == 1.0 and WorldLife.lies(20.0) == 0.0, "it lies and rises")
	check(WorldLife.lies(1.5) < 1.0 and WorldLife.lies(1.5) > 0.0, "slowly")
	var main: Main = await _open()
	var life: WorldLife = main.field.life
	await _put(main, Vector2(4.0, 560.0))
	for i: int in 6:
		main.player.global_position += Vector3(0.0, 0.0, 1.0)
		life._process(0.016)
	var here: Vector2 = Vector2(main.player.global_position.x, main.player.global_position.z)
	check(life._path.any(func(foot: Vector3) -> bool: return Vector2(foot.x, foot.y).distance_to(here) < 6.0 and life._clock - foot.z < 5.0), "the path is told")
	await _close(main)


func test_prints_and_water_are_where_the_ground_says() -> void:
	var main: Main = await _open()
	var world: OpenWorld = main.field
	var life: WorldLife = world.life
	world.weather.is_held = true
	var road: Vector2 = Vector2(-20.0, 578.0)
	check(life.puddle_at(road) <= 0.0, "no puddle on a dry road")
	var meadow: Vector2 = Vector2(60.0, 580.0)
	world.weather.be(Weather.Kind.STORM)
	check(life.soft_at(road) > WorldLife.SOFT, "the wet road is soft")
	check(life.soft_at(meadow) < WorldLife.SOFT, "the meadow keeps no print")
	var puddles: int = 0
	var stream: int = 0
	var best: Vector2 = Vector2.INF
	for z: int in range(530, 1000, 3):
		for x: int in range(-60, 60, 3):
			if life.puddle_at(Vector2(x, z)) > 0.0:
				puddles += 1
			if life.water_at(Vector2(x, z)) > 0.0:
				stream += 1
			elif best == Vector2.INF and z > 560 and life.soft_at(Vector2(x, z)) > 0.5 and life.soft_at(Vector2(x - 0.5, z - 0.5)) > 0.5 and life.soft_at(Vector2(x + 0.5, z - 0.5)) > 0.5 and life.puddle_at(Vector2(x, z)) < -0.1:
				best = Vector2(x, z)
	print("puddles %d, stream %d of 6280, soft at %s" % [puddles, stream, best])
	check(puddles > 5 and stream > 20, "there is water after a storm, and in the stream")
	await _put(main, best)
	var before: int = life._next_print
	for i: int in 4:
		main.player.visual.stepped.emit(true)
	check(life._next_print == before + 4, "four steps in the mud, four prints")
	await _close(main)


func test_crows_leave_and_things_stand_off_the_road() -> void:
	var main: Main = await _open()
	var world: OpenWorld = main.field
	var life: WorldLife = world.life
	world.weather.is_held = true
	for at: Vector2 in WorldLife.BANNERS:
		check(life._read(life._way, at).r > 2.6 and life._read(life._way, at).r < 9.0 and life.water_at(at) == 0.0, "banner beside the road %s: %.1f" % [at, life._read(life._way, at).r])
	for at: Vector2 in WorldLife.CROWS:
		check(life._worn(at) > 0.55, "crows on bare ground %s: %.2f" % [at, life._worn(at)])
	var spot: Vector2 = WorldLife.CROWS[1]
	main.expedition.beaten.fill(true)
	await _put(main, spot + Vector2(0.0, 40.0))
	life._look_around()
	check(is_instance_valid(life._perches[1]) and not life._perches[1].has_fled, "they stand there")
	await _put(main, spot + Vector2(0.0, 5.0))
	life._look_around()
	check(life._perches[1].has_fled, "and leave")
	await _close(main)
	check(true, "closed")
