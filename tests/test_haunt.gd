extends TestCase
## The haunted wood behind the fog of the valley: who may come in, its four packs of dolls and what a fall costs.

var _main: Main


func _after_bishop(level: int) -> void:
	Session.reset()
	Session.campaign = Campaign.from_before()
	Session.campaign.fell(Campaign.BISHOP)
	Session.campaign.light(Campaign.BISHOP)
	Session.quest.step = QuestLine.STEPS.size()
	Session.level = level


func _open_main() -> void:
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	tree.root.add_child(_main)
	await wait_ticks(3)
	_main.is_playing = true


func _enter(level: int = 16) -> HauntWalk:
	_after_bishop(level)
	await _open_main()
	_main.enter_haunt()
	await wait_ticks(4)
	return _main.haunt_walk


func _close() -> void:
	_main.queue_free()
	await wait_ticks(3)
	Session.reset()


func _go(at: Vector2) -> void:
	_main.haunt_walk._before = at
	_main.player.respawn(_main.field.ground_point(at.x, at.y) + Vector3.UP * 0.05)


func _fell_pack(walk: HauntWalk, pack: int) -> void:
	_go(HauntPlan.glade(pack) + Vector2(2.0, -3.5))
	await wait_ticks(3)
	for one: Array in walk.packs[pack]:
		(one[0] as CircusDoll).hurtbox.take(Hit.new(10000000, Vector3.FORWARD, 1.0, false))
	await wait_ticks(10)


func test_the_plan_has_four_packs_around_their_clearings() -> void:
	check(HauntPlan.PACKS.size() == 4 and HauntPlan.GLADES.size() == 4, "four packs, four clearings")
	for pack: int in HauntPlan.PACKS.size():
		var sides: Dictionary[int, bool] = {}
		for one: int in HauntPlan.PACKS[pack].size():
			var at: Vector2 = HauntPlan.seat(pack, one)
			check(HauntPlan.outside(at) < 0.0, "pack %d, %d sits on open ground" % [pack, one])
			sides[posmod(floori((at - HauntPlan.glade(pack)).angle() / (PI * 0.5)), 4)] = true
		check(sides.size() == 4, "pack %d is on every side of who stands in the middle" % pack)
	check(HauntPlan.outside(HauntPlan.START) < 0.0 and HauntPlan.outside(HauntPlan.GATE) < 0.0, "one comes in on the path")


func test_the_fog_waits_for_the_bishop_and_for_the_level() -> void:
	Session.reset()
	Session.campaign = Campaign.from_before()
	Session.level = 20
	await _open_main()
	_main._enter_world(true)
	check(_main.expedition.haunt == null, "nobody sees it before the bishop falls")
	_main._leave_field()
	await wait_ticks(3)
	_after_bishop(15)
	_main._enter_world(true, Expedition.HAUNT + Expedition.HAUNT_WAY * 3.0)
	_main.expedition.arrive(Expedition.HAUNT + Expedition.HAUNT_WAY * 3.0)
	await wait_ticks(4)
	check(_main.expedition.haunt != null and not _main.expedition.haunt.is_open, "after him it is there, and closed below its level")
	check(_main.expedition.is_at_haunt and _main.hud._near_name == &"", "no button to press")
	Session.level = 16
	_main.expedition._on_leveled_up(16)
	check(_main.expedition.haunt.is_open, "it opens by itself at 16")
	await _close()


func test_in_through_the_fog_and_back_to_the_valley() -> void:
	_after_bishop(16)
	await _open_main()
	var at: Vector2 = Expedition.HAUNT + Expedition.HAUNT_WAY * 3.0
	_main._enter_world(true, at)
	_main.expedition.arrive(at)
	await wait_ticks(4)
	check(_main.hud._near_name == &"HAUNT_GATE", "the button says where it leads")
	await _main._go_to_haunt()
	check(_main.haunt_walk != null and _main.expedition == null and _main.field is HauntedWood, "the wood is the land now")
	await wait_ticks(20)
	check(_main.player.is_on_floor(), "and it holds him")
	await _main._leave_haunt()
	await wait_ticks(10)
	check(_main.haunt_walk == null and _main.expedition != null and _main.field is OpenWorld, "the valley again")
	var here: Vector3 = _main.field.to_local(_main.player.global_position)
	check(Vector2(here.x, here.z).distance_to(Expedition.HAUNT) < 8.0, "in front of the fog")
	check(_main.arena.most == Expedition.MOST_ACTIVE, "with as many enemies as the valley has")
	await _close()


func test_everybody_sits_and_is_above_the_hero() -> void:
	var walk: HauntWalk = await _enter(18)
	for pack: int in 4:
		check(walk.packs[pack].size() == HauntPlan.PACKS[pack].size(), "pack %d is whole" % pack)
		for one: Array in walk.packs[pack]:
			var doll: CircusDoll = one[0]
			check(doll.is_asleep and doll.level == 19, "it sits, one level above him")
			check(absf(doll.global_position.y - _main.field.ground_point(doll.global_position.x - _main.field.global_position.x, doll.global_position.z - _main.field.global_position.z).y) < 0.6, "on the ground")
	await _close()


func test_behind_his_back_they_get_up_and_call_the_others() -> void:
	var walk: HauntWalk = await _enter()
	_main.player.health.setup(10000000)
	_go(HauntPlan.glade(3) + Vector2(2.0, -3.5))
	await wait_ticks(260)
	check(walk.packs[3].any(func(one: Array) -> bool: return not (one[0] as CircusDoll).is_asleep), "somebody got up")
	check(walk.packs[3].all(func(one: Array) -> bool: return (one[0] as CircusDoll).wakes_at == HauntWalk.CALL), "and the others heard it")
	check(walk.packs[0].all(func(one: Array) -> bool: return (one[0] as CircusDoll).is_asleep), "the other packs did not")
	_go(HauntPlan.START)
	await wait_ticks(6)
	check(walk.packs[3].all(func(one: Array) -> bool: return (one[0] as CircusDoll).is_asleep), "who runs far away finds them in their places again")
	await _close()


func test_a_beaten_pack_never_comes_back() -> void:
	var walk: HauntWalk = await _enter()
	await _fell_pack(walk, 0)
	check(HauntWalk.is_quiet(0) and HauntWalk.quiet_packs() == 1, "it is kept in the campaign")
	check(HauntWalk.rise_at().distance_to(HauntPlan.glade(0)) < 6.0, "a fall now costs only the next one")
	_main.player.health.damage(_main.player.health.max_health * 10)
	await wait_ticks(200)
	check(not _main.player.is_dead() and walk.packs[0].is_empty() and walk.packs[1].size() == 6, "he stands up, and only who was left sits there")
	var campaign: Campaign = Campaign.from_data(JSON.parse_string(JSON.stringify(Session.campaign.to_data())))
	await _close()
	_after_bishop(16)
	Session.campaign = campaign
	await _open_main()
	_main.enter_haunt()
	await wait_ticks(4)
	check(_main.haunt_walk.packs[0].is_empty() and _main.haunt_walk.packs[1].size() == 6, "nor in another day")
	await _close()


func test_the_circus_stays_open_as_it_was() -> void:
	_after_bishop(5)
	check(Session.campaign.hears_circus() and StoryGoal.beyond() != "", "the portal still leads to the circus, whoever saw the wood or not")
	Session.reset()
