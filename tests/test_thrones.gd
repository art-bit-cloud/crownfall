extends TestCase
## The room of the seven thrones: the crown of the lobby leads to it, each throne shows its king, and the memory of who fell can be fought again
## without moving the story or giving its prize twice.

const FOLDER: String = "user://test_saves"


func _until(done: Callable, ticks: int = 900) -> bool:
	for i: int in ticks:
		if done.call():
			return true
		await wait_ticks(1)
	return false


func _open(kings: Array[StringName]) -> Main:
	Session.store.folder = FOLDER
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.reset()
	Session.campaign = Campaign.from_before()
	for king: StringName in kings:
		Session.campaign.fell(king)
		Session.campaign.light(king)
	if Campaign.BISHOP in kings:
		Session.quest.step = QuestLine.STEPS.size()
	Session.store.write(Session.to_data())
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await wait_ticks(10)
	main._continue()
	await _until(func() -> bool: return main.is_in_square and _is_free(main))
	return main


func _is_free(main: Main) -> bool:
	return not main._curtain.visible and not main._is_moving and main.player.has_controls


func _close(main: Main) -> void:
	Session.finish_saving()
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.store.folder = "user://saves"
	Session.reset()


func _touch_crown(main: Main) -> void:
	main.player.respawn(main.square.spot_point(&"crown"))
	await wait_ticks(5)
	check(main._near == &"crown", "the crown can be touched")
	main._use_spot()
	check(await _until(func() -> bool: return main.thrones != null and _is_free(main)), "and leads inside it")
	await wait_ticks(5)


func _stand_at(main: Main, king: int) -> void:
	var room: ThroneRoom = main.thrones
	main.player.respawn(room.to_global(room.place_of(king, 8.2 if king != 6 else 7.3) + Vector3.UP * 0.1))
	await wait_ticks(5)
	check(room.near == StringName("king_%d" % (king + 1)), "throne %d is near" % (king + 1))


func test_who_is_spoken_of() -> void:
	var one: Campaign = Campaign.from_before()
	check(one.standing(Campaign.JESTER) == Campaign.Standing.HEARD and one.standing(Campaign.DUELIST) == Campaign.Standing.UNKNOWN, "only the next one is spoken of")
	for king: StringName in [Campaign.BISHOP, Campaign.JESTER, Campaign.DUELIST, Campaign.SWAMP]:
		one.fell(king)
		check(one.standing(&"king_7") == Campaign.Standing.UNKNOWN, "the last one is never told")
	check(one.standing(&"king_6") != Campaign.Standing.OPEN, "the sixth has no way")


func test_the_crown_leads_to_the_thrones_and_back() -> void:
	var main: Main = await _open([Campaign.BISHOP])
	Session.tonics.append(&"wisdom")
	await _touch_crown(main)
	var room: ThroneRoom = main.thrones
	check(not main.is_in_square and not main.square.visible and main.player.input.is_peaceful, "another place, and nobody fights there")
	const S := Campaign.Standing
	check(room.states == ([S.FALLEN, S.FALLEN, S.OPEN, S.HEARD, S.UNKNOWN, S.UNKNOWN, S.UNKNOWN] as Array[Campaign.Standing]), "the four faces: %s" % [room.states])
	for king: int in 7:
		await _stand_at(main, king)
		check(main.player.is_on_floor() and main.hud._near.visible, "on the floor, with a word of throne %d" % (king + 1))
		check((main.hud._near_words == "") == (king < 3), "only the first three have something to do")
	# the ones who are still to be told keep their secret
	check(main.hud._near_words == tr_of(&"THRONE_UNKNOWN"), "the last has no name")
	main._use_throne()
	check(main.thrones == room and not main._is_moving and main.screens.top() == null, "and nothing happens there")
	# nobody gets out by walking
	for turn: int in 8:
		main.player.respawn(room.to_global(Vector3(0.0, 0.1, 0.0)))
		main.camera_rig.look_to(Vector3.FORWARD.rotated(Vector3.UP, TAU * (turn + 0.5) / 8.0), -7.0)
		Input.action_press(&"move_forward")
		await wait_ticks(200)
		Input.action_release(&"move_forward")
		var at: Vector3 = room.to_local(main.player.global_position)
		check(Vector2(at.x, at.z).length() < 15.7 and at.y > -0.2, "closed on side %d: %s" % [turn, at])
	main.player.respawn(room.to_global(Vector3(0.0, 0.1, 1.0)))
	await wait_ticks(5)
	check(room.near == ThroneRoom.HEART, "the small crown is near")
	main._use_throne()
	check(await _until(func() -> bool: return main.is_in_square and _is_free(main)), "back to the lobby")
	check(main.thrones == null and main.square.visible and &"wisdom" in Session.tonics, "and the tonic for the next way out is still his")
	await _close(main)


