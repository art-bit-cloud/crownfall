extends TestCase
## The square seen from above: the wheel goes up and comes back, a click walks, and a click on a place uses it.

const FOLDER: String = "user://test_saves_overhead"


## The square of the game, or another one of LobbySketch.SKETCHES.
func _open_square(which: String = "") -> Main:
	LobbySketch.wanted = which
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	Settings.zoom = -0.5
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.begins_in_field = false
	tree.root.add_child(main)
	await wait_ticks(10)
	main._begin_new(Session.CLASSES[0], BodyLook.new())
	await _until(func() -> bool: return main.is_in_square and not main._curtain.visible)
	await wait_ticks(20)
	return main


func _close(main: Main) -> void:
	Session.is_saving = false
	tree.paused = false
	Input.action_release(&"move_forward")
	main.queue_free()
	await tree.process_frame
	LobbySketch.wanted = ""
	Session.store.folder = "user://saves"
	Session.reset()
	Settings.zoom = -0.5


func _until(done: Callable, ticks: int = 1200) -> bool:
	for i: int in ticks:
		if done.call():
			return true
		await wait_ticks(1)
	return false


func _press(which: MouseButton, at: Vector2 = Vector2(400, 300)) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = which
		event.pressed = is_pressed
		event.position = at
		event.global_position = at
		tree.root.push_input(event, true)
	await wait_ticks(1)


func _go_up(main: Main) -> void:
	check(await _until(main.overhead.is_drawn, 20000), "the ways are drawn")
	for i: int in 14:
		if main.overhead.is_on:
			break
		await _press(MOUSE_BUTTON_WHEEL_DOWN)
	await wait_ticks(70)


## Looks at the place first, as the border of the picture would do.
func _click_on(main: Main, place: Vector3) -> void:
	main.camera_rig.pan = place - main.player.global_position
	await wait_ticks(2)
	await _press(MOUSE_BUTTON_LEFT, main.camera.unproject_position(place))


func test_the_wheel_goes_up_and_comes_back() -> void:
	var main: Main = await _open_square()
	await _press(MOUSE_BUTTON_WHEEL_DOWN)
	check(not main.overhead.is_on, "one notch is only zoom")
	await _go_up(main)
	check(main.overhead.is_on and main.camera_rig.is_high, "past the last notch the camera climbs")
	check(main.camera.global_position.y - main.player.global_position.y > 25.0, "high above: %s" % main.camera.global_position)
	check(not main.overhead._aside.is_empty() and main.overhead._lamp.visible, "the walls in front step aside, and the hero has a light")
	for i: int in 8:
		await _press(MOUSE_BUTTON_WHEEL_UP)
	await wait_ticks(70)
	check(not main.overhead.is_on and main.camera.global_position.distance_to(main.player.global_position) < 12.0, "and back behind the hero")
	check(is_equal_approx(main.camera.fov, 60.0), "with the same lens")
	check(main.overhead._aside.all(func(piece: GeometryInstance3D) -> bool: return piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON), "the walls are back")
	check(not main.overhead._lamp.visible, "and the light goes out")
	await _close(main)


func test_a_click_walks_and_the_keys_win() -> void:
	# around the crown, that is in the way
	await _walks("", [Vector3(-6.0, 0.0, 12.0), Vector3(6.0, 0.0, -11.0), Vector3(-9.0, 0.0, 3.0)])


func test_a_click_climbs_the_stairs_of_the_court() -> void:
	await _walks("court", [Vector3(3.0, 0.0, 8.0), Vector3(8.5, 4.0, -16.5), Vector3(-15.0, 8.0, -20.0)])


func _walks(which: String, places: Array[Vector3]) -> void:
	var main: Main = await _open_square(which)
	await _go_up(main)
	for local: Vector3 in places:
		var place: Vector3 = main.square.to_global(local)
		await _click_on(main, place)
		check(main.overhead.is_walking(), "a click on %s is a way" % local)
		await _until(func() -> bool: return not main.overhead.is_walking())
		check(main.player.global_position.distance_to(place) < 1.0, "he got to %s: %s" % [local, main.square.to_local(main.player.global_position)])
	await _click_on(main, main.square.to_global(places[0]))
	Input.action_press(&"move_forward")
	await wait_ticks(3)
	check(not main.overhead.is_walking() and main.player.input.led == Vector2.ZERO, "a key takes him back")
	await _close(main)


