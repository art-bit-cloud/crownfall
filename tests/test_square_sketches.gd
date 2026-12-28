extends "res://tests/test_square.gd"
## The two sketches of the new square keep the rules of the square: birth, mirror, portal, hunt and back, and nobody falls out.

const ROADS: Dictionary[String, Array] = {
	"cathedral": [Vector3(0, 0, 16), Vector3(3.5, 0, 2), Vector3(1, 0, -10), Vector3(0, 3, -18), Vector3(0, 3, -19.9)],
	"courtyard": [Vector3(3, 0, 13), Vector3(7, 0, 0), Vector3(8.5, 0, -6), Vector3(8.5, 4, -17), Vector3(8.5, 8, -28), Vector3(8.5, 8, -29.9)],
}


func test_the_whole_way_and_back() -> void:
	for title: String in ROADS:
		LobbySketch.wanted = title
		await super()
	LobbySketch.wanted = ""


func test_the_king_falls_and_the_hunt_ends() -> void:
	LobbySketch.wanted = "cathedral"
	await super()
	LobbySketch.wanted = ""


func test_an_old_save_enters_through_the_square() -> void:
	LobbySketch.wanted = "courtyard"
	await super()
	LobbySketch.wanted = ""


func test_nobody_leaves_the_square() -> void:
	for title: String in ROADS:
		LobbySketch.wanted = title
		_empty_folder()
		var main: Main = await _open_game()
		main._begin_new(Session.CLASSES[0])
		await _until(_in_square.bind(main))
		var square: LobbySketch = main.square
		var places: Array[Vector3] = [square.born, square.stands[&"portal"], ROADS[title][1]]
		for start: Vector3 in places:
			for i: int in 16:
				var around: float = TAU * i / 16.0
				var way: Vector3 = Vector3(sin(around), 0.0, -cos(around))
				main.player.global_position = square.to_global(start + Vector3.UP * 0.3)
				main.player.reset_physics_interpolation()
				main.camera_rig._yaw = ViewMath.facing_yaw(way)
				Input.action_press(&"move_forward", 1.0)
				await wait_ticks(420)
				var here: Vector3 = square.to_local(main.player.global_position)
				check(here.y > -0.4 and here.y < 9.0 and absf(here.x) < 31.0 and here.z < 42.0 and here.z > -40.0 and main.player.is_on_floor(), "%s, from %s, %d degrees: %s" % [title, start, roundi(rad_to_deg(around)), here])
		Input.action_release(&"move_forward")
		await _close(main)
	LobbySketch.wanted = ""
	_finish()


## Walking, without a jump and without being put there.
func test_the_portal_is_reached_on_foot() -> void:
	for title: String in ROADS:
		LobbySketch.wanted = title
		_empty_folder()
		var main: Main = await _open_game()
		main._begin_new(Session.CLASSES[0])
		await _until(_in_square.bind(main))
		var ticks: int = 0
		for place: Vector3 in ROADS[title]:
			var goal: Vector3 = main.square.to_global(place)
			for i: int in 500:
				var way: Vector3 = goal - main.player.global_position
				way.y = 0.0
				if way.length() < 0.6:
					break
				main.camera_rig._yaw = ViewMath.facing_yaw(way)
				Input.action_press(&"move_forward", 1.0)
				await wait_ticks(1)
				ticks += 1
		Input.action_release(&"move_forward")
		print("%s: %.1f s from the birth to the portal" % [title, ticks / 60.0])
		check(main._near == &"portal", "%s: the portal is near, the hero is at %s" % [title, main.square.to_local(main.player.global_position)])
		await _close(main)
	LobbySketch.wanted = ""
	_finish()


func test_every_player_has_a_place_and_every_spot_can_be_reached() -> void:
	for title: String in ROADS:
		LobbySketch.wanted = title
		_empty_folder()
		var main: Main = await _open_game()
		main._begin_new(Session.CLASSES[0])
		await _until(_in_square.bind(main))
		var points: Array[Vector3] = []
		for i: int in 5:
			points.append(main.square.spawn_point(i))
		for data: Dictionary in Lobby.SPOTS:
			points.append(main.square.spot_point(data["id"]))
		for where: Vector3 in points:
			main.player.global_position = where
			main.player.reset_physics_interpolation()
			await wait_ticks(20)
			var moved: Vector3 = main.player.global_position - where
			check(Vector2(moved.x, moved.z).length() < 0.15 and absf(moved.y) < 0.4 and main.player.is_on_floor(), "%s: %s is free ground: %s" % [title, main.square.to_local(where), moved])
		await _close(main)
	LobbySketch.wanted = ""
	_finish()
