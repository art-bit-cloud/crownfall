extends TestCase
## What happens by itself between the contracts of the Bispo de Cera: the church, the inquisitor, the catacombs and the bells.


func _open(quest: StringName) -> Main:
	seed(3)
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(2)
	main.start_world()
	Session.reset()
	Session.quest.step = QuestLine.index_of(quest)
	for index: int in main.expedition.sites:
		main.expedition.sites[index].free()
	main.expedition.sites.clear()
	main.expedition._place_quest()
	main.player.has_controls = false
	main.player.health.setup(10000000)
	await wait_ticks(5)
	return main


func _close(main: Main) -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	main.queue_free()
	await wait_ticks(3)
	Session.reset()


func _put(main: Main, at: Vector2) -> void:
	main.field.prepare(at)
	main.player.respawn(main.field.ground_point(at.x, at.y) + Vector3.UP * 0.1)
	main.player.health.setup(10000000)
	await wait_ticks(4)


func _beat_all(site: QuestSite) -> void:
	for foe: Variant in site.foes:
		if is_instance_valid(foe) and (foe as Enemy).is_alive():
			(foe as Enemy).perish()
	await wait_ticks(4)


func test_every_step_has_its_words_and_its_picture() -> void:
	for step: Dictionary in QuestLine.STEPS:
		check(ResourceLoader.exists("res://assets/ui/quest/%s.png" % step["id"]), "a picture of %s" % step["id"])
		for key: StringName in [step["title"], step["about"]]:
			check(TranslationServer.translate(key) != key, "words of %s" % key)
		if step.get("is_event", false):
			var call_key: StringName = StringName("%s_CALL" % step["title"])
			check(TranslationServer.translate(call_key) != call_key, "words of %s" % call_key)


func test_an_old_save_goes_on_at_the_same_contract() -> void:
	for id: String in ["bells", "candles", "wax", "guard", "bishop"]:
		var line: QuestLine = QuestLine.from_data({"step": id, "done": 0})
		check(line.id() == StringName(id) and line.done == 0, "%s is kept" % id)
	var levels: Array[int] = []
	for id: StringName in [&"bells", &"candles", &"wax", &"guard", &"bishop"] as Array[StringName]:
		var line: QuestLine = QuestLine.new()
		line.step = QuestLine.index_of(id)
		levels.append(line.raised())
	check(str(levels) == "[0, 2, 4, 6, 8]", "only contracts raise the enemies: %s" % str(levels))


func test_a_contract_pays_in_the_field_and_the_church_burns() -> void:
	var main: Main = await _open(&"bells")
	check(main.expedition.church != null and main.expedition.event == null, "the church stands before anything happens")
	Session.quest.done = 3
	var gold: int = Session.gold
	main.expedition._call_event()
	check(Session.gold > gold and Session.quest.id() == &"church" and main.expedition.event is ChurchSite, "paid, and invaded at once")
	await _close(main)


func test_the_story_is_far_from_the_way_in() -> void:
	check(Church.AT.distance_to(OpenWorld.START) > 300.0 and Expedition.CATACOMB.distance_to(OpenWorld.START) > 250.0, "church and catacombs")
	for id: StringName in Expedition.QUEST_PACKS:
		for index: int in Expedition.QUEST_PACKS[id]:
			check(Expedition.PACKS[index][0].distance_to(OpenWorld.START) > 110.0, "%s, place %d" % [id, index])


func test_the_church_is_saved() -> void:
	var main: Main = await _open(&"church")
	var site: ChurchSite = main.expedition.event
	var yard: Vector3 = main.field.to_local(main.expedition.church.yard())
	await _put(main, Vector2(yard.x, yard.z))
	check(site.is_awake, "they are there when he comes")
	# one fire goes out with him beside it
	var first: Vector3 = main.field.to_local(site._fires[0].global_position)
	await _put(main, Vector2(first.x, first.z))
	await wait_ticks(ChurchSite.DOUSE + 10)
	check(not site._fires[0].is_lit and site.share < 1.0, "he puts a fire out, and the church loses meanwhile")
	for wave: int in ChurchSite.WAVES.size():
		for i: int in 200:
			if site._wave >= wave and not site.foes.is_empty():
				break
			await wait_ticks(1)
		check(site._wave == wave, "wave %d comes" % wave)
		await _beat_all(site)
	check(Session.quest.id() == &"church" and not Session.quest.is_done(), "not while something burns")
	for blaze: ChurchSite.Blaze in site._fires:
		blaze.burn(false)
	await wait_ticks(6)
	check(Session.quest.is_done() and main.expedition.event == null, "saved")
	check(Church.state_now() == Church.State.SAVED, "and it stays so")
	await _close(main)