func test_every_place_can_be_clicked() -> void:
	await _uses_all("")


func test_every_place_of_the_court_can_be_clicked() -> void:
	await _uses_all("court")


func _uses_all(which: String) -> void:
	var main: Main = await _open_square(which)
	await _go_up(main)
	for id: StringName in [&"merchant", &"board", &"forge", &"mirror"] as Array[StringName]:
		await _click_on(main, main.overhead._boxes[id].get_center())
		check(main.overhead.wanted() == id, "%s was clicked: %s" % [id, main.overhead.wanted()])
		await _until(func() -> bool: return not main.overhead.is_walking())
		await wait_ticks(3)
		check(main.player.global_position.distance_to(main.square.spot_point(id)) < 1.0, "he is at %s" % id)
		if id != &"mirror":
			check(main.screens.top() is SquareScreen, "%s opened by itself" % id)
			main.screens.close_all()
			await _until(func() -> bool: return main.player.has_controls)
			check(main.overhead.is_on, "still from above after %s" % id)
	check(main.screens.top() == main.body_screen, "the mirror opened by itself")
	main.screens.close_all()
	await wait_ticks(5)
	check(main.overhead.is_on and main.player.has_controls, "still from above after the mirror")
	await _click_on(main, main.overhead._boxes[&"portal"].get_center())
	check(await _until(func() -> bool: return not main.is_in_square and not main._is_moving), "the portal leads to the hunt")
	check(not main.overhead.is_on and not main.camera_rig.is_high and is_equal_approx(main.camera.fov, 60.0), "and there the camera is behind the hero")
	for i: int in 14:
		await _press(MOUSE_BUTTON_WHEEL_DOWN)
	check(not main.overhead.is_on, "in the hunt nobody looks from above")
	await _close(main)


## From the mirror the ray to the stairs crosses the top of a wall, which is flat and has a floor of its own on the map of the ways.
func test_the_top_of_a_wall_is_not_a_place() -> void:
	var main: Main = await _open_square("court")
	await _go_up(main)
	main.player.global_position = main.square.spot_point(&"mirror")
	main.player.reset_physics_interpolation()
	await wait_ticks(5)
	var from: Vector3 = main.square.to_global(Vector3(0.3, 14.0, -10.05))
	var place: Vector3 = main.overhead.ground_under(from, Vector3.DOWN)
	check(not place.is_finite() or main.square.to_local(place).y < 9.0, "not on the wall: %s" % place)
	var stair: Vector3 = main.square.to_global(Vector3(8.5, 4.0, -16.0))
	place = main.overhead.ground_under(stair + main.camera_rig.high_way() * 45.0, -main.camera_rig.high_way())
	check(place.is_finite() and place.distance_to(stair) < 1.5 and main.overhead.go_to(place), "the stairs behind it: %s" % place)
	await _close(main)


func test_who_lives_in_the_sky_can_be_clicked() -> void:
	var main: Main = await _open_square()
	var sky: LobbyHeaven = main.square
	for data: Dictionary in Lobby.SPOTS:
		var id: StringName = data["id"]
		check(main.overhead._boxes.has(id), "%s can be found from above" % id)
	for pair: Array in [[&"forge", sky._smith], [&"merchant", sky._trader]]:
		var box: AABB = main.overhead._boxes.get(pair[0], AABB())
		var who: LobbyFolk = pair[1]
		check(box.has_point(who.global_position + Vector3.UP * 0.8), "%s is part of the %s" % [who.name, pair[0]])
		check(box.size.x < 7.0 and box.size.y < 7.0 and box.size.z < 7.0, "the %s has the size of a stand: %s" % [pair[0], box.size])
	await _close(main)
