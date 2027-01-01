extends "res://tests/test_square.gd"
## The two sketches of the new square keep the rules of the square: birth, mirror, portal, hunt and back, and nobody falls out.

## By sketch: places from the birth to the portal.
var roads: Dictionary[String, Array] = {
	"cathedral": [Vector3(0, 0, 16), Vector3(3.5, 0, 2), Vector3(1, 0, -10), Vector3(0, 3, -18), Vector3(0, 3, -19.9)],
	"courtyard": [Vector3(3, 0, 13), Vector3(7, 0, 0), Vector3(8.5, 0, -6), Vector3(8.5, 4, -17), Vector3(8.5, 8, -28), Vector3(8.5, 8, -29.9)],
	"court": [Vector3(3, 0, 13), Vector3(4.5, 0, 2), Vector3(8.5, 0, -6), Vector3(8.5, 4, -17), Vector3(8.5, 8, -28), Vector3(8.5, 8, -29.9)],
}


func test_the_whole_way_and_back() -> void:
	for title: String in roads:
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
	for title: String in roads:
		LobbySketch.wanted = title
		_empty_folder()
		var main: Main = await _open_game()
		main._begin_new(Session.CLASSES[0])
		await _until(_in_square.bind(main))
		var square: LobbySketch = main.square
		var places: Array[Vector3] = [square.born, square.stands[&"portal"], roads[title][1]]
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
	for title: String in roads:
		LobbySketch.wanted = title
		_empty_folder()
		var main: Main = await _open_game()
		main._begin_new(Session.CLASSES[0])
		await _until(_in_square.bind(main))
		var ticks: int = 0
		for place: Vector3 in roads[title]:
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
	for title: String in roads:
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


## Born over the court, the hero comes down the steps on his feet, and goes up the others without stopping.
func test_the_steps_of_the_court_do_not_stop_anybody() -> void:
	LobbySketch.wanted = "court"
	_empty_folder()
	var main: Main = await _open_game()
	main._begin_new(Session.CLASSES[0])
	await _until(_in_square.bind(main))
	for road: Array in [[Vector3(-1.5, 3, 24), Vector3(-1.5, 0, 13.5)], [Vector3(9, 3, 24), Vector3(9, 0, 12)], [Vector3(4.6, 8, -28), Vector3(4.6, 0, -5)], [Vector3(12.6, 0, -5), Vector3(12.6, 8, -28)]] as Array[Array] + _to_the_shops(main.square):
		main.player.global_position = main.square.to_global((road[0] as Vector3) + Vector3.UP * 0.2)
		main.player.reset_physics_interpolation()
		await wait_ticks(20)
		var goal: Vector3 = main.square.to_global(road[1])
		var in_air: int = 0
		var stopped: int = 0
		for i: int in 600:
			var way: Vector3 = goal - main.player.global_position
			way.y = 0.0
			if way.length() < 0.5:
				break
			main.camera_rig._yaw = ViewMath.facing_yaw(way)
			Input.action_press(&"move_forward", 1.0)
			var before: Vector3 = main.player.global_position
			await wait_ticks(1)
			in_air += 0 if main.player.is_on_floor() else 1
			stopped += 1 if i > 20 and before.distance_to(main.player.global_position) < 0.01 else 0
		Input.action_release(&"move_forward")
		check(main.player.global_position.distance_to(goal) < 1.0 and in_air < 12 and stopped < 5, "%s: ends at %s, %d ticks in the air, %d stopped" % [road, main.square.to_local(main.player.global_position), in_air, stopped])
	await _close(main)
	LobbySketch.wanted = ""
	_finish()


## From the middle of the court to each keeper, up the step of the arcade.
func _to_the_shops(square: LobbySketch) -> Array[Array]:
	var roads: Array[Array] = []
	for id: StringName in [&"forge", &"mirror", &"merchant", &"board"] as Array[StringName]:
		var place: Vector3 = square.stands[id]
		var start: Vector3 = place + square.to_local(square.global_position + square.spot_view(id)) * 5.0
		roads.append([Vector3(start.x, 0.0, start.z), place])
	return roads


## From the birth, step by step in every direction: all that the feet can reach in the court has a floor, and no gap in the walls lets anybody out.
func test_the_court_is_closed() -> void:
	const STEP: float = 0.25
	var court: Node3D = (load(LobbySketch.SKETCHES["court"]) as PackedScene).instantiate()
	var stands: Dictionary = court.get("stands")
	court.set_script(null)
	tree.root.add_child(court)
	await wait_ticks(4)
	var space: PhysicsDirectSpaceState3D = court.get_world_3d().direct_space_state
	var body: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = 0.34
	body.shape = ball
	body.collision_mask = 1
	var seen: Dictionary[Vector3i, bool] = {}
	var open: Array[Vector3] = [Vector3(3.0, 3.0, 26.0)]
	var holes: Array[Vector3] = []
	while not open.is_empty():
		var here: Vector3 = open.pop_back()
		var key: Vector3i = Vector3i(roundi(here.x / STEP), roundi(here.y * 2.0), roundi(here.z / STEP))
		if seen.has(key):
			continue
		seen[key] = true
		for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK] as Array[Vector3]:
			var next: Vector3 = here + way * STEP
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(next + Vector3.UP * 0.5, next + Vector3.DOWN * 12.0, 1))
			var floor_at: float = here.y if hit.is_empty() else (hit["position"] as Vector3).y
			body.transform = Transform3D(Basis.IDENTITY, Vector3(next.x, maxf(floor_at, here.y) + 0.9, next.z))
			if floor_at - here.y > 0.3 or not space.intersect_shape(body, 1).is_empty():
				continue
			if hit.is_empty():
				holes.append(next)
				continue
			open.append(Vector3(next.x, floor_at, next.z))
	check(holes.is_empty(), "ways out: %s" % [holes])
	for id: StringName in stands:
		var place: Vector3 = stands[id]
		check(seen.keys().any(func(key: Vector3i) -> bool: return Vector3(key.x * STEP, key.y * 0.5, key.z * STEP).distance_to(place) < 0.7), "%s can be reached" % id)
	court.queue_free()
	await wait_ticks(2)
