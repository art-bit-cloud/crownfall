extends TestCase

const ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_forward", &"move_back",
	&"attack", &"dodge", &"potion", &"interact", &"equip", &"next_weapon", &"next_amulet", &"next_flask",
	&"choose_upgrade", &"inventory", &"map", &"pause", &"lock",
]


func _open_main() -> Main:
	Session.reset()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	# The controls and the camera are tested in the small room, whose places are known.
	var kingdom: Node = main.get_node("World/Arena")
	var room: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	kingdom.get_parent().remove_child(kingdom)
	kingdom.free()
	room.name = "Arena"
	main.get_node("World").add_child(room)
	room.spawns_waves = false
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(20)
	return main


func _close(main: Main) -> void:
	tree.paused = false
	main.queue_free()
	await tree.process_frame


## Sends a real key, so the input map is tested too.
func _key(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _stick(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _button(button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_every_action_has_keyboard_or_mouse_and_controller() -> void:
	for action: StringName in ACTIONS:
		var on_desk: bool = false
		var on_pad: bool = false
		for event: InputEvent in InputMap.action_get_events(action):
			on_desk = on_desk or event is InputEventKey or event is InputEventMouseButton
			on_pad = on_pad or event is InputEventJoypadButton or event is InputEventJoypadMotion
		check(on_desk and on_pad, "%s needs both devices" % action)


func test_keyboard_moves_at_six_meters_per_second() -> void:
	var main: Main = await _open_main()
	check(main.player.is_on_floor(), "player stands on the floor")
	_key(KEY_W, true)
	await wait_ticks(15)
	var start: Vector3 = main.player.global_position
	await wait_ticks(60)
	_key(KEY_W, false)
	var moved: Vector3 = main.player.global_position - start
	check_near(-moved.z, 6.0, 0.15, "meters in one second")
	check_near(moved.x, 0.0, 0.05, "no sideways drift")
	await wait_ticks(15)
	check_near(main.player.velocity.length(), 0.0, 0.01, "stops after release")
	await _close(main)


func test_controller_moves_and_faces_direction() -> void:
	var main: Main = await _open_main()
	_stick(JOY_AXIS_LEFT_X, 1.0)
	await wait_ticks(30)
	_stick(JOY_AXIS_LEFT_X, 0.0)
	check(main.player.global_position.x > 2.0, "left stick moves right")
	check(main.player.get_facing().dot(Vector3.RIGHT) > 0.99, "faces the movement")
	await _close(main)


func test_right_stick_turns_the_camera() -> void:
	var main: Main = await _open_main()
	_stick(JOY_AXIS_RIGHT_X, 1.0)
	await wait_ticks(20)
	_stick(JOY_AXIS_RIGHT_X, 0.0)
	check(main.camera_rig.get_view_yaw() < -0.1, "the stick turns the view")
	await _close(main)


func _dummy(main: Main, where: Vector3, scene: PackedScene = Arena.THIEF) -> Enemy:
	var enemy: Enemy = main.arena.spawn_enemy(where, scene)
	enemy.set_physics_process(false)
	return enemy


func _tap_lock() -> void:
	_button(JOY_BUTTON_RIGHT_STICK, true)
	await wait_ticks(1)
	_button(JOY_BUTTON_RIGHT_STICK, false)
	await wait_ticks(1)


func test_lock_takes_the_nearest_turns_the_camera_and_lets_go() -> void:
	var main: Main = await _open_main()
	var near: Enemy = _dummy(main, Vector3(3.5, 0.05, -3.5))
	var far: Enemy = _dummy(main, Vector3(-4.0, 0.05, -9.0))
	await _tap_lock()
	check(main.player.locked == near, "R3 locks the nearest")
	await wait_ticks(60)
	check_near(main.camera_rig.get_view_yaw(), -PI / 4.0, 0.12, "the camera turns to the target")
	check(main.player.get_facing().dot(Vector3(1, 0, -1).normalized()) > 0.97, "the hero faces the target")
	_stick(JOY_AXIS_RIGHT_X, -1.0)
	await wait_ticks(4)
	_stick(JOY_AXIS_RIGHT_X, 0.0)
	check(main.player.locked == far, "a flick to the left changes the target")
	far.hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 1.0))
	await wait_ticks(2)
	check(main.player.locked == near, "passes on when the target falls")
	await _tap_lock()
	check(not main.player.has_lock(), "R3 again lets go")
	_key(KEY_C, true)
	await wait_ticks(1)
	_key(KEY_C, false)
	await wait_ticks(1)
	check(main.player.has_lock(), "C locks too")
	near.hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 1.0))
	await wait_ticks(2)
	check(not main.player.has_lock(), "nobody left, no lock")
	await _close(main)


