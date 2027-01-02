extends TestCase
## The whole way: new game, square, mirror, portal, hunt, back to the square, and the saved match opened again.

const FOLDER: String = "user://test_saves"


func _empty_folder() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))


func _open_game() -> Main:
	Session.store.folder = FOLDER
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.begins_in_field = false
	tree.root.add_child(main)
	await wait_ticks(10)
	return main


func _close(main: Main) -> void:
	Session.is_saving = false
	tree.paused = false
	for action: StringName in [&"move_left", &"move_right", &"move_forward", &"move_back", &"attack"]:
		Input.action_release(action)
	main.queue_free()
	await tree.process_frame


func _finish() -> void:
	_empty_folder()
	Session.store.folder = "user://saves"
	Session.reset()


func _until(done: Callable, ticks: int = 600) -> bool:
	for i: int in ticks:
		if done.call():
			return true
		await wait_ticks(1)
	return false


func _in_square(main: Main) -> bool:
	return main.is_in_square and not main._is_moving and not main._curtain.visible


func _in_hunt(main: Main) -> bool:
	return main.is_playing and not main.is_in_square and not main._is_moving


func _stand_at(main: Main, id: StringName) -> void:
	main.player.global_position = main.square.spot_point(id)
	main.player.reset_physics_interpolation()
	await wait_ticks(3)


