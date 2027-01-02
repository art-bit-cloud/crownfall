extends TestCase
## The quests of the Bispo de Cera in the open world, his terrace, and what is kept of them.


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


## The hero beside the place, away from its middle.
func _go(main: Main, index: int, away: Vector2 = Vector2(5.0, 0.0)) -> QuestSite:
	var home: Vector2 = Expedition.PACKS[index][0] + away
	main.field.prepare(home)
	main.player.respawn(main.field.ground_point(home.x, home.y) + Vector3.UP * 0.1)
	main.player.health.setup(10000000)
	await wait_ticks(4)
	return main.expedition.sites.get(index)


func _beat_all(site: QuestSite) -> void:
	for foe: Variant in site.foes:
		if is_instance_valid(foe) and (foe as Enemy).is_alive():
			(foe as Enemy).perish()
	await wait_ticks(4)


func test_the_line_goes_one_step_at_a_time() -> void:
	var line: QuestLine = QuestLine.new()
	check(line.id() == &"bells" and not line.note(&"candles") and line.claim(1).is_empty(), "only the first, and nothing before it is done")
	for i: int in 5:
		line.note(&"bells")
	check(line.done == 3 and line.is_done(), "three bells")
	var again: QuestLine = QuestLine.from_data(line.to_data())
	check(again.step == 0 and again.is_done(), "the save keeps it")
	check(line.enemy_level() == 6, "the enemies go up as soon as it is done")
	check(line.calls_event() and line.claim(1)["gold"] == 120 and line.id() == &"church" and line.done == 0, "the church is invaded at once")
	check(line.is_event() and line.enemy_level() == 6, "the prize does not raise them twice")
	check(line.note(&"church") and line.is_done() and not line.calls_event() and line.enemy_level() == 6, "what happens by itself does not raise them")
	line.claim(1)
	again = QuestLine.from_data(line.to_data())
	check(again.id() == &"candles" and not again.is_event(), "the save keeps it")
	again = QuestLine.from_data({"step": "candles", "done": 0, "rest": 250.0})
	check(again.id() == &"candles", "a match that was waiting does not wait any more")
	line.step = QuestLine.index_of(&"guard")
	line.done = 1
	line.claim(1)
	check(line.id() == &"bishop", "the way to the bishop")
	line.step = QuestLine.STEPS.size()
	check(line.is_over() and QuestLine.from_data(line.to_data()).is_over() and line.now().is_empty(), "and it ends")
	check(QuestLine.from_data("x").step == 0 and QuestLine.from_data({"step": "no", "done": 9}).done == 0, "nonsense begins again")


func test_the_bell_calls_the_pack() -> void:
	var main: Main = await _open(&"bells")
	check(main.expedition.sites.size() == 3, "three bells in the wood")
	var site: QuestSite = await _go(main, 4)
	check(site.is_awake and site.foes.is_empty(), "first the bell")
	await wait_ticks(70)
	check(site.foes.size() == 3, "then the pack")
	await wait_ticks(120)
	check(site.litter.get_children().any(func(one: Node) -> bool: return one is WaxHand), "the bell again, and a hand after it")
	await _beat_all(site)
	check(Session.quest.done == 1 and main.expedition.beaten[4] and main.expedition.sites.size() == 2, "one bell is silent")
	check(Session.missions.done.get(&"packs", 0) == 1, "and it counts as a pack")
	await _close(main)


func test_the_candles_heal_until_they_are_out() -> void:
	var main: Main = await _open(&"candles")
	var site: CandleSite = await _go(main, 8)
	await wait_ticks(5)
	var guardian: Enemy = site._guardian
	check(site.burning().size() == 3, "three candles")
	guardian.health.damage(roundi(guardian.health.max_health * 0.6))
	var low: int = guardian.health.health
	await wait_ticks(90)
	check(guardian.health.health > low, "they heal him")
	for candle: WaxCandle in site.burning():
		candle.perish()
	await wait_ticks(2)
	low = guardian.health.health
	await wait_ticks(90)
	check(guardian.health.health <= low, "and without them nobody does")
	await _beat_all(site)
	check(Session.quest.id() == &"inquisitor" and main.expedition.event is HunterSite, "done, and somebody heard of it")
	await _close(main)


func test_the_pilgrim_is_freed_inside_the_ring() -> void:
	var main: Main = await _open(&"wax")
	var site: PilgrimSite = await _go(main, 0)
	await wait_ticks(30)
	var before: int = site._gone
	check(before > 0, "it melts with the hero there")
	await wait_ticks(40)
	check(site.foes.size() == 3, "the first pack")
	for foe: Enemy in site.foes:
		foe.process_mode = Node.PROCESS_MODE_DISABLED
	site.foes[0].global_position = site.global_position + Vector3(1.5, 0.0, 0.0)
	await wait_ticks(2)
	before = site._gone
	await wait_ticks(20)
	check(site.is_held and site._gone == before, "an enemy on him stops it")
	site._gone = PilgrimSite.LONG
	site._came = PilgrimSite.WAVES.size()
	await _beat_all(site)
	check(Session.quest.id() == &"catacomb" and main.expedition.descent != null and site.is_done, "free, and the way down opens under him")
	await wait_ticks(5)
	await _close(main)


