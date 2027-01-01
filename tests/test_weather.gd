extends TestCase
## The weather of the open world: the first way out has the approved light, bad weather changes the air, and clear weather gives back exactly what there was.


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


func _air_of(world: OpenWorld) -> Array:
	var air: Environment = world.air()
	var sun: DirectionalLight3D = world.get_node(^"Sun")
	return [air.fog_density, air.fog_light_color, air.fog_light_energy, air.fog_sun_scatter, air.fog_sky_affect, air.volumetric_fog_density,
			air.background_energy_multiplier, air.ambient_light_energy, air.adjustment_saturation, sun.light_energy, sun.light_color, air.ambient_light_color]


func test_clear_is_the_approved_air_and_comes_back() -> void:
	var main: Main = await _open()
	var world: OpenWorld = main.field
	var weather: Weather = world.weather
	check(weather.kind == Weather.Kind.CLEAR and weather.now == Vector4.ZERO and weather.wet == 0.0, "the first way out is clear")
	var before: Array = _air_of(world)
	check(is_equal_approx(before[2], world._open_air.fog_light_energy) and is_equal_approx(before[0], world._open_air.fog_density), "with the air of before")
	check(is_equal_approx(before[9], OpenWorld.SUN_OPEN) and before[10] == world._sun_open, "and its sun")
	# The finish of the colours (Grade) belongs to the title too, so it is not looked at here: only what the open world alone sets.
	check(world._air != world._open_air and world._air.sky != world._open_air.sky and is_equal_approx(world._air.ssao_radius, 1.1) and not is_equal_approx(world._open_air.ssao_radius, 1.1) and not is_equal_approx(world._open_air.ssil_radius, 6.0), "the look of the open world does not reach the title")
	weather.be(Weather.Kind.STORM)
	weather._told = Vector4(-1.0, 0.0, 0.0, 0.0)
	await wait_ticks(3)
	var storm: Array = _air_of(world)
	check(storm[0] > before[0] * 2.0 and storm[9] < before[9] * 0.3, "the storm closes the air and the sun")
	check(weather._rain_sound.playing and weather._wind_sound.playing, "it is heard")
	check(weather._rain.multimesh.visible_instance_count > 100, "it rains")
	weather.be(Weather.Kind.CLEAR)
	weather._told = Vector4(-1.0, 0.0, 0.0, 0.0)
	await wait_ticks(3)
	var after: Array = _air_of(world)
	for i: int in before.size():
		check(after[i] == before[i] or (before[i] is float and is_equal_approx(after[i], before[i])), "clear again, part %d" % i)
	check(is_equal_approx(world.air().volumetric_fog_ambient_inject, 0.0) and is_equal_approx(sun_of(world).light_specular, 1.0), "the sun is a lamp again")
	check(not weather._rain_sound.playing and weather._rain.multimesh.visible_instance_count == 1, "and no rain")
	await _close(main)


func sun_of(world: OpenWorld) -> DirectionalLight3D:
	return world.get_node(^"Sun")


func test_the_ground_dries_before_the_puddles() -> void:
	var main: Main = await _open()
	var weather: Weather = (main.field as OpenWorld).weather
	main.field.set_process(false)
	weather.is_held = true
	weather.turn_to(Weather.Kind.RAIN)
	var least: float = 1.0
	var most: float = 0.0
	var was_dry_with_closed_sky: bool = false
	for i: int in 400:
		weather.go_on(0.5)
		if weather.now.x > 0.3 and weather.fall < 0.02 and weather.wet == 0.0:
			was_dry_with_closed_sky = true
		if i > 200:
			least = minf(least, weather.fall)
			most = maxf(most, weather.fall)
	check(was_dry_with_closed_sky, "the clouds come before the rain")
	check(most - least > 0.08 and least > 0.15, "the rain swells and thins: %.2f to %.2f" % [least, most])
	check(weather.wet == 1.0 and weather.pool == 1.0, "all is soaked")
	weather.turn_to(Weather.Kind.CLEAR)
	for i: int in 220:
		weather.go_on(0.5)
	check(weather.fall == 0.0 and weather.wet == 0.0 and weather.pool > 0.2, "the ground is dry and the puddles stay: %.2f" % weather.pool)
	for i: int in 400:
		weather.go_on(0.5)
	check(weather.pool == 0.0, "then they go too")
	await _close(main)


func test_the_mist_can_be_turned_off() -> void:
	var main: Main = await _open()
	var world: OpenWorld = main.field
	var weather: Weather = world.weather
	var level: int = Settings.graphics_quality
	check(weather._sheets.multimesh.instance_count > 0, "there are low places with mist: %d" % weather._sheets.multimesh.instance_count)
	Settings.graphics_quality = 0
	Settings.graphics_changed.emit()
	await wait_ticks(2)
	check(not weather._low_mist.visible and weather._sheets.visible and not world.air().volumetric_fog_enabled, "weak cards have only the far sheets")
	Settings.graphics_quality = 2
	Settings.mist = 0.0
	Settings.graphics_changed.emit()
	await wait_ticks(2)
	check(not weather._low_mist.visible and not weather._sheets.visible and not world.air().volumetric_fog_enabled, "the player turns it off")
	Settings.mist = 1.0
	Settings.graphics_quality = level
	Settings.graphics_changed.emit()
	await _close(main)


func test_one_weather_flows_into_the_next() -> void:
	var main: Main = await _open()
	var weather: Weather = (main.field as OpenWorld).weather
	main.field.set_process(false)
	var most: float = 0.0
	var seen: Dictionary[int, bool] = {}
	var last: Vector4 = weather.now
	# The weather is drawn by chance: about half of the times, twenty minutes have no storm. So it waits for the four, up to four hours.
	for i: int in 60 * 480:
		weather.go_on(0.5)
		seen[weather.kind] = true
		most = maxf(most, (weather.now - last).abs()[(weather.now - last).abs().max_axis_index()])
		last = weather.now
		if i >= 60 * 40 and seen.size() == 4:
			break
	check(seen.size() == 4, "all four come: %d" % seen.size())
	check(most < 0.05, "with no jump: %.3f" % most)
	check((main.field as OpenWorld)._open_air.sky.sky_material.get_shader_parameter(&"cover") != weather._sky.get_shader_parameter(&"cover") or weather.now.x == 0.0, "the sky of the title is another one")
	weather.strike()
	await wait_ticks(6)
	check(weather.flash > 0.0, "a bolt lights the valley")
	await _close(main)
