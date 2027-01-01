extends TestCase
## The circus in the game: dolls that get up when nobody looks, the way there and back, the fall, and what the king leaves.

const MAIN: PackedScene = preload("res://scenes/main/main.tscn")

var _main: Node3D


func _open() -> void:
	seed(7)
	Session.reset()
	Session.campaign = Campaign.from_before()
	Session.campaign.fell(Campaign.BISHOP)
	Session.campaign.light(Campaign.BISHOP)
	Session.quest.step = QuestLine.STEPS.size()
	_main = MAIN.instantiate()
	_main.starts_in_menu = false
	tree.root.add_child(_main)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await wait_ticks(4)
	_main.enter_circus()
	_main.player.has_controls = false
	await wait_ticks(6)


func _close() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	_main.free()
	Session.reset()
	await tree.process_frame


func _doll() -> CircusDoll:
	return _main.circus._dolls[0][0]


## The hero beside a doll, with the camera to it or away from it.
func _stand_by(doll: CircusDoll, looks: bool, far: float = 4.0) -> void:
	var out: Vector3 = doll.get_facing()
	_main.player.respawn(doll.global_position + out * far)
	_main.camera_rig.look_to(-out if looks else out, -7.0)
	_main.player.has_controls = false


func _pass(change: Callable) -> void:
	change.call()
	_main.player.has_controls = false
	await wait_ticks(4)


func test_the_floor_holds_him_behind_the_curtain() -> void:
	await _open()
	var trip: CircusTrip = _main.circus
	for i: int in 2:
		trip.process_mode = Node.PROCESS_MODE_DISABLED
		var high: float = _main.player.global_position.y
		await wait_ticks(60)
		check(absf(_main.player.global_position.y - high) < 0.3, "he does not fall in part %d" % i)
		trip.process_mode = Node.PROCESS_MODE_INHERIT
		if i == 0:
			await _pass(trip._go_in)
	await _close()


## The owner saw him as a statue with open arms.
func test_the_king_who_looks_is_never_a_statue() -> void:
	await _open()
	var trip: CircusTrip = _main.circus
	await _pass(trip._go_in)
	for king: Node3D in [trip.land._king, trip.tent._king]:
		var bones: Skeleton3D = king.find_children("*", "Skeleton3D", true, false)[0]
		var clips: AnimationPlayer = king.get_meta(&"clips")
		for clip: StringName in [&"idle", &"hello", &"laugh"]:
			trip.land._king_does(king, clip)
			clips.advance(0.2)
			var was: Vector3 = bones.get_bone_global_pose(bones.find_bone("hand_r")).origin
			clips.advance(0.5)
			check(clips.is_playing() and was.distance_to(bones.get_bone_global_pose(bones.find_bone("hand_r")).origin) > 0.01, "he moves in %s" % clip)
			for i: int in 12:
				clips.advance(0.5)
			check(clips.current_animation == "idle", "and after %s he waits" % clip)
	await _close()


func test_a_doll_that_is_thrown_does_not_break() -> void:
	await _open()
	var doll: CircusDoll = _doll()
	doll._rouse()
	check(not doll.knock_down(Hit.new(1, Vector3.FORWARD, 30.0, true)), "it does not know how to get up, so it does not fall")
	check(doll.state != Enemy.State.DOWN, "and goes on")
	await _close()


func test_a_doll_gets_up_only_behind_his_back() -> void:
	await _open()
	check(_main.circus._dolls.size() == CircusKingdom.SLEEPERS.size(), "all of them sit by the way")
	var doll: CircusDoll = _doll()
	check(doll.is_asleep and not doll.is_in_group(&"enemies"), "it is only a doll")
	_stand_by(doll, true)
	await wait_ticks(120)
	check(doll.is_seen and doll.is_asleep, "looked at, it stays where it is")
	_stand_by(doll, false)
	await wait_ticks(180)
	check(not doll.is_asleep and doll.is_in_group(&"enemies"), "behind his back it gets up")
	await _close()


func test_an_awake_doll_stops_when_it_is_looked_at() -> void:
	await _open()
	var doll: CircusDoll = _doll()
	_stand_by(doll, true, 7.0)
	await wait_ticks(4)
	doll._rouse()
	doll._patience = 1.5
	await wait_ticks(8)
	var was: Vector3 = doll.global_position
	await wait_ticks(60)
	check(doll.global_position.distance_to(was) < 0.05, "it does not move in front of him")
	await wait_ticks(90)
	check(doll.global_position.distance_to(was) > 0.3, "but it does not bear it for long")
	await _close()


func test_a_doll_strikes_and_dies() -> void:
	await _open()
	var doll: CircusDoll = _doll()
	_stand_by(doll, false, 3.0)
	doll._rouse()
	_main.player.health.setup(100000)
	var before: int = _main.player.health.health
	await wait_ticks(300)
	check(_main.player.health.health < before, "it strikes him")
	doll.hurtbox.take(Hit.new(doll.health.max_health * 2, Vector3.FORWARD, 1.0, false))
	await wait_ticks(10)
	check(not doll.is_alive(), "it falls")
	await _close()


