extends TestCase
## The first stretch of the open world: the approved field is untouched, the pieces join without a gap, the enemies find their way
## and the small map shows only what was seen.

const OLD: String = "res://assets/map/field/height.res"
const NEW: String = "res://assets/map/world/"


func _open() -> Main:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(2)
	main.start_world()
	await wait_ticks(10)
	return main


func _close(main: Main) -> void:
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.reset()


func _floor(main: Main, at: Vector2) -> float:
	var top: Vector3 = main.field.to_global(Vector3(at.x, 90.0, at.y))
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 200.0, 1)
	# trunks and rocks are on the same layer: only the ground counts here
	for i: int in 8:
		var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			return INF
		if ((hit["collider"] as CollisionObject3D).shape_owner_get_shape(hit["collider"].shape_find_owner(hit["shape"]), 0)) is HeightMapShape3D:
			return hit["position"].y - main.field.global_position.y
		ray.from = hit["position"] + Vector3.DOWN * 0.02
	return INF


## A ray has no width and may pass exactly between two pieces, where no foot does: then the ground 1 mm to each side counts.
func _floor_at_joint(main: Main, at: Vector2) -> float:
	var there: float = _floor(main, at)
	if there != INF:
		return there
	var sides: Array[float] = []
	for off: Vector2 in [Vector2(-0.001, 0.0), Vector2(0.001, 0.0), Vector2(0.0, -0.001), Vector2(0.0, 0.001)]:
		sides.append(_floor(main, at + off))
	return INF if sides.count(INF) > 2 else sides.min()


## The map of the ways is made in another thread, some seconds after the pieces come. It is one for the whole program:
## until then it may still answer with the ground of the world that was closed before.
func _ways_are_ready(main: Main, places: Array[Vector2]) -> bool:
	var map: RID = main.get_world_3d().navigation_map
	var from: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 20000:
		await tree.physics_frame
		if places.all(func(at: Vector2) -> bool:
				var ground: Vector3 = main.field.ground_point(at.x, at.y)
				return NavigationServer3D.map_get_closest_point(map, ground).distance_to(ground) < 2.0 \
						and NavigationServer3D.map_get_closest_point_owner(map, ground) in NavigationServer3D.map_get_regions(map)):
			return true
	return false


func test_the_field_is_the_same_to_the_last_bit() -> void:
	var old: PackedFloat32Array = (load(OLD) as Texture2D).get_image().get_data().to_float32_array()
	var new: PackedFloat32Array = (load(NEW + "height.res") as Texture2D).get_image().get_data().to_float32_array()
	check(old.size() == 513 * 513 and new.size() == 513 * 769, "both images are whole")
	check(new.slice(0, old.size()) == old, "every height of the field is the one that was approved")


func test_pieces_join_and_come_and_go() -> void:
	var main: Main = await _open()
	var world: OpenWorld = main.field
	check(world.pieces.size() >= 4, "the pieces around the start are there")
	# it stands still while everything is measured
	world.set_process(false)
	for z: int in range(0, 4):
		world.prepare(Vector2(0.0, 576.0 + z * 128.0))
	for z: int in range(0, 4):
		world.prepare(Vector2(-200.0, 576.0 + z * 128.0))
		world.prepare(Vector2(200.0, 576.0 + z * 128.0))
	check(world.pieces.size() == 16, "all of them can stand together")
	await tree.physics_frame
	await tree.physics_frame
	# The ground is made of triangles and height() is smooth between its points: they may be 0.12 m apart where there is no step at all.
	# So the step is measured from one side of the line to the other.
	var step: float = 0.0
	var off_ground: float = 0.0
	var spots: Array[Array] = []
	for line: float in [512.0, 640.0, 768.0, 896.0]:
		for x: int in range(-240, 241, 12):
			spots.append([Vector2(x + 0.3, line), Vector2(0.0, 0.02)])
	for line: float in [-128.0, 0.0, 128.0]:
		for z: int in range(520, 1010, 12):
			spots.append([Vector2(line, z + 0.3), Vector2(0.02, 0.0)])
	for spot: Array in spots:
		var at: Vector2 = spot[0]
		var before: float = _floor(main, at - spot[1])
		var after: float = _floor(main, at + spot[1])
		# on the walls of the valley 4 cm ahead are already 9 cm higher
		var climbs: float = absf(world.height(at.x + spot[1].x, at.y + spot[1].y) - world.height(at.x - spot[1].x, at.y - spot[1].y))
		step = maxf(step, maxf(absf(before - after), absf(_floor_at_joint(main, at) - before)) - climbs)
		off_ground = maxf(off_ground, absf(before - world.height(at.x, at.y)))
	check(step < 0.06, "no gap and no step where they meet: %.3f m" % step)
	check(off_ground < 0.2, "and it is the ground of the image: %.3f m" % off_ground)
	world.set_process(true)
	for i: int in 40:
		await tree.process_frame
	check(world.pieces.size() < 16, "the far ones go away")
	await _close(main)