func test_lock_prefers_the_strong_one() -> void:
	var main: Main = await _open_main()
	_dummy(main, Vector3(1.0, 0.05, -3.0))
	var elite: Enemy = _dummy(main, Vector3(-2.0, 0.05, -7.0), Arena.OVERSEER)
	await _tap_lock()
	check(main.player.locked == elite, "the elite comes before the nearest")
	await _close(main)


func test_lock_ignores_who_is_behind_a_wall() -> void:
	var main: Main = await _open_main()
	main.player.global_position = Vector3(-5.6, 0.05, -7.0)
	_dummy(main, Vector3(-8.4, 0.05, -7.0))
	await _tap_lock()
	check(not main.player.has_lock(), "the pillar hides the enemy")
	await _close(main)


func test_walls_and_enemies_block() -> void:
	var main: Main = await _open_main()
	main.player.global_position = Vector3(0.0, 0.05, 14.5)
	_key(KEY_S, true)
	await wait_ticks(60)
	_key(KEY_S, false)
	check(main.player.global_position.z < 16.2, "wall stops the player")
	main.player.global_position = Vector3(0.0, 0.05, 0.0)
	var enemy: Enemy = main.arena.spawn_enemy(Vector3(0.0, 0.05, -2.0))
	enemy.set_physics_process(false)
	_key(KEY_W, true)
	await wait_ticks(20)
	_key(KEY_W, false)
	check(main.player.global_position.z > -1.3, "enemy stops the player")
	await _close(main)


func test_camera_does_not_cross_walls() -> void:
	var main: Main = await _open_main()
	main.player.global_position = Vector3(0.0, 0.05, -15.5)
	main.player.reset_physics_interpolation()
	main.camera_rig._yaw = PI
	await wait_ticks(10)
	var camera: Camera3D = main.camera_rig.get_node("Camera3D")
	check(camera.global_position.z > -16.5, "camera stays inside the wall")
	await _close(main)


func test_camera_climbs_over_the_hero_with_no_room_behind() -> void:
	var main: Main = await _open_main()
	var camera: Camera3D = main.camera_rig.get_node("Camera3D")
	main.player.global_position = Vector3(0.0, 0.05, -15.5)
	main.player.reset_physics_interpolation()
	main.camera_rig._yaw = PI
	await wait_ticks(60)
	var pivot: Vector3 = main.player.global_position + Vector3.UP * CameraRig.PIVOT_HEIGHT
	check(camera.global_position.distance_to(pivot) > 2.0, "the camera is inside the hero: %.2f m" % camera.global_position.distance_to(pivot))
	# The wall of the small room is 2.5 m high: over it there is room.
	check(camera.global_position.z > -16.5 or camera.global_position.y > 2.5 + CameraRig.CAMERA_RADIUS, "camera is in the wall: %s" % camera.global_position)
	main.player.global_position = Vector3(0.0, 0.05, 0.0)
	main.player.reset_physics_interpolation()
	await wait_ticks(180)
	check_near(main.camera_rig.rotation.x, main.camera_rig._pitch, 0.02, "in the open the view goes back to the chosen pitch")
	await _close(main)


