extends TestCase
## The court of the first king: he waits seated, a fall brings the hero back to the gate, and after him the dungeon leads to the Captive Sky.

const FOLDER: String = "user://test_saves"


func _until(done: Callable, ticks: int = 900) -> bool:
	for i: int in ticks:
		if done.call():
			return true
		await wait_ticks(1)
	return false


func _open(chapter: StringName, has_fallen: bool) -> Main:
	Session.store.folder = FOLDER
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.reset()
	Session.campaign.go_to(chapter)
	if has_fallen:
		Session.campaign.fell(Campaign.FIRST_KING)
	Session.store.write(Session.to_data())
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await wait_ticks(10)
	main._continue()
	return main


func _close(main: Main) -> void:
	# or what this one still had to write would fall on the file of the next one
	Session.finish_saving()
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.store.folder = "user://saves"
	Session.reset()


func test_the_king_rises_fights_and_falls_and_the_way_down_opens() -> void:
	var main: Main = await _open(&"throne", false)
	check(await _until(func() -> bool: return main.throne != null and not main._curtain.visible), "the match goes on in the court")
	var fight: ThroneFight = main.throne
	await wait_ticks(60)
	check(fight.king.act == FirstKing.Act.SIT and fight.part == ThroneFight.Part.WAIT, "he waits seated")
	check(fight.king.title == &"" and fight.king.data.voice == "", "he has no name and no word yet")
	fight.king.hurtbox.take(Hit.new(1000, Vector3.FORWARD, 1.0))
	check(fight.king.health.health == fight.king.health.max_health, "nobody hurts him while he is seated")
	main.player.respawn(main.court.to_global(Vector3(3.0, 0.1, 10.5)))
	check(await _until(func() -> bool: return fight.scene != null and fight.scene.is_running), "the scene begins")
	fight.scene.skip()
	check(await _until(func() -> bool: return fight.part == ThroneFight.Part.FIGHT), "after the scene comes the fight")
	check(await _until(func() -> bool: return Grade.leaning[&"boss"] > 0.5, 300), "the picture goes to the one of a great fight")
	check(main.player.has_controls and main.hud.visible and main.camera.current, "the hero is ready")

	main.player.health.damage(100000000)
	check(await _until(func() -> bool: return not main.player.is_dead()), "the hero stands up again")
	check(fight.part == ThroneFight.Part.WAIT and fight.king.act == FirstKing.Act.SIT and main.arena.alive_enemies() == 1, "at the gate, with the king seated")
	main.player.respawn(main.court.to_global(Vector3(3.0, 0.1, 10.5)))
	check(await _until(func() -> bool: return fight.part == ThroneFight.Part.FIGHT), "he rises again")
	check(fight.scene == null, "and the scene is not seen twice")

	main.player.health.setup(1000000)
	var is_down: bool = await _until(func() -> bool:
		if is_instance_valid(fight.king) and fight.king.is_alive():
			fight.king.hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
		return fight.part == ThroneFight.Part.FALLEN)
	check(is_down and Session.campaign.has_fallen(&"king_1") and Session.campaign.chapter == &"dungeon", "the king falls and it is kept")
	check(Session.campaign.crown.is_empty(), "the crown waits for the hero")
	check(await _until(func() -> bool: return fight.part == ThroneFight.Part.OPEN and fight._door_shape.disabled), "the door opens")
	await _close(main)


func test_the_dungeon_leads_to_the_captive_sky_and_to_the_first_light() -> void:
	var main: Main = await _open(&"dungeon", true)
	check(await _until(func() -> bool: return main.throne != null and not main._curtain.visible), "the match goes on in the dungeon")
	check(main.throne.king == null and main.arena.alive_enemies() == 0, "the king does not come back")
	Input.action_press(&"move_forward")
	check(await _until(func() -> bool: return main.crown_scene != null and main.crown_scene.is_running, 1500), "walking ahead leads to the Sky Lobby and to its scene")
	Input.action_release(&"move_forward")
	check(Session.campaign.crown.is_empty() and not main.player.has_controls, "nothing is lit before its time")
	check(await _until(func() -> bool: return main.crown_scene.clock > CrownScene.TURN + 1.0, 1500), "the scene goes on to the castle")
	check(not main.square.visible and main.crown_scene._field.visible, "only the castle is there")
	main.crown_scene.skip()
	check(await _until(func() -> bool: return main.crown_scene == null and not main._curtain.visible), "the scene can be skipped")
	check(main.square.visible and main.hud.visible and main.camera.current and main.field == null, "and the lobby is back")
	check(main.court == null and main.throne == null and main.square is LobbyHeaven, "only the square is left")
	check(await _until(func() -> bool: return Session.campaign.crown == [&"king_1"]), "the first part of the crown is lit")
	await wait_ticks(200)
	var lit: PackedFloat32Array = (main.square as LobbyHeaven).parts.lit
	check(is_equal_approx(lit[0], 1.0) and lit[1] == 0.0 and lit[6] == 0.0, "only the first: %s" % lit)
	check(Session.campaign.chapter == &"hunt" and main.player.has_controls, "and the hunt begins")
	await _close(main)


## From the gate to the breach, by the stairs, without a hole on the way.
func test_the_whole_way_can_be_walked() -> void:
	var main: Main = await _open(&"dungeon", true)
	await _until(func() -> bool: return main.throne != null and not main._curtain.visible)
	main.player.respawn(main.court.spawn_point())
	for goal: Vector3 in [Vector3(3.0, 0.0, 12.0), Vector3(12.0, 0.0, 2.0), Vector3(9.0, 0.0, -4.5), Vector3(8.4, 0.0, -9.5), Vector3(3.0, 4.0, -17.0), Vector3(3.0, 8.0, -29.0), Vector3(3.0, 0.0, -47.0), Vector3(3.0, 0.0, -78.0)]:
		Input.action_press(&"move_forward")
		var is_there: bool = await _until(func() -> bool:
			var way: Vector3 = main.court.to_global(goal) - main.player.global_position
			way.y = 0.0
			main.camera_rig._yaw = ViewMath.facing_yaw(way.normalized())
			return way.length() < 0.7, 900)
		var at: Vector3 = main.court.to_local(main.player.global_position)
		check(is_there and at.y > -0.3 and at.y < 9.0, "he stops at %s on the way to %s" % [at, goal])
		if not is_there:
			break
	Input.action_release(&"move_forward")
	await _close(main)