func test_enemies_cross_the_joints() -> void:
	var main: Main = await _open()
	var world: OpenWorld = main.field
	# or it takes away the pieces that are far from the hero
	world.set_process(false)
	for z: int in range(0, 4):
		world.prepare(Vector2(0.0, 576.0 + z * 128.0))
	# one place in each of the five pieces that the ways below cross: they do not come all together
	check(await _ways_are_ready(main, [Vector2(-28, 625), Vector2(-22, 750), Vector2(12, 690), Vector2(-20, 800), Vector2(34, 850)]), "the map of the ways is made")
	var map: RID = main.get_world_3d().navigation_map
	for pair: Array in [[Vector2(-28, 625), Vector2(-14, 660)], [Vector2(-22, 750), Vector2(-20, 800)], [Vector2(12, 690), Vector2(10, 735)], [Vector2(-18, 800), Vector2(34, 850)], [Vector2(-9, 655), Vector2(8, 684)]]:
		var from: Vector3 = world.ground_point(pair[0].x, pair[0].y)
		var to: Vector3 = world.ground_point(pair[1].x, pair[1].y)
		var path: PackedVector3Array = Ways.find(map, from, to)
		check(path.size() > 1 and path[-1].distance_to(to) < 2.5, "a way from %s to %s" % pair)
	# behind the wall of the ruin, which has its door at x = 40: the way goes through the door
	var out: Vector3 = world.ground_point(34.0, 877.0)
	var inside: Vector3 = world.ground_point(34.0, 864.0)
	var around: PackedVector3Array = Ways.find(map, inside, out)
	var long: float = 0.0
	for i: int in range(1, around.size()):
		long += around[i].distance_to(around[i - 1])
	check(around.size() > 2 and long > 14.5 and around[-1].distance_to(out) < 2.5, "the wall is walked around: %.1f m" % long)
	await _close(main)


