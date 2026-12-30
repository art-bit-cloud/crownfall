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
	var worst: float = 0.0
	for line: float in [512.0, 640.0, 768.0, 896.0]:
		for x: int in range(-240, 241, 12):
			for off: float in [-0.05, 0.0, 0.05]:
				worst = maxf(worst, absf(_floor(main, Vector2(x + 0.3, line + off)) - world.height(x + 0.3, line + off)))
	for line: float in [-128.0, 0.0, 128.0]:
		for z: int in range(520, 1010, 12):
			for off: float in [-0.05, 0.0, 0.05]:
				worst = maxf(worst, absf(_floor(main, Vector2(line + off, z + 0.3)) - world.height(line + off, z + 0.3)))
	check(worst < 0.12, "no gap and no step where they meet: %.3f m" % worst)
	world.set_process(true)
	for i: int in 40:
		await tree.process_frame
	check(world.pieces.size() < 16, "the far ones go away")
	await _close(main)


func test_enemies_cross_the_joints() -> void:
	var main: Main = await _open()
	var world: OpenWorld = main.field
	for z: int in range(0, 4):
		world.prepare(Vector2(0.0, 576.0 + z * 128.0))
	await wait_ticks(20)
	var map: RID = main.get_world_3d().navigation_map
	for pair: Array in [[Vector2(-28, 625), Vector2(-14, 660)], [Vector2(-22, 750), Vector2(-20, 800)], [Vector2(12, 690), Vector2(10, 735)], [Vector2(-18, 800), Vector2(34, 850)], [Vector2(-9, 655), Vector2(8, 684)]]:
		var from: Vector3 = world.ground_point(pair[0].x, pair[0].y)
		var to: Vector3 = world.ground_point(pair[1].x, pair[1].y)
		var path: PackedVector3Array = NavigationServer3D.map_get_path(map, from, to, true)
		check(path.size() > 1 and path[-1].distance_to(to) < 2.5, "a way from %s to %s" % pair)
	# behind the wall of the ruin: the way goes around it
	var out: Vector3 = world.ground_point(40.0, 877.0)
	var inside: Vector3 = world.ground_point(40.0, 864.0)
	var around: PackedVector3Array = NavigationServer3D.map_get_path(map, inside, out, true)
	var long: float = 0.0
	for i: int in range(1, around.size()):
		long += around[i].distance_to(around[i - 1])
	check(around.size() > 2 and long > 16.0, "the wall is walked around: %.1f m" % long)
	await _close(main)


func test_packs_wake_once_and_the_chest_waits() -> void:
	var main: Main = await _open()
	var way: Expedition = main.expedition
	var world: OpenWorld = main.field
	check(main.arena.alive_enemies() == 0, "nobody at the start")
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
	check(map.visible and map.size.x == MiniMap.SIDE, "it is on the screen")
	check(map.known(OpenWorld.START) > 0.9, "around the hero it is known")
	check(map.known(Expedition.RUIN) < 0.05, "the ruin is not")
	var middle: Vector2 = map.to_map(OpenWorld.START)
	check(middle.distance_to(Vector2.ONE * MiniMap.SIDE * 0.5) < 4.0, "the hero is in the middle")
	check(map.to_map(OpenWorld.START + Vector2(0, -20)).y < middle.y, "the north is up")
	await _close(main)
