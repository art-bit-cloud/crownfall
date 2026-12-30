extends Node
## Plays from the gate of the castle to the Captive Sky with a simple bot, and takes pictures on the way.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1280x720 -s res://tools/play.gd -- throne_play <tag> [class] [quick]
## fight: stops when the king falls, to measure with --headless --fixed-fps 60.
## quick: the king falls at once, to see only what comes after him.

const FOLDER: String = "user://throne_saves"

var _main: Main
var _tag: String


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(170.0).timeout.connect(func() -> void: print("THRONE_FAIL time"); _shot("fail"); get_tree().quit(1))
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_tag = words[1]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	Session.choose(Session.find_class(words[2] if words.size() > 2 else "warrior"))
	Session.campaign.go_to(&"throne")
	# what the road gives: the weapon of the cart, the armor of the chest and the experience of the packs and of the guard
	if words.has("fight") or words.has("--film"):
		Session.level = 3
		Session.equip(Journey._find_of(ItemData.Slot.WEAPON, &"sword_balanced", Rarity.RARE, 4))
		Session.equip(Journey._find_of(ItemData.Slot.ARMOR, &"armor", Rarity.EPIC, 6))
	Session.is_saving = true
	Session.save_now()
	Session.finish_saving()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(_main)
	await get_tree().create_timer(1.5).timeout
	_main._continue()
	while _main.throne == null or _main._curtain.visible:
		await get_tree().process_frame
	await _shot("1_enter")
	await _walk(Vector3(3.0, 0.0, 10.4))
	var fight: ThroneFight = _main.throne
	while fight.scene == null or not fight.scene.is_running:
		await get_tree().process_frame
	for moment: float in [1.0, 2.9, 3.6, 5.0, 6.5, 8.6]:
		while fight.scene != null and fight.scene.clock < moment:
			await get_tree().process_frame
		await _shot("2_scene_%.1f" % moment)
	while fight.part != ThroneFight.Part.FIGHT:
		await get_tree().process_frame
	await _shot("3_fight")
	var from: int = Time.get_ticks_msec()
	var ticks: int = Engine.get_physics_frames()
	var falls: int = 0
	if words.has("quick"):
		await get_tree().create_timer(1.0).timeout
		fight.king.health.damage(int(fight.king.health.max_health * 0.6))
		await get_tree().create_timer(3.0).timeout
		await _shot("4_half")
		fight.king.health.damage(999999)
	else:
		falls = await _bot(fight)
	if words.has("fight"):
		print("KING_DOWN ticks %d, falls %d, health %d of %d" % [Engine.get_physics_frames() - ticks, falls, _main.player.health.health, _main.player.health.max_health])
		get_tree().quit()
		return
	print("KING_DOWN %.1f s, falls %d, health %d of %d" % [(Time.get_ticks_msec() - from) / 1000.0, falls, _main.player.health.health, _main.player.health.max_health])
	while fight.part != ThroneFight.Part.OPEN:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	await _shot("5_open")
	for goal: Vector3 in [Vector3(12.0, 0.0, 2.0), Vector3(9.0, 0.0, -4.5), Vector3(8.4, 0.0, -9.5), Vector3(3.0, 8.0, -29.0)]:
		await _walk(goal)
	await _shot("6_door")
	await _walk(Vector3(3.0, 0.0, -47.0))
	await _shot("7_dungeon")
	await _walk(Vector3(3.0, 0.0, -66.0))
	await _shot("8_breach")
	_walk(Vector3(3.0, 0.0, -83.0))
	while not _main.is_in_square or _main._curtain.visible:
		await get_tree().process_frame
	await _shot("9_heaven")
	print("LENS ", _main.camera.current, " ", _main.camera.global_position, " hero ", _main.player.global_position)
	await get_tree().create_timer(0.3).timeout
	await _shot("9b_heaven")
	while _main._is_moving:
		await get_tree().process_frame
	await get_tree().create_timer(1.3).timeout
	await _shot("a_crown")
	print("THRONE_OK chapter %s, fallen %s, crown %s, controls %s" % [Session.campaign.chapter, Session.campaign.fallen, Session.campaign.crown, _main.player.has_controls])
	get_tree().quit()


func _walk(goal: Vector3) -> void:
	Input.action_press(&"move_forward")
	while _main.court != null and _main.player.has_controls:
		var way: Vector3 = _main.court.to_global(goal) - _main.player.global_position
		way.y = 0.0
		if way.length() < 0.7:
			break
		_main.camera_rig._yaw = lerp_angle(_main.camera_rig._yaw, ViewMath.facing_yaw(way.normalized()), 0.2)
		await get_tree().physics_frame
	Input.action_release(&"move_forward")
	print("AT %s for %s, controls %s, frame %d" % [_main.court.to_local(_main.player.global_position).snappedf(0.1) if _main.court != null else Vector3.ZERO, goal, _main.player.has_controls, Engine.get_physics_frames()])


## Goes to the king, strikes, uses what is ready, leaves some of the blows, and drinks when it is bad.
func _bot(fight: ThroneFight) -> int:
	var falls: int = 0
	var was_dead: bool = false
	var hero: Player = _main.player
	var tick: int = 0
	while fight.part in [ThroneFight.Part.WAIT, ThroneFight.Part.SCENE, ThroneFight.Part.FIGHT]:
		await get_tree().physics_frame
		tick += 1
		for action: StringName in [&"attack", &"dodge", &"potion"] + Array(Player.SKILLS):
			Input.action_release(action)
		if hero.is_dead():
			if not was_dead:
				falls += 1
				print("KING_LEFT %d%% at the fall %d, tick %d" % [100 * fight.king.health.health / fight.king.health.max_health, falls, Engine.get_physics_frames()])
			was_dead = true
			continue
		was_dead = false
		if not is_instance_valid(fight.king) or fight.part != ThroneFight.Part.FIGHT:
			if fight.part == ThroneFight.Part.WAIT:
				await _walk(Vector3(3.0, 0.0, 10.4))
			continue
		var king: FirstKing = fight.king
		var way: Vector3 = king.global_position - hero.global_position
		way.y = 0.0
		_main.camera_rig._yaw = ViewMath.facing_yaw(way.normalized())
		if way.length() > 2.3:
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
		if hero.health.health * 2 < hero.health.max_health and tick % 10 == 0:
			Input.action_press(&"potion")
		elif king.state == Enemy.State.ATTACK and king._state_ticks == king._attack.startup_ticks - 10 and randf() < 0.55:
			Input.action_press(&"dodge")
		elif way.length() < 3.0 and tick % 8 == 0:
			Input.action_press(Player.SKILLS[randi() % 4] if tick % 40 == 0 else &"attack")
	Input.action_release(&"move_forward")
	return falls


func _shot(title: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/tp_%s_%s.jpg" % [_tag, title], 0.88)
