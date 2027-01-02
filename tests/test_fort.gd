extends TestCase
## The fort of the open world: its walls stop who walks and its gate lets him in, its watches come one after the other, and once free
## it stays free, heals, keeps the hero who falls and takes him to other places.

func _open(is_free: bool = false) -> Main:
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(2)
	Session.reset()
	Session.is_saving = false
	Session.forts.assign([Fort.ID] if is_free else [])
	main._enter_world(false)
	if is_free != (main.expedition.fort.state == Fort.State.FREE):
		failures.append("the fort did not open as the match says")
	main.expedition.herds.set_physics_process(false)
	main.expedition.battles.is_off = true
	await wait_ticks(5)
	return main


func _close(main: Main) -> void:
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.reset()


func _stand(main: Main, plan: Vector2) -> void:
	var at: Vector2 = FortPlan.spot(plan)
	(main.field as OpenWorld).prepare(at)
	main.player.respawn(main.field.ground_point(at.x, at.y) + Vector3.UP * 0.05)
	main.player._hurt_safe = 0


func _until(limit: int, done: Callable) -> bool:
	for i: int in limit:
		if done.call():
			return true
		await wait_ticks(1)
	return done.call()


func test_the_plan_goes_there_and_back() -> void:
	for spot: Vector2 in [Vector2.ZERO, Vector2(5.0, -3.0), Vector2(-9.0, 14.0)]:
		check(FortPlan.local(FortPlan.spot(spot)).distance_to(spot) < 0.001, "the same place")
	check(FortPlan.is_inside(FortPlan.spot(Fort.FIRE)) and FortPlan.is_inside(FortPlan.spot(Fort.RISE_AT)), "the fire is inside")
	check(not FortPlan.is_inside(FortPlan.spot(Vector2(0.0, 14.0))), "the road is not")
	for place: Vector2 in Array(Secrets.PLACES) + Array(MageErrands.HERB_PLACES):
		check(place.distance_to(FortPlan.AT) > 40.0, "nothing else lives there")
	for pack: Array in Expedition.PACKS:
		check((pack[0] as Vector2).distance_to(FortPlan.AT) > SecretSite.LEAVES + 23.0, "no pack wakes in a fight for the fort")


## No wall and no thing of the yard is there.
func _is_open(plan: Vector2) -> bool:
	return FortPlan.outlines().all(func(outline: PackedVector2Array) -> bool: return not Geometry2D.is_point_in_polygon(plan, outline))


func test_nobody_rises_inside_a_wall() -> void:
	for watch: Array in Fort.WATCHES:
		for one: Array in watch:
			for i: int in 8:
				check(_is_open(one[1] + Vector2.from_angle(i * TAU / 8.0) * 0.6), "there is room at %s" % one[1])
	check(_is_open(Fort.RISE_AT), "and where the hero rises")


func test_the_walls_stop_and_the_gate_opens() -> void:
	var main: Main = await _open()
	_stand(main, Vector2(0.0, 20.0))
	await wait_ticks(4)
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var ray: Callable = func(from: Vector2, to: Vector2) -> bool:
		var a: Vector2 = FortPlan.spot(from)
		var b: Vector2 = FortPlan.spot(to)
		return not space.intersect_ray(PhysicsRayQueryParameters3D.create(main.field.ground_point(a.x, a.y) + Vector3.UP * 1.4, main.field.ground_point(b.x, b.y) + Vector3.UP * 1.4, 1)).is_empty()
	check(not ray.call(Vector2(0.0, 16.0), Vector2(0.0, 5.0)), "through the gate")
	check(not ray.call(Vector2(16.0, 0.2), Vector2(7.0, 0.2)), "through the breach")
	for way: Array in [[Vector2(-7.5, 15.0), Vector2(-7.5, 5.0)], [Vector2(-16.0, 1.0), Vector2(-6.0, 1.0)], [Vector2(2.0, -16.0), Vector2(2.0, -5.0)], [Vector2(16.0, 6.0), Vector2(7.0, 6.0)]]:
		check(ray.call(way[0], way[1]), "a wall at %s" % way[0])
	# and the paths of the enemies know it
	var paths: RID = main.get_world_3d().navigation_map
	for side: Vector2 in [Vector2(0.0, 18.0), Vector2(18.0, 0.0)]:
		var a: Vector2 = FortPlan.spot(side)
		var b: Vector2 = FortPlan.spot(Fort.RISE_AT)
		var goal: Vector3 = main.field.ground_point(b.x, b.y)
		# the map of the ways is made in another thread, some seconds after the pieces come
		var from: int = Time.get_ticks_msec()
		var way: PackedVector3Array = []
		while Time.get_ticks_msec() - from < 20000 and (way.size() < 2 or way[-1].distance_to(goal) > 1.5):
			await tree.physics_frame
			way = Ways.find(paths, main.field.ground_point(a.x, a.y), goal)
		check(way.size() > 1 and way[-1].distance_to(goal) <= 1.5, "there is a way in from %s" % side)
		for i: int in range(1, way.size()):
			for k: int in 8:
				var step: Vector3 = way[i - 1].lerp(way[i], k / 8.0)
				var plan: Vector2 = FortPlan.local(Vector2(step.x, step.z))
				check(_is_open(plan), "and it goes through nothing")
	await _close(main)