func test_pause_stops_and_resumes() -> void:
	var main: Main = await _open_main()
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await tree.process_frame
	check(tree.paused and main.pause_menu.visible, "Esc pauses")
	var start: Vector3 = main.player.global_position
	_key(KEY_W, true)
	await wait_ticks(20)
	_key(KEY_W, false)
	check(main.player.global_position.is_equal_approx(start), "player stands still while paused")
	_button(JOY_BUTTON_START, true)
	_button(JOY_BUTTON_START, false)
	await tree.process_frame
	check(not tree.paused and not main.pause_menu.visible, "Menu resumes")
	await _close(main)


func test_controller_uses_the_pause_menu() -> void:
	var main: Main = await _open_main()
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B]:
		main.screens.open(main.pause_menu)
		await tree.process_frame
		_button(button, true)
		await tree.process_frame
		_button(button, false)
		await tree.process_frame
		check(not tree.paused, "button %d resumes" % button)
	await _close(main)


func test_losing_focus_pauses() -> void:
	var main: Main = await _open_main()
	main.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(tree.paused and main.pause_menu.visible, "focus out pauses")
	main.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(tree.paused, "a second focus out does not resume")
	await _close(main)


func test_mouse_turns_the_camera() -> void:
	var main: Main = await _open_main()
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.screen_relative = Vector2(100.0, 50.0)
	event.relative = event.screen_relative
	var pitch: float = main.camera_rig.rotation.x
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await tree.process_frame
	await tree.process_frame
	check_near(main.camera_rig.get_view_yaw(), -0.3, 0.01, "yaw follows the mouse")
	check_near(main.camera_rig.rotation.x - pitch, -0.15, 0.01, "pitch follows the mouse")
	await _close(main)


func test_text_is_portuguese() -> void:
	check(TranslationServer.translate(&"CONTINUE") == &"Continuar", "pt_BR text is loaded")


func test_songs_follow_the_fight() -> void:
	var main: Main = await _open_main()
	check(main.music.song == &"music_camp", "calm before the fight")
	main.arena.wave_started.emit(1)
	check(main.music.song == &"music_battle", "a pack brings the battle song")
	main.arena.wave_cleared.emit(1)
	check(main.music.song == &"music_battle", "the song goes on between two packs")
	main.arena.wave_started.emit(8)
	check(main.music.song == &"music_boss", "the boss has its own song")
	main.arena.player_fell.emit()
	check(main.music.song == &"music_defeat", "falling has its own song")
	await _close(main)


func test_every_sound_the_game_asks_for_exists() -> void:
	for path: String in ["thief", "ember", "overseer", "devourer", "guardian", "chainer", "king"]:
		var data: EnemyData = load("res://data/enemies/%s.tres" % path)
		for sound: StringName in [data.sound_windup, data.sound_swing, data.sound_slam, data.sound_hurt, data.sound_death, data.sound_step]:
			check(sound == &"" or SoundBank.EFFECTS.has(sound), "%s asks for %s" % [path, sound])
	for sound: StringName in Rarity.SOUNDS:
		check(SoundBank.EFFECTS.has(sound), "%s exists" % sound)


func test_a_set_of_armor_covers_the_body_and_comes_off() -> void:
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	await wait_ticks(2)
	var visual: CharacterVisual = player.visual
	check(visual.has_pieces(), "the body of the hero is not cut in pieces")
	for path: String in ["set_eagle_male", "set_eagle_female", "set_steel_male", "set_steel_female", "set_lava_male", "set_lava_female", "set_silver_male"].map(func(set_name: String) -> String: return BodyLook.MODELS + set_name + ".glb"):
		visual.dress(path)
		var worn: Array[Node] = visual.find_children("Set*", "MeshInstance3D", true, false)
		check(worn.size() == CharacterVisual.PIECES.size(), "%s has %d pieces" % [path, worn.size()])
		for node: Node in worn:
			var skin: Skin = (node as MeshInstance3D).skin
			for bind: int in skin.get_bind_count():
				check((node.get_parent() as Skeleton3D).find_bone(skin.get_bind_name(bind)) >= 0, "%s asks for the bone %s" % [path, skin.get_bind_name(bind)])
	visual.dress("")
	await wait_ticks(2)
	check(visual.find_children("Set*", "MeshInstance3D", true, false).is_empty(), "the set stayed on the body")
	var helm: MeshInstance3D = visual.find_children("Helm", "MeshInstance3D", true, false)[0]
	check(helm.visible, "the own helm did not come back")
	player.queue_free()
	await tree.process_frame