func test_a_throne_leads_to_the_king_who_waits() -> void:
	var main: Main = await _open([Campaign.BISHOP])
	await _touch_crown(main)
	await _stand_at(main, 2)
	main._use_throne()
	check(await _until(func() -> bool: return main.circus != null and not main._curtain.visible), "the way to the circus")
	check(main.rematch == &"" and main.thrones == null and not main.circus.is_rematch and main.arena.pays_items, "the true one, with its prizes")
	await _close(main)


func _fight_again(king: StringName) -> void:
	var main: Main = await _open([Campaign.BISHOP, Campaign.JESTER])
	var before: Dictionary = Session.campaign.to_data()
	var gifts: int = Session.gifts.size()
	await _touch_crown(main)
	await _stand_at(main, int(String(king).trim_prefix("king_")) - 1)
	main._use_throne()
	check(main.screens.top() == main.confirm, "it asks first")
	main.confirm._on_yes()
	check(await _until(func() -> bool: return main.rematch == king and main.thrones == null and not main._is_moving), "the fight of %s" % king)
	var gold: int = Session.gold
	main.player.health.setup(100000000)
	main.player.has_controls = false
	var is_down: Callable
	match king:
		Campaign.FIRST_KING:
			main.player.respawn(main.court.to_global(Vector3(3.0, 0.1, 10.0)))
			is_down = func() -> bool:
				if is_instance_valid(main.throne.king) and main.throne.part == ThroneFight.Part.FIGHT:
					main.throne.king.hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
				return main.throne.part == ThroneFight.Part.FALLEN
		Campaign.BISHOP:
			is_down = func() -> bool:
				if is_instance_valid(main.bishop_fight.bishop):
					main.bishop_fight.bishop.is_awake = true
					main.bishop_fight.bishop.health.damage(100000000)
				return main.bishop_fight.part == BishopFight.Part.FALLEN
		Campaign.JESTER:
			check(main.circus.is_inside(), "straight to the tent")
			main.player.respawn(main.circus.tent.to_global(CircusTrip.FIGHTER))
			is_down = func() -> bool:
				if main.circus.king == null:
					main.circus._call_king()
				elif is_instance_valid(main.circus.king):
					main.circus.king.health.damage(100000000)
				return main.circus.part == CircusTrip.Part.FALLEN
	check(await _until(is_down, 2400), "%s falls again" % king)
	await wait_ticks(10)
	for node: Node in main.arena._pickups.get_children():
		check((node as Pickup).kind != Pickup.Kind.ITEM, "no item of %s" % king)
	check(main.arena._pickups.get_child_count() > 0, "but gold")
	main._go_home()
	check(await _until(func() -> bool: return main.thrones != null and _is_free(main)), "back to the thrones")
	await wait_ticks(5)
	check(main.rematch == &"" and main.arena.pays_items and main.thrones.near == king, "in front of his throne")
	check(Session.gold > gold and Session.gifts.size() == gifts, "gold, and no gift")
	check(Session.campaign.to_data() == before, "the story did not move")
	check(main.throne == null and main.bishop_fight == null and main.circus == null and main.arena.alive_enemies() == 0, "nothing of the fight is left")
	await _close(main)


func test_he_may_leave_in_the_middle_of_a_rematch() -> void:
	var main: Main = await _open([Campaign.BISHOP, Campaign.JESTER])
	await _touch_crown(main)
	for king: StringName in Campaign.READY:
		main._go_to_rematch(king)
		await _until(func() -> bool: return main.rematch == king and _is_free(main))
		main.player.health.setup(100000000)
		match king:
			Campaign.FIRST_KING:
				main.player.respawn(main.court.to_global(Vector3(3.0, 0.1, 10.0)))
				await _until(func() -> bool: return main.throne.part == ThroneFight.Part.FIGHT)
			Campaign.BISHOP:
				main.bishop_fight.bishop.is_awake = true
				await _until(func() -> bool: return main.bishop_fight.part == BishopFight.Part.FIGHT)
			Campaign.JESTER:
				main.circus._call_king()
		await wait_ticks(60)
		check(main.hud._boss_bar.visible, "%s has his bar" % king)
		main.screens.open(main.pause_menu)
		check(main.pause_menu._thrones.visible, "the pause offers the way back")
		main.pause_menu._thrones.pressed.emit()
		check(await _until(func() -> bool: return main.thrones != null and _is_free(main)), "and it works")
		await wait_ticks(60)
		check(not tree.paused and main.rematch == &"" and main.arena.alive_enemies() == 0 and not main.hud._boss_bar.visible, "nothing of %s is left" % king)
		check(main.player.is_on_floor() and not main.player.is_dead(), "the hero stands in the room")
	main.pause_menu.opened()
	check(not main.pause_menu._thrones.visible, "and out of a rematch the pause is the old one")
	await _close(main)


func test_the_first_king_again() -> void:
	await _fight_again(Campaign.FIRST_KING)


func test_the_bishop_again() -> void:
	await _fight_again(Campaign.BISHOP)


func test_the_jester_again() -> void:
	await _fight_again(Campaign.JESTER)


func tr_of(key: StringName) -> String:
	return TranslationServer.translate(key)