func _press(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await wait_ticks(1)


func test_the_whole_way_and_back() -> void:
	_empty_folder()
	var main: Main = await _open_game()
	main._ask_new_game()
	main._on_new_class(Session.CLASSES[0])
	check(main.screens.top() == main.body_screen, "the warrior chooses his look")
	main._on_new_body(BodyLook.make(BodyLook.FEMALE, &"loose", false, &"scarf"), Session.CLASSES[0])
	check(await _until(_in_square.bind(main)), "a new game starts in the square")
	check(main.player.global_position.distance_to(main.square.spawn_point()) < 0.5, "born in front of the crown")
	check(main.player.is_on_floor(), "the ground holds the hero")
	check(Session.body_look.sex == BodyLook.FEMALE and Session.has_save(), "the look was saved")
	check(not main.player.is_armed and main.hud.visible, "the sword stays on the back")
	check(not main.arena.get_node("World").visible and main.square.visible, "only the square is seen")
	# the command to fight does nothing here
	Input.action_press(&"attack")
	await wait_ticks(20)
	Input.action_release(&"attack")
	check(main.player.state == Player.State.MOVE and main.arena.alive_enemies() == 0, "nobody fights in the square")

	await _stand_at(main, &"mirror")
	await _press(&"interact")
	check(main.screens.top() == main.body_screen and not tree.paused, "the mirror opens the same screen")
	main.body_screen._look = BodyLook.make(BodyLook.MALE, &"short", false, &"iron")
	main.body_screen._action.call(main.body_screen._look.copy())
	await wait_ticks(3)
	check(main.is_playing and main.screens.top() == null and main.player.has_controls, "the hero is free again")
	Session.finish_saving()
	check(Session.body_look.hair == &"short" and BodyLook.from_data(Session.store.read()["body"]).hair == &"short", "the new look is in the save")
	await _press(&"interact")
	await _press(&"pause")
	check(main.is_playing and main.screens.top() == null and Session.body_look.hair == &"short" and main.camera.current, "leaving the mirror changes nothing")

	await _stand_at(main, &"forge")
	await _press(&"interact")
	check(main.is_in_square and main.screens.top() == main.forge_screen and not tree.paused and not main.camera.current, "the forge opens, and the smith goes on living")
	await _press(&"pause")
	check(main.screens.top() == null and main.is_playing and main.player.visible and main.player.has_controls and main.camera.current, "and closes")

	Session.add_gold(77)
	await _stand_at(main, &"portal")
	await _press(&"interact")
	check(await _until(_in_hunt.bind(main)), "the portal leads to the open world")
	check(main.field is OpenWorld and main.expedition != null and not main.square.visible and not main.arena.get_node("World").visible, "only the open world is seen")
	check(Session.gold == 77 and Session.body_look.hair == &"short" and Session.is_saving, "the same hero, with the same gold, and his match is kept")
	await wait_ticks(20)
	check(main.player.is_on_floor() and main.arena.alive_enemies() == 0 and not main.arena.spawns_waves, "on the ground, and nobody comes by waves: %s, %s" % [main.player.is_on_floor(), tree.get_nodes_in_group(&"enemies").map(func(one: Node) -> String: return String((one as Enemy).data.resource_path.get_file()))])
	var told: Array[Dictionary] = main.expedition.missions()
	check(told.size() == Missions.OPEN + 2 and told[0].get("is_quest", false) and main.expedition.list.get_child_count() == MissionList.MOST + 1, "the chapter, the contract, the missions of the board and the fort are on the small map: %s" % [told])
	check(main.expedition.map.goals.size() == 4 and not Expedition.PACKS[5][0] in main.expedition.map.goals, "and the four nearest places, no leader at a bell: %s" % [main.expedition.map.goals])

	# the way back, by the gate
	check(not main.expedition.is_at_gate, "the gate is some steps behind")
	main.player.respawn((main.field as OpenWorld).ground_point(Expedition.GATE.x, Expedition.GATE.y + 3.0))
	await wait_ticks(3)
	check(main.expedition.is_at_gate and main.hud._near.visible, "the gate answers")
	await _press(&"interact")
	check(await _until(_in_square.bind(main)), "and leads back to the square")
	check(main.field == null and main.expedition == null and main.player.is_on_floor(), "the open world is gone")
	check(main.camera.far == main._sight, "and the eye sees as far as before")

	# a mission done and a fall
	await _stand_at(main, &"portal")
	await _press(&"interact")
	check(await _until(_in_hunt.bind(main)), "out again")
	var world: OpenWorld = main.field
	var wave: int = Session.wave
	# one of the bells stands in the place of this pack
	main.expedition.sites[0].free()
	main.expedition.sites.erase(0)
	world.prepare(Expedition.PACKS[0][0])
	main.player.respawn(world.ground_point(-20.0, 772.0))
	main.player.health.setup(1000000)
	await wait_ticks(5)
	check(await _until(func() -> bool:
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			(enemy as Enemy).hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
		return main.expedition.beaten[0]), "the pack of the road falls")
	check(Session.missions.done.get(&"packs", 0) == 1 and Session.wave == wave, "it counts for the board, and only the contracts make the next ones stronger")
	var gold: int = Session.gold
	main.player.health.damage(100000000)
	check(await _until(_in_square.bind(main)), "a fall leads back to the square")
	check(not main.player.is_dead() and main.player.health.health == main.player.health.max_health, "he stands up healed")
	check(Session.gold >= gold and Session.wave == wave, "nothing was lost")
	gold = Session.gold
	await _close(main)

	main = await _open_game()
	check(main.main_menu.visible and Session.gold == gold and Session.body_look.mask == &"iron", "the match opens again")
	main._begin()
	check(await _until(_in_square.bind(main)), "continue also enters through the square")
	await _close(main)
	_finish()


func test_the_king_falls_and_the_hunt_ends() -> void:
	_empty_folder()
	var main: Main = await _open_game()
	main._begin_new(Session.CLASSES[2])
	check(await _until(_in_square.bind(main)), "the other classes go straight to the square")
	Session.wave = 8
	main._go_to_ring()
	check(await _until(_in_hunt.bind(main)), "the hunt goes on from the king")
	main.player.global_position = Vector3(-34, 0.1, 0)
	check(await _until(func() -> bool: return main.arena.alive_enemies() > 0), "the king comes")
	main.player.health.setup(1000000)
	for enemy: Node in tree.get_nodes_in_group(&"enemies"):
		(enemy as Enemy).hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
	var is_down: bool = await _until(func() -> bool:
		for enemy: Node in tree.get_nodes_in_group(&"enemies"):
			(enemy as Enemy).hurtbox.take(Hit.new(100000000, Vector3.FORWARD, 1.0))
		return Session.wave == 9, 1200)
	check(is_down, "the king falls")
	check(await _until(_in_square.bind(main), 1200), "the hunt ends in the square")
	check(Session.inventory.bag.size() + Session.boss_wins > 0 and main.arena._pickups.get_children().all(func(pickup: Node) -> bool: return pickup.is_queued_for_deletion()), "what fell came along")
	await _close(main)
	_finish()


func test_an_old_save_enters_through_the_square() -> void:
	_empty_folder()
	Session.store.folder = FOLDER
	Session.store.write({"level": 5.0, "gold": 40.0, "wave": 4.0})
	var main: Main = await _open_game()
	main._begin()
	check(await _until(_in_square.bind(main)), "it opens")
	check(Session.level == 5 and Session.gold == 40 and Session.wave == 4, "with what it had")
	await _close(main)
	_finish()


## From the middle of the square to every side: walls, pieces and the portal hold the hero, and he never falls.
func test_nobody_leaves_the_square() -> void:
	# The round square, kept in the project. The court has its own test, in test_square_sketches.gd.
	LobbySketch.wanted = "old"
	_empty_folder()
	var main: Main = await _open_game()
	main._begin_new(Session.CLASSES[0])
	await _until(_in_square.bind(main))
	for i: int in 24:
		var around: float = TAU * i / 24.0
		var way: Vector3 = Vector3(sin(around), 0.0, -cos(around))
		main.player.global_position = main.square.to_global(way * 11.0 + Vector3.UP * 0.4)
		main.player.reset_physics_interpolation()
		main.camera_rig._yaw = ViewMath.facing_yaw(way)
		Input.action_press(&"move_forward", 1.0)
		await wait_ticks(150)
		var here: Vector3 = main.square.to_local(main.player.global_position)
		check(Vector2(here.x, here.z).length() < Lobby.EDGE and absf(here.y) < 1.6, "%d degrees: %s" % [roundi(rad_to_deg(around)), here])
		var eye: Vector3 = main.square.to_local(main.camera.global_position)
		check(Vector2(eye.x, eye.z).length() < Lobby.EDGE + 0.2 and eye.y > 0.0, "%d degrees: the camera is at %s" % [roundi(rad_to_deg(around)), eye])
	Input.action_release(&"move_forward")
	await _close(main)
	LobbySketch.wanted = ""
	_finish()


func test_every_player_has_a_place_and_every_spot_can_be_reached() -> void:
	_empty_folder()
	var main: Main = await _open_game()
	main._begin_new(Session.CLASSES[0])
	await _until(_in_square.bind(main))
	check(Lobby.SPAWNS.size() >= 5, "places for the group")
	for i: int in Lobby.SPAWNS.size():
		for k: int in i:
			check(Lobby.SPAWNS[i].distance_to(Lobby.SPAWNS[k]) > 1.2, "places %d and %d are apart" % [i, k])
	var points: Array[Vector3] = []
	for i: int in Lobby.SPAWNS.size():
		points.append(main.square.spawn_point(i))
	for data: Dictionary in Lobby.SPOTS:
		points.append(main.square.spot_point(data["id"]))
	for where: Vector3 in points:
		main.player.global_position = where
		main.player.reset_physics_interpolation()
		await wait_ticks(20)
		var moved: Vector3 = main.player.global_position - where
		check(Vector2(moved.x, moved.z).length() < 0.15 and main.player.is_on_floor(), "%s is free ground: %s" % [where, moved])
	await _close(main)
	_finish()


func test_a_hero_can_be_drawn_from_plain_data() -> void:
	Session.reset()
	Session.body_look = BodyLook.make(BodyLook.FEMALE, &"ponytail", false, &"bone")
	Session.inventory.equipped[ItemData.Slot.ARMOR] = ItemInstance.new(Session.CATALOG.find(&"chest_dragon"), Rarity.EPIC, 500)
	var sent: Dictionary = JSON.parse_string(JSON.stringify(Session.sheet().to_data()))
	Session.reset()
	var sheet: HeroSheet = HeroSheet.from_data(sent)
	check(sheet.hero == Session.CLASSES[0] and sheet.armor_rarity() == Rarity.EPIC, "class and armor")
	check(sheet.body_look.is_same(BodyLook.make(BodyLook.FEMALE, &"ponytail", false, &"bone")), "the look")
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	await wait_ticks(2)
	player.show_sheet(sheet)
	check(not player.visual.find_children("Set*", "MeshInstance3D", true, false).is_empty(), "the armor of the other hero is seen")
	player.queue_free()
	await tree.process_frame


## The choice of class shows each one with his own weapon, not with the one of the saved class.
func test_each_class_is_shown_with_his_own_weapon() -> void:
	Session.reset()
	for hero: HeroClass in Session.CLASSES:
		check(Session.sheet(hero).hero == hero, "%s: the class" % hero.id)
		check(Session.sheet(hero).weapon_look == Session.weapon_look(hero), "%s: the weapon" % hero.id)
	check(Session.sheet().hero == Session.CLASSES[0], "without a class, the saved one")