func test_packs_wake_once_and_the_chest_waits() -> void:
	var main: Main = await _open()
	var way: Expedition = main.expedition
	var world: OpenWorld = main.field
	check(main.arena.alive_enemies() == 0, "nobody at the start")
	# one of the bells stands in the place of this pack
	way.sites[0].free()
	way.sites.erase(0)
	world.prepare(Expedition.CAMP)
	main.player.respawn(world.ground_point(Expedition.CAMP.x + 3.0, Expedition.CAMP.y))
	await wait_ticks(5)
	check(way.has_rested, "the fire keeps the hero")
	world.prepare(Expedition.PACKS[0][0])
	main.player.respawn(world.ground_point(-20.0, 772.0))
	await wait_ticks(5)
	check(main.arena.alive_enemies() == 4, "the first pack rises")
	main.player.health.damage(100000000)
	for i: int in 400:
		await wait_ticks(1)
		if not main.player.is_dead():
			break
	check(not main.player.is_dead(), "he stands up again")
	check(world.to_local(main.player.global_position).distance_to(world.to_local(world.ground_point(Expedition.CAMP.x, Expedition.CAMP.y))) < 6.0, "beside the fire")
	check(not way.beaten[0] and way.packs[0].is_empty(), "the pack is whole again")
	world.prepare(Expedition.PACKS[0][0])
	main.player.respawn(world.ground_point(-20.0, 772.0))
	await wait_ticks(5)
	for enemy: Enemy in way.packs[0]:
		enemy.hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
	for i: int in 120:
		await wait_ticks(1)
		if way.beaten[0]:
			break
	check(way.beaten[0], "the first pack falls")
	check(not way.has_opened, "the chest waits for the second one")
	check(Session.missions.done.get(&"packs", 0) == 1 and Session.missions.done.get(&"slay", 0) == 4, "the board counts the pack and who was in it")
	way._back_in[0] = 0.0
	await wait_ticks(5)
	check(way.beaten[0], "nobody comes back in front of the hero")
	world.prepare(Expedition.CAMP)
	main.player.respawn(world.ground_point(Expedition.CAMP.x, Expedition.CAMP.y))
	await wait_ticks(5)
	check(not way.beaten[0] and way.packs[0].is_empty(), "far from him, the pack is back")
	var wave: int = Session.wave
	way._beat(0)
	check(Session.wave == wave, "who comes back does not make the world harder")
	await _close(main)


## Each pack stands on dry ground, and its enemies find the way to a hero that comes near.
func test_every_pack_has_ground_and_a_way_out() -> void:
	var main: Main = await _open()
	main.expedition.set_physics_process(false)
	var world: OpenWorld = main.field
	var map: RID = main.get_world_3d().navigation_map
	var road: PackedVector2Array = (load("res://assets/map/world/road.res") as Curve2D).get_baked_points()
	for i: int in Expedition.PACKS.size():
		var home: Vector2 = Expedition.PACKS[i][0]
		check(home == OpenWorld.keep_in(home, home), "pack %d is inside the land" % i)
		for j: int in i:
			check(home.distance_to(Expedition.PACKS[j][0]) > 45.0, "packs %d and %d are apart" % [i, j])
		var near: Vector2 = Vector2.INF
		for p: Vector2 in road:
			# before this it is still the field, where the enemies do not walk
			if p.y > 520.0 and (near == Vector2.INF or p.distance_to(home) < near.distance_to(home)):
				near = p
		# between the two, so that the pieces of both are there
		var middle: Vector2 = (home + near) * 0.5
		world.prepare(middle)
		main.player.respawn(world.ground_point(middle.x, middle.y))
		check(await _ways_are_ready(main, [home, near]), "there are ways at pack %d" % i)
		var to: Vector3 = world.ground_point(near.x, near.y)
		var path: PackedVector3Array = NavigationServer3D.map_get_path(map, world.ground_point(home.x, home.y), to, true)
		check(path.size() > 1 and path[-1].distance_to(to) < 2.0, "pack %d is reached from the road" % i)
	await _close(main)


func test_nobody_leaves_the_land() -> void:
	check(OpenWorld.keep_in(Vector2(0, 600), Vector2(0, 600)) == Vector2(0, 600), "inside is free")
	check(OpenWorld.keep_in(Vector2(100, 511), Vector2(100, 509)) == Vector2(100, 511), "the joint is free")
	check(OpenWorld.keep_in(Vector2(300, 520), Vector2(300, 511)).y <= 512.0, "beside the stretch the field ends")
	check(OpenWorld.keep_in(Vector2(-300, 700), Vector2(-249, 700)).x >= -250.0, "the walls hold")
	check(OpenWorld.keep_in(Vector2(0, 1100), Vector2(0, 1010)).y <= 1018.0, "and the end too")