func test_every_ready_class_has_the_clips_and_hits() -> void:
	for hero: HeroClass in Session.CLASSES:
		if not hero.is_ready:
			continue
		var main: Main = await _open_main()
		Session.choose(hero)
		main.player.health.setup(1000000)
		await wait_ticks(2)
		for clip: StringName in [&"idle", &"relax", &"walk", &"walk_relax", &"run", &"run_relax", &"stop", &"stop_relax", &"draw", &"sheathe", &"dodge", &"hurt", &"death"] + hero.skills().map(func(attack: AttackData) -> StringName: return attack.animation):
			check(main.player.visual.has_clip(clip), "%s has the clip %s" % [hero.id, clip])
		for attack: AttackData in hero.combo:
			check(main.player.visual.has_clip(attack.animation), "%s has the clip %s" % [hero.id, attack.animation])
		var enemy: Enemy = _dummy(main, main.player.global_position + Vector3(0, 0, -1.4))
		enemy.health.setup(1000000)
		var before: int = enemy.health.health
		_button(JOY_BUTTON_RIGHT_SHOULDER, true)
		await wait_ticks(90)
		_button(JOY_BUTTON_RIGHT_SHOULDER, false)
		check(enemy.health.health < before, "%s did not hurt anyone" % hero.id)
		await _close(main)
	Session.reset()