func test_three_watches_a_captain_and_then_it_is_free() -> void:
	var main: Main = await _open()
	var fort: Fort = main.expedition.fort
	main.player.hurtbox.guard = func(_hit: Hit) -> bool: return true
	check(main.expedition.missions().any(func(mission: Dictionary) -> bool: return mission.get("title", &"") == &"MISSION_FORT"), "it is asked for")
	check(fort.state == Fort.State.HELD and main.arena.alive_enemies() == 0, "quiet from far")
	_stand(main, Vector2(0.0, 22.0))
	for i: int in Fort.WATCHES.size():
		check(await _until(300, func() -> bool: return fort.watch_index == i and fort._to_come.is_empty()), "the watch %d comes" % (i + 1))
		if i == Fort.WATCHES.size() - 1:
			check(await _until(5, func() -> bool: return fort.captain != null), "with the captain")
		for foe: Enemy in fort.foes.filter(SecretSite.lives):
			foe.perish()
		await wait_ticks(2)
	check(await _until(30, func() -> bool: return fort.state == Fort.State.FREE), "and it is free")
	check(Session.forts == ([Fort.ID] as Array[StringName]), "for good")
	check(not main.expedition.missions().any(func(mission: Dictionary) -> bool: return mission.get("title", &"") == &"MISSION_FORT"), "nobody asks any more")
	check(main.arena.get_node(^"Pickups").get_children().any(func(one: Node) -> bool: return (one as Pickup).kind == Pickup.Kind.ITEM and (one as Pickup).item.rarity >= Rarity.RARE), "with its prize")
	await _close(main)


func test_who_leaves_finds_every_watch_again() -> void:
	var main: Main = await _open()
	var fort: Fort = main.expedition.fort
	_stand(main, Vector2(0.0, 22.0))
	await _until(120, func() -> bool: return fort.foes.size() == 4)
	_stand(main, Vector2(0.0, 75.0))
	check(await _until(20, func() -> bool: return fort.state == Fort.State.HELD and main.arena.alive_enemies() == 0), "they go back")
	check(fort.watch_index == -1, "from the first one")
	await _close(main)


func test_the_fire_heals_keeps_and_leads_away() -> void:
	var main: Main = await _open(true)
	var fort: Fort = main.expedition.fort
	check(main.expedition.map.marks.any(func(mark: Dictionary) -> bool: return mark["title"] == &"MAP_FORT"), "it is on the map")
	main.player.health.health = 10
	_stand(main, Fort.RISE_AT)
	main.player.health.health = 10
	_stand_near_fire(main)
	check(await _until(20, func() -> bool: return fort.near == &"FORT_TRAVEL"), "the key travels")
	check(main.player.health.health == main.player.health.max_health, "whole again")
	main.music.play(&"music_defeat")
	main.expedition._stand_up()
	check(main.music.song == &"music_camp", "the song of the fall ends")
	var here: Vector3 = main.field.to_local(main.player.global_position)
	check(FortPlan.is_inside(Vector2(here.x, here.z)), "who falls rises inside")
	_stand_near_fire(main)
	await _until(20, func() -> bool: return fort.near == &"FORT_TRAVEL")
	fort.use()
	check(main.screens.top() == main.travel_screen, "the places are shown")
	main.screens.close_all()
	main._travel(OpenWorld.START)
	fort.use()
	check(main._is_moving and main.screens.top() == null, "the key does nothing on the way")
	check(await _until(300, func() -> bool: return not main._is_moving), "he goes")
	here = main.field.to_local(main.player.global_position)
	check(Vector2(here.x, here.z).distance_to(OpenWorld.START) < 3.0, "and is there")
	await _close(main)


func _stand_near_fire(main: Main) -> void:
	_stand(main, Fort.FIRE + Vector2(0.0, 2.4))


func test_the_match_keeps_it() -> void:
	Session.reset()
	Session.forts.append(Fort.ID)
	var data: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	Session.reset()
	check(Session.forts.is_empty(), "a new match begins without it")
	Session.from_data(data)
	check(Session.forts == ([Fort.ID] as Array[StringName]), "and the saved one has it")
	data["forts"] = [3, "", "watch", "watch"]
	Session.from_data(data)
	check(Session.forts.size() == 1, "what makes no sense is left out")
	Session.reset()


func test_who_holds_it_grows_with_the_contracts() -> void:
	var lives: Array[int] = []
	for step: int in [0, QuestLine.index_of(&"guard")]:
		var main: Main = await _open()
		Session.quest.step = step
		_stand(main, Vector2(0.0, 22.0))
		check(await _until(120, func() -> bool: return main.expedition.fort.foes.size() == 4), "the first watch")
		lives.append(main.expedition.fort.foes[0].health.max_health)
		await _close(main)
	check(lives.size() == 2 and lives[1] > lives[0], "stronger after three contracts: %s" % [lives])