func test_the_small_map_shows_what_was_seen() -> void:
	var main: Main = await _open()
	var map: MiniMap = main.expedition.map
	for i: int in 3:
		await tree.process_frame
	check(map.visible and map.size == MiniMap.SIZE, "it is on the screen")
	check(map.known(OpenWorld.START) > 0.9, "around the hero it is known")
	check(map.known(Expedition.RUIN) < 0.05, "the ruin is not")
	var middle: Vector2 = map.to_map(OpenWorld.START)
	check(middle.distance_to(Vector2(MiniMap.SIZE.x * 0.5, MiniMap.HERO_DOWN)) < 8.0, "the hero is in the middle: %s" % middle)
	check(map.to_map(OpenWorld.START + map.looks_to() * 20.0).y < middle.y - 10.0, "what he sees ahead is up")
	check(map.to_map(OpenWorld.START - map.looks_to() * 400.0).y > middle.y, "and what is behind is down")
	check(MiniMap.to_edge(Vector2(9000, -50), 19.0).x <= MiniMap.SIZE.x - 18.0, "what is far waits at the edge")
	var route: Vector2 = map.route()
	check(route.x < 510.0 and not map.goals.is_empty() and absf(route.y - map.goals[0].y) < 16.0, "the gold way goes from him to the first mission: %s" % route)
	var press: InputEventAction = InputEventAction.new()
	press.action = &"map"
	press.pressed = true
	main._unhandled_input(press)
	check(main.screens.top() == main.map_screen and tree.paused, "M opens the large map, and the game waits")
	await tree.process_frame
	main._unhandled_input(press)
	check(main.screens.top() == null and not tree.paused, "and closes it")
	var arrow: InputEventJoypadButton = InputEventJoypadButton.new()
	arrow.button_index = JOY_BUTTON_DPAD_DOWN
	arrow.pressed = true
	main._unhandled_input(arrow)
	check(main.screens.top() == null, "on the controller the arrow alone is of the flasks")
	Input.action_press(&"pad_shift")
	main._unhandled_input(arrow)
	Input.action_release(&"pad_shift")
	check(main.screens.top() == main.map_screen, "with the button of the zoom it is the map")
	main.screens.back()
	await _close(main)


## All of a pack in the same picture stopped it.
func test_a_pack_rises_one_by_one_and_may_be_called_off() -> void:
	var main: Main = await _open()
	var world: OpenWorld = main.field
	var at: Vector3 = main.arena.to_local(world.ground_point(4.0, 520.0))
	var pack: Array = []
	var scenes: Array[PackedScene] = [Arena.THIEF, Arena.THIEF, Arena.THIEF]
	main.arena.raise_pack(pack, scenes, [at, at + Vector3.RIGHT * 2.0, at + Vector3.LEFT * 2.0])
	check(pack.size() == 1 and main.arena.is_rising(pack), "only the first one at once")
	await wait_ticks(3)
	check(pack.size() == 3 and not main.arena.is_rising(pack), "then all of them")
	var other: Array = []
	main.arena.raise_pack(other, scenes, [at, at, at])
	main.arena.forget_pack(other)
	await wait_ticks(3)
	check(other.size() == 1, "who did not rise yet stays away")
	await _close(main)