func _wheel(button: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func test_zoom_by_wheel_and_pad() -> void:
	var before: float = Settings.zoom
	Settings.zoom = 0.0
	var main: Main = await _open_main()
	var camera: Camera3D = main.camera_rig.get_node("Camera3D")
	await wait_ticks(90)
	check_near(camera.position.z, main.camera_rig.distance, 0.1, "no zoom")
	for i: int in 20:
		_wheel(MOUSE_BUTTON_WHEEL_UP)
	await wait_ticks(90)
	check_near(camera.position.z, main.camera_rig.distance + Settings.ZOOM_NEAR, 0.1, "the wheel comes near and stops at the limit")
	_button(JOY_BUTTON_DPAD_LEFT, true)
	_button(JOY_BUTTON_DPAD_LEFT, false)
	check_near(Settings.zoom, Settings.ZOOM_NEAR, 0.001, "alone, the arrow is of the amulets")
	_button(JOY_BUTTON_LEFT_SHOULDER, true)
	_button(JOY_BUTTON_DPAD_LEFT, true)
	_button(JOY_BUTTON_DPAD_LEFT, false)
	_button(JOY_BUTTON_LEFT_SHOULDER, false)
	check_near(Settings.zoom, Settings.ZOOM_NEAR + CameraRig.ZOOM_STEP, 0.001, "with the shoulder held the pad goes away")
	_dummy(main, Vector3(0.0, 0.05, -4.0))
	await _tap_lock()
	check(main.player.has_lock(), "locked")
	_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	check_near(Settings.zoom, Settings.ZOOM_NEAR + CameraRig.ZOOM_STEP, 0.001, "with the aim locked the wheel is of the targets")
	main.camera_rig.shake(0.3)
	var last: float = camera.h_offset
	var most: float = 0.0
	for i: int in 10:
		await tree.process_frame
		most = maxf(most, absf(camera.h_offset))
	check(most > 0.0 and most <= 0.3 * CameraRig.SHAKE_SHARE + 0.001 and last == 0.0, "the shake is softer")
	Settings.zoom = before
	await _close(main)


func test_the_screen_names_the_buttons_of_the_controller_in_use() -> void:
	Settings.using_controller = true
	Settings.is_playstation = false
	var actions: Array[StringName] = [&"attack", &"use_skill", &"dodge", &"potion", &"interact", &"equip", &"spin", &"skill_4"]
	check(actions.map(Settings.prompt) == ["RB", "LT", "B", "X", "Y", "A", "LT + X", "LT + A"], "one button for each thing")
	Settings.is_playstation = true
	check(actions.map(Settings.prompt) == ["R1", "L2", "○", "□", "△", "✕", "L2 + □", "L2 + ✕"], "the names of the PlayStation")
	check(not Settings.with_prompts(TranslationServer.translate(&"HINT_PAD")).contains("{"), "every button of the pause has a name")
	Settings.is_playstation = false
	Settings.using_controller = false
	check(Settings.is_sony_pad("PS5 Controller", "") and Settings.is_sony_pad("DualSense Wireless Controller", ""), "by the name")
	check(Settings.is_sony_pad("Wireless Controller", "030000004c050000cc09000000000000"), "by the maker")
	check(not Settings.is_sony_pad("Xbox Wireless Controller", "030000005e040000130b000000000000"), "an Xbox one")
	check(not Settings.is_sony_pad("Generic USB Joystick", ""), "a stranger")


## A button of the front both chooses in a menu and strikes: closing the menu with it does not strike.
func test_closing_a_menu_does_not_use_an_ability() -> void:
	var main: Main = await _open_main()
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B]:
		main.screens.open(main.pause_menu)
		await tree.process_frame
		_button(button, true)
		await wait_ticks(8)
		_button(button, false)
		await wait_ticks(4)
		check(not tree.paused and main.player.state == Player.State.MOVE, "button %d only closed it" % button)
		check(main.player.skill_ticks.max() == 0, "nothing was used")
	_button(JOY_BUTTON_B, true)
	await wait_ticks(3)
	_button(JOY_BUTTON_B, false)
	check(main.player.state == Player.State.DODGE, "and then it is the dodge")
	await _close(main)


func _tap_pad(button: JoyButton, ticks: int = 2) -> void:
	_button(button, true)
	await wait_ticks(ticks)
	_button(button, false)
	await wait_ticks(2)