func test_the_church_can_be_lost_and_tried_again() -> void:
	var main: Main = await _open(&"church")
	var site: ChurchSite = main.expedition.event
	var yard: Vector3 = main.field.to_local(main.expedition.church.yard())
	await _put(main, Vector2(yard.x, yard.z))
	site.share = 0.0001
	await wait_ticks(6)
	check(not site.is_awake and not Session.quest.is_done() and site._wait > 0, "lost, and they go")
	site._wait = 0
	await wait_ticks(6)
	check(site.is_awake and site.share > 0.9, "they come back and so does he")
	await _close(main)


func test_the_inquisitor_finds_the_hero_three_times() -> void:
	var main: Main = await _open(&"inquisitor")
	var site: HunterSite = main.expedition.event
	await _put(main, Vector2(2.0, 560.0))
	main.player.has_controls = true
	site._left = 2
	await wait_ticks(60)
	check(not site.is_awake and main.expedition._told_quest()["at"] == Expedition.FORD, "not near the way in, and the map calls him farther")
	main.player.has_controls = false
	await _put(main, Vector2(-14.0, 745.0))
	check(not site.is_awake, "nobody at first")
	var last: int = 0
	for meeting: int in 3:
		main.arena.clear_enemies()
		main.player.has_controls = true
		site._left = 2
		for i: int in 200:
			if site.is_awake:
				break
			await wait_ticks(1)
		main.player.has_controls = false
		check(site.is_awake and is_instance_valid(site.hunter), "he comes, meeting %d" % (meeting + 1))
		if not site.is_awake:
			break
		check(meeting == 0 or site.hunter.health.health < last, "with the life that he had left")
		last = site.hunter.health.health
		if meeting < 2:
			site.hunter.health.damage(site.hunter.health.max_health)
		else:
			site.hunter.perish()
		await wait_ticks(10)
		check(Session.quest.done == meeting + 1, "meeting %d counts" % (meeting + 1))
	check(Session.quest.is_done() and main.expedition.event == null, "the last time he falls")
	await _close(main)


func test_the_inquisitor_leaves_who_rests_alone() -> void:
	var main: Main = await _open(&"inquisitor")
	var site: HunterSite = main.expedition.event
	await _put(main, WorldFires.FIRES[0] + Vector2(2.6, 1.6))
	main.player.has_controls = true
	site._left = 2
	await wait_ticks(60)
	check(not site.is_awake, "not beside a fire")
	await _close(main)


func test_the_catacombs_from_the_way_down_to_the_lobby() -> void:
	var main: Main = await _open(&"catacomb")
	check(main.expedition.descent != null, "the way down is open")
	await _put(main, Expedition.CATACOMB)
	check(main.expedition.is_at_catacomb, "he is at it")
	main._leave_field()
	main.enter_catacomb()
	await wait_ticks(5)
	var walk: CatacombWalk = main.catacomb_walk
	main.player.health.setup(10000000)
	check(main.catacomb != null and main.expedition == null and walk.room == 0, "inside")
	for room: int in 3:
		check(walk.room == room, "room %d" % room)
		main.player.respawn(main.catacomb.to_global(Vector3(0.0, 0.1, Catacomb.ROOMS[room].x)))
		await wait_ticks(40)
		check(walk.site.is_awake, "room %d wakes" % room)
		if room == 1:
			# he falls, and stands up before the same room with the others still beaten
			walk._stand_up()
			await wait_ticks(4)
			check(walk.room == 1 and not walk.site.is_awake, "he stands up before this room")
			check(main.player.global_position.distance_to(main.catacomb.to_global(walk.rise_at())) < 1.0, "at its door")
		walk.site._finish()
		main.arena.clear_enemies()
		await wait_ticks(6)
	check(walk.is_won and Session.quest.is_done(), "the keeper fell")
	main.player.respawn(main.catacomb.to_global(Catacomb.CHEST + Vector3.UP * 0.1))
	await wait_ticks(6)
	check(walk.has_opened, "the chest")
	main.player.respawn(main.catacomb.to_global(Catacomb.EXIT + Vector3(0.0, 0.1, 1.0)))
	await wait_ticks(6)
	check(walk.is_at_gate, "the way out")
	ResourceLoader.load_threaded_request(main._square_scene())
	main._go_home()
	for i: int in 600:
		if main.is_in_square and not main._is_moving:
			break
		await wait_ticks(1)
	check(main.is_in_square and main.catacomb == null and main.catacomb_walk == null, "home")
	await _close(main)


func test_the_bells_ring_and_give_the_hero_back() -> void:
	var main: Main = await _open(&"guard")
	Session.quest.done = Session.quest.now()["need"]
	main.expedition._open_passage()
	main.player.has_controls = true
	main._ring_bells()
	await wait_ticks(30)
	check(main._is_moving and not main.hud.visible and not main.expedition.passage.visible, "he watches, and the way is closed")
	for i: int in 900:
		if not main._is_moving:
			break
		await wait_ticks(1)
	check(not main._is_moving and main.hud.visible and main.expedition.passage.visible, "the way is open and the hero is back")
	check(main.player.process_mode == Node.PROCESS_MODE_INHERIT and main.player.has_controls, "with his hands")
	await _close(main)