## The relief is steep only where nobody has to be: around everything with a fixed place the ground is still easy.
func test_the_relief_leaves_the_places_alone() -> void:
	var relief: GDScript = load("res://tools/world_relief.gd")
	var image: Image = (load(NEW + "height.res") as Texture2D).get_image()
	var heights: PackedFloat32Array = image.get_data().to_float32_array()
	var worst: float = 0.0
	var where: Vector3 = Vector3.ZERO
	for place: Vector3 in relief.places():
		# these three fires were always on the edge of a cliff, before the relief too
		if Vector2(place.x, place.y) in [Vector2(238, 634), Vector2(-232, 954), Vector2(28, 982)] and place.z < 12.0:
			continue
		for z: int in range(-3, 4):
			for x: int in range(-3, 4):
				var at: Vector2i = Vector2i((Vector2(place.x, place.y) + Vector2(512, 512)) / 2.0) + Vector2i(x, z)
				if at.y < 257 or at.y > 766:
					continue
				var steep: float = Vector2(image.get_pixel(at.x + 1, at.y).r - image.get_pixel(at.x - 1, at.y).r, image.get_pixel(at.x, at.y + 1).r - image.get_pixel(at.x, at.y - 1).r).length() / 4.0
				if steep > worst:
					worst = steep
					where = place
	check(worst < 0.78, "nobody stands on a cliff: %.2f at %s" % [worst, where])
	# before the relief there were 345
	var shut: int = relief.traps(heights, 512).size()
	check(shut < 60, "the hero walks out of wherever he falls: %d places" % shut)
	# there were 497 pyramids, left by the rain that carves the land
	var sharp: int = load("res://tools/relief_spikes.gd").report("test", heights)
	check(sharp < 10, "the tops are round: %d needles" % sharp)


## No tree, stump or fallen trunk on the road, nor in the middle of a place where somebody fights or rests.
func test_the_plants_leave_the_fights_open() -> void:
	var relief: GDScript = load("res://tools/world_relief.gd")
	var road: PackedVector2Array = (load(NEW + "road.res") as Curve2D).get_baked_points()
	var trunks: int = 0
	for z: int in 4:
		for x: int in 4:
			var piece: Node3D = (load(NEW + "piece_%d_%d.scn" % [x, z]) as PackedScene).instantiate()
			for shape: CollisionShape3D in piece.find_children("*", "CollisionShape3D", true, false):
				if not shape.shape is CylinderShape3D:
					continue
				trunks += 1
				var at: Vector2 = Vector2(shape.position.x, shape.position.z)
				for p: Vector2 in road:
					if p.distance_to(at) < 3.5:
						check(false, "a trunk on the road at %s" % at)
						break
				for place: Vector3 in relief.places():
					if at.distance_to(Vector2(place.x, place.y)) < place.z * 0.45:
						check(false, "a trunk at %s, in the middle of %s" % [at, place])
			piece.free()
	check(trunks > 1500, "the wood is there: %d trunks" % trunks)


## From the camp the enemies reach the fires of the valley. The other five stand on high ground, where only the hero climbs: the map
## never had a way for enemies there.
func test_the_fires_of_the_valley_are_reached() -> void:
	var main: Main = await _open()
	main.expedition.set_physics_process(false)
	var world: OpenWorld = main.field
	world.set_process(false)
	for z: int in 4:
		for x: int in 4:
			world.prepare(OpenWorld.rect_of(Vector2i(x, z)).get_center())
	var fires: Array[Vector2] = WorldFires.FIRES
	check(await _ways_are_ready(main, fires), "the map of the ways is made")
	var map: RID = main.get_world_3d().navigation_map
	var from: Vector3 = world.ground_point(fires[0].x, fires[0].y)
	for fire: Vector2 in [Vector2(-22, 640), Vector2(108, 790), Vector2(-94, 798)]:
		var to: Vector3 = world.ground_point(fire.x, fire.y)
		# all the pieces and no limit: the search of the game only looks near
		var asks: NavigationPathQueryParameters3D = NavigationPathQueryParameters3D.new()
		asks.map = map
		asks.start_position = from
		asks.target_position = to
		asks.path_search_max_polygons = 0
		var found: NavigationPathQueryResult3D = NavigationPathQueryResult3D.new()
		NavigationServer3D.query_path(asks, found)
		var path: PackedVector3Array = found.path
		check(path.size() > 0 and path[-1].distance_to(to) < 3.0, "the fire at %s: %.1f m away" % [fire, path[-1].distance_to(to) if path.size() > 0 else INF])
	await _close(main)