func test_struck_while_it_sits_it_wakes() -> void:
	await _open()
	var doll: CircusDoll = _doll()
	_stand_by(doll, true)
	await wait_ticks(4)
	doll.hurtbox.take(Hit.new(20, Vector3.FORWARD, 1.0, false))
	await wait_ticks(60)
	check(not doll.is_asleep and doll.is_in_group(&"enemies"), "a blow wakes it, also in front of him")
	await _close()


func test_the_lamps_go_out_and_three_of_them_get_up() -> void:
	await _open()
	var trip: CircusTrip = _main.circus
	_main.player.respawn(trip.land.to_global(CircusKingdom.CAROUSEL + Vector3(9.0, 0.05, 0.0)))
	_main.player.has_controls = false
	for i: int in 120:
		await tree.process_frame
	trip.land._dark_time = maxf(trip.land._dark_time, CircusKingdom.HUSH)
	for i: int in 30:
		await tree.process_frame
	check(trip._dolls.size() == CircusKingdom.SLEEPERS.size() + CircusKingdom.AMBUSH.size(), "three more, around him")
	check(trip.land.rise_at().distance_to(CircusTrip.hero_place()) > 40.0, "a fall no longer costs the whole way")
	await _close()


func test_a_fall_seats_who_is_left() -> void:
	await _open()
	var trip: CircusTrip = _main.circus
	var doll: CircusDoll = _doll()
	_stand_by(doll, false, 3.0)
	doll._rouse()
	await wait_ticks(30)
	_main.player.health.damage(_main.player.health.max_health * 10)
	await wait_ticks(200)
	check(not _main.player.is_dead(), "he stands up again")
	check(doll.is_asleep and doll.global_position.distance_to(trip._dolls[0][1]) < 0.3, "and it sits in its place")
	await _close()


func test_the_king_falls_once() -> void:
	await _open()
	var trip: CircusTrip = _main.circus
	await _pass(trip._go_in)
	check(trip.is_inside() and not trip.land.visible, "inside, the street sleeps")
	trip.tent.skip_show()
	trip._call_king()
	await wait_ticks(10)
	check(trip.part == CircusTrip.Part.FIGHT and trip.king.health.max_health > 32000, "he is stronger than the bishop's own country")
	_main.player.health.damage(_main.player.health.max_health * 10)
	await wait_ticks(200)
	check(not _main.player.is_dead() and trip.king.health.health == trip.king.health.max_health, "a fall costs only the fight")
	trip.king.health.damage(trip.king.health.max_health)
	await wait_ticks(10)
	check(trip.part == CircusTrip.Part.FALLEN and Session.campaign.has_fallen(Campaign.JESTER), "he is the third king")
	check(not Session.campaign.hears_circus(), "and the portal does not lead there again")
	check(Session.gifts.has(Campaign.MASK) and Session.gifts.has(Campaign.DAGGERS), "the mask and the daggers are his")
	check(trip.gate.global_position.distance_to(trip.tent.global_position) < 12.0, "the way back opens in the ring")
	await _close()


func test_the_mask_and_the_daggers_are_worn() -> void:
	Session.reset()
	var mask: GearData = Session.GEAR.find(&"jester_mask")
	var blades: GearSkin = GearSkin.find(&"ninja_jester")
	check(not Session.is_open(mask) and not Session.has_skin(blades), "closed before he falls")
	Session.win_gift(Campaign.MASK)
	Session.win_gift(Campaign.DAGGERS)
	Session.wear_hat(mask)
	Session.choose(Session.find_class("ninja"))
	Session.wear_skin(ItemData.Slot.WEAPON, blades)
	check(Session.sheet().hat == mask and Session.weapon_look() == blades.gear(), "both are seen")
	for hero: HeroClass in Session.CLASSES:
		check(mask.fits.any(func(fit: GearFit) -> bool: return fit.hero == hero.id), "%s has a place for it" % hero.id)
	var data: Dictionary = Session.to_data()
	Session.reset()
	Session.from_data(data)
	check(Session.hat == mask and Session.weapon_look() == blades.gear(), "and the save keeps them")
	Session.reset()


func test_the_portal_only_leads_there_after_the_bishop() -> void:
	var campaign: Campaign = Campaign.from_before()
	check(not campaign.hears_circus(), "not before the bishop")
	campaign.fell(Campaign.BISHOP)
	check(campaign.hears_circus(), "after him, yes")
	campaign.fell(Campaign.JESTER)
	var back: Campaign = Campaign.from_data(campaign.to_data())
	check(back.has_fallen(Campaign.JESTER) and not back.hears_circus(), "and the save keeps it")
