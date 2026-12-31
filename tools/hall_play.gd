extends Node
## Plays the halls of the castle with a simple bot, from the gate to the king, with pictures on the way.
## Usage: tools/small.sh -s res://tools/play.gd -- hall_play <tag> [class]     To measure only: --headless --fixed-fps 60

const FOLDER: String = "user://hall_saves"
const GOALS: Array[Vector3] = [Vector3(0.0, 0.0, -11.0), Vector3(0.5, 0.0, -28.0), Vector3(4.0, 0.0, -32.0), Vector3(31.0, 0.0, -32.0), Vector3(45.0, 0.0, -32.0)]

var _main: Main
var _tag: String
var _shots: int = 0


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_tag = words[1]
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	Session.choose(Session.find_class(words[2] if words.size() > 2 else "warrior"))
	Session.campaign.go_to(&"hall")
	# what the road gives, as in throne_play
	Session.level = 3
	Session.equip(Journey._find_of(ItemData.Slot.WEAPON, &"sword_balanced", Rarity.RARE, 4))
	Session.equip(Journey._find_of(ItemData.Slot.ARMOR, &"armor", Rarity.EPIC, 6))
	Session.is_saving = true
	Session.save_now()
	Session.finish_saving()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(_main)
	await get_tree().create_timer(1.0).timeout
	_main._continue()
	while _main.hall_walk == null or _main._curtain.visible:
		await get_tree().process_frame
	await _shot("enter")
	var from: int = Engine.get_physics_frames()
	var falls: int = 0
	var low: float = 1.0
	var was_dead: bool = false
	var goal: int = 0
	var tick: int = 0
	var hero: Player = _main.player
	while _main.hall != null and hero.has_controls:
		await get_tree().physics_frame
		if _main.hall == null:
			break
		tick += 1
		if tick > 60 * 150:
			print("HALL_FAIL time, at %s, beaten %d" % [_main.hall.to_local(hero.global_position), _main.hall_walk.beaten])
			break
		for action: StringName in [&"attack", &"dodge", &"potion"] + Array(Player.SKILLS):
			Input.action_release(action)
		if hero.is_dead():
			falls += 0 if was_dead else 1
			was_dead = true
			goal = 0
			continue
		was_dead = false
		low = minf(low, float(hero.health.health) / hero.health.max_health)
		var foe: Enemy = null
		for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
			if (enemy as Enemy).is_alive() and (foe == null or hero.global_position.distance_to((enemy as Enemy).global_position) < hero.global_position.distance_to(foe.global_position)):
				foe = enemy
		var to: Vector3 = foe.global_position if foe != null else _main.hall.to_global(GOALS[goal])
		var way: Vector3 = to - hero.global_position
		way.y = 0.0
		_main.camera_rig._yaw = lerp_angle(_main.camera_rig._yaw, ViewMath.facing_yaw(way.normalized()), 0.12)
		if way.length() > (2.0 if foe != null else 0.6):
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
			if foe == null and goal < GOALS.size() - 1:
				goal += 1
		if foe != null and way.length() < 3.0 and tick % 8 == 0:
			Input.action_press(Player.SKILLS[randi() % 4] if tick % 40 == 0 else &"attack")
		if tick % 240 == 0:
			_shot("t%02d" % (tick / 60))
	Input.action_release(&"move_forward")
	print("HALL_DONE %.1f s, falls %d, lowest health %d%%" % [(Engine.get_physics_frames() - from) / 60.0, falls, low * 100])
	while _main.throne == null or _main._curtain.visible:
		await get_tree().process_frame
	await _shot("throne")
	get_tree().quit()


func _shot(title: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/hp_%s_%s.jpg" % [_tag, title], 0.88)