## With the left trigger held each button of the front is an ability, and nothing of what it is alone.
func test_the_trigger_and_a_front_button_use_an_ability() -> void:
	var main: Main = await _open_main()
	var player: Player = main.player
	var icons: Array[CooldownIcon] = main.hud._skills
	player.health.damage(floori(player.health.max_health * 0.6))
	var hurt: int = player.health.health
	_stick(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await wait_ticks(4)
	check(player.skill_ticks.max() == 0 and player.state == Player.State.MOVE, "the trigger alone uses nothing")
	check(icons.all(func(icon: CooldownIcon) -> bool: return icon.is_lit and icon.size == Hud.ROW), "the four light up, all alike")
	var buttons: Array[JoyButton] = [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_B, JOY_BUTTON_A]
	for i: int in 4:
		player.skill_ticks.fill(0)
		await _tap_pad(buttons[i])
		for wait: int in 240:
			if player.skill_ticks[i] > 0:
				break
			await wait_ticks(1)
		for other: int in 4:
			check((player.skill_ticks[other] > 0) == (other == i), "button %d and ability %d" % [i, other])
		check(player.state != Player.State.DODGE, "button %d does not dodge" % i)
		for wait: int in 400:
			if player.state == Player.State.MOVE:
				break
			await wait_ticks(1)
	check(player.potion_ticks == 0 and player.health.health <= hurt, "and none of them drinks")
	check(main.hud._skill_bar.part < 1.0, "the blue bar waits for the last one")
	_stick(JOY_AXIS_TRIGGER_LEFT, 0.0)
	await wait_ticks(4)
	check(not icons[0].is_lit, "without the trigger they rest")
	await _tap_pad(JOY_BUTTON_X)
	check(player.potion_ticks > 0, "and the button drinks again")
	_key(KEY_E, true)
	await wait_ticks(2)
	_key(KEY_E, false)
	check(icons[3].action == &"skill_4" and icons[0].position.y == icons[3].position.y, "the keyboard has them in a row")
	await _close(main)


func test_the_arrow_down_chooses_the_flask() -> void:
	var main: Main = await _open_main()
	var player: Player = main.player
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	check(player.chosen_flask == Player.Flask.SURGE and main.hud._flasks[1].size == Hud.SIDE and main.hud._flasks[0].size == Hud.SMALL, "the recharge is the big one")
	await _tap_pad(JOY_BUTTON_X)
	check(player.flask_ticks.max() == 0, "with everything ready it is not wasted")
	player.skill_ticks.fill(600)
	await _tap_pad(JOY_BUTTON_X)
	check(player.skill_ticks.max() == 0 and player.flask_ticks[Player.Flask.SURGE] > 0, "every ability is ready")
	check(player.potion_ticks == 0, "the life still waits for its turn")
	player.skill_ticks.fill(600)
	await _tap_pad(JOY_BUTTON_X)
	check(player.skill_ticks.max() > 500, "not twice in a row")
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	var before: float = player.status.power()
	await _tap_pad(JOY_BUTTON_X)
	check_near(player.status.power() / before, 1.25, 0.001, "the blows are harder")
	await wait_ticks(Player.FLASK_BUFF.ticks + 5)
	check_near(player.status.power(), before, 0.001, "for some seconds")
	await _tap_pad(JOY_BUTTON_DPAD_DOWN, Player.FIRST_AGAIN_TICKS + 4)
	check(player.chosen_flask == Player.Flask.LIFE, "after the last comes the life")
	player.health.damage(floori(player.health.max_health * 0.6))
	var hurt: int = player.health.health
	await _tap_pad(JOY_BUTTON_X)
	check(player.health.health > hurt and player.potion_ticks > 0, "and it heals")
	await _close(main)


func test_the_arrows_change_the_weapon_after_the_blow() -> void:
	var main: Main = await _open_main()
	var first: ItemInstance = Session.inventory.equipped[ItemData.Slot.WEAPON]
	await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
	check(Session.inventory.equipped[ItemData.Slot.WEAPON] == first and not main.hud._weapon.shows_key, "alone, it stays")
	var broad: ItemInstance = ItemInstance.new(Session.CATALOG.find(&"sword_broad"), Rarity.RARE, 200)
	Session.collect(broad)
	Session.equip(broad)
	check(main.hud._weapon.item == broad and main.hud._weapon.shows_key, "now there is another one")
	_button(JOY_BUTTON_RIGHT_SHOULDER, true)
	await wait_ticks(4)
	_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	check(main.player.state == Player.State.ATTACK, "he strikes")
	await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
	check(Session.inventory.equipped[ItemData.Slot.WEAPON] == broad, "not in the middle of the blow")
	await wait_ticks(90)
	check(Session.inventory.equipped[ItemData.Slot.WEAPON] == first, "but right after it")
	await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
	check(Session.inventory.equipped[ItemData.Slot.WEAPON] == broad, "and back")
	_button(JOY_BUTTON_LEFT_SHOULDER, true)
	await _tap_pad(JOY_BUTTON_DPAD_RIGHT)
	_button(JOY_BUTTON_LEFT_SHOULDER, false)
	check(Session.inventory.equipped[ItemData.Slot.WEAPON] == broad, "with the shoulder held the arrow is of the camera")
	await _close(main)
	Session.reset()