func test_the_enemies_grow_with_the_contracts_and_not_with_the_packs() -> void:
	var main: Main = await _open(&"bells")
	var wave: int = Session.wave
	main.expedition._beat(1)
	check(Session.wave == wave, "a pack that falls does not make the next ones stronger")
	Session.quest.step = QuestLine.index_of(&"wax")
	main.expedition._raise(0)
	var strong: Array = main.expedition.packs[0]
	check(not strong.is_empty(), "the pack rises")
	var lowest: int = int(WorldAreas.at(Expedition.PACKS[0][0])["level"]) + Session.quest.raised()
	check(Session.quest.raised() == 4 and strong.all(func(one: Enemy) -> bool: return one.level >= lowest and one.level <= lowest + WorldAreas.SPREAD), "two contracts later all of them have four levels more")
	# and with the hero: who already stands stays as he was
	main.expedition._send_away(0)
	Session.level = 15
	main.expedition._raise(0)
	strong = main.expedition.packs[0]
	check(not strong.is_empty() and strong.all(func(one: Enemy) -> bool: return one.level >= 14 and one.level <= 16), "with a hero of level 15 they go from 14 to 16")
	check(WorldLevel.now() == 15 and absf(WorldLevel.health() - 1.84) < 0.01 and WorldLevel.gold(100) == 185 and WorldLevel.xp(100) == 214, "and the world pays more")
	await _close(main)


func test_far_away_the_quest_waits_whole() -> void:
	var main: Main = await _open(&"wax")
	var site: PilgrimSite = await _go(main, 0)
	await wait_ticks(60)
	await _go(main, 0, Vector2(0.0, -80.0))
	await wait_ticks(4)
	check(not site.is_awake and site.foes.is_empty() and site._gone == 0, "as before he came")
	await _close(main)


func test_the_guard_opens_the_way() -> void:
	var main: Main = await _open(&"guard")
	check(main.expedition.passage == null, "closed")
	var site: GuardSite = await _go(main, 9)
	await wait_ticks(5)
	site._guard.health.damage(roundi(site._guard.health.max_health * 0.55))
	await wait_ticks(5)
	check(site.burning().size() == 3, "at half of his life the candles take fire")
	await _beat_all(site)
	check(Session.quest.is_done() and main.expedition.passage != null, "open")
	await _go(main, 9, Expedition.PASSAGE - Expedition.PACKS[9][0] + Vector2(0.0, -3.0))
	check(main.expedition.is_at_passage, "he can go in")
	await _close(main)


func test_the_bishop_falls_and_the_crown_waits() -> void:
	var main: Main = await _open(&"bishop")
	main._leave_field()
	main.enter_bishop()
	await wait_ticks(5)
	var fight: BishopFight = main.bishop_fight
	check(is_instance_valid(fight.bishop) and fight.part == BishopFight.Part.WAIT, "he waits")
	check(main.player.global_position.distance_to(fight.hero_place()) < 1.0, "the hero is on the terrace")
	fight.bishop.is_awake = true
	await wait_ticks(3)
	check(fight.part == BishopFight.Part.FIGHT and not fight.is_at_gate, "the fight")
	main.player.health.setup(1)
	main.player.health.damage(5)
	await wait_ticks(170)
	check(not main.player.is_dead() and fight.part == BishopFight.Part.WAIT and is_instance_valid(fight.bishop), "a fall costs only the fight")
	fight.bishop.is_awake = true
	await wait_ticks(3)
	fight.bishop.health.damage(10000000)
	await wait_ticks(5)
	check(Session.campaign.has_fallen(Campaign.BISHOP) and Session.quest.is_done(), "he fell")
	check(not Campaign.BISHOP in Session.campaign.crown, "his part is lit only in the lobby")
	main._leave_bishop()
	ResourceLoader.load_threaded_request(main._square_scene())
	main._enter_square()
	main._show_bishop_part()
	await wait_ticks(75)
	check(not main.player.has_controls, "he watches")
	check(main.camera.global_position.distance_to(main.player.global_position) < 15.0, "the camera is with him, not on the terrace")
	await wait_ticks(300)
	check(Campaign.BISHOP in Session.campaign.crown and main.player.has_controls, "his part is lit")
	# the lobby loads what comes next behind the scenes, and it has to end before the tests do
	for file: String in [Main.FIELD, Main.WORLD]:
		if ResourceLoader.load_threaded_get_status(file) in [ResourceLoader.THREAD_LOAD_IN_PROGRESS, ResourceLoader.THREAD_LOAD_LOADED]:
			ResourceLoader.load_threaded_get(file)
	await _close(main)
