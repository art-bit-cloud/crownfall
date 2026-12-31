extends SceneTree
## Pictures of the choice of body and hair, and of the hero in the real map with it. The saves go to a folder of their own.
## Usage: godot --path . --windowed --resolution 1280x720 -s res://tools/body_shots.gd -- <screen|map> <male|female> <hair[+mask]|helm> <rarity, -1 to 3> ...

const FOLDER: String = "user://shots_saves"

var _main: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(200.0).timeout.connect(quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	var session: Node = root.get_node("Session")
	session.get("store").folder = FOLDER
	var words: PackedStringArray = OS.get_cmdline_user_args()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.begins_in_field = false
	root.add_child(_main)
	await _wait(100)
	var hero: Resource = session.get("CLASSES")[0]
	var player: Node3D = _main.get("player")
	if words[0] == "screen":
		_main.call("_ask_new_game")
		await _wait(30)
		_main.call("_on_new_class", hero)
		await _wait(30)
	else:
		_main.get("arena").set("spawns_waves", false)
		_main.call("_begin_new", hero, BodyLook.make(BodyLook.MALE, BodyLook.HAIRS[0], true))
		await _wait(140)
		_main.get("camera_rig").call("look_to", player.call("get_facing"))
	for i: int in range(1, words.size() - 2, 3):
		var look: BodyLook = BodyLook.make(StringName(words[i]), StringName(words[i + 1].get_slice("+", 0)), words[i + 1] == "helm", StringName(words[i + 1].get_slice("+", 1)) if "+" in words[i + 1] else &"none")
		var name: String = "%s_%s_%s_%s" % [words[0], words[i], words[i + 1], words[i + 2]]
		if words[0] == "screen":
			var screen: Node = _main.get("body_screen")
			screen.set("_look", look)
			screen.set("_rarity", int(words[i + 2]))
			screen.call("_show")
			await _wait(30)
			await _save(name)
			for quarters: int in [1, 2, 3]:
				_main.call("_turn_hero", quarters)
				await _wait(30)
				await _save("%s_%d" % [name, quarters])
			_main.call("_turn_hero", 0)
		else:
			player.call("try_look", look, int(words[i + 2]))
			await _wait(20)
			await _save(name + "_idle")
			Input.action_press(&"move_forward")
			await _wait(34)
			await _save(name + "_run")
			Input.action_release(&"move_forward")
			await _wait(50)
	quit()


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame


func _save(what: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/b_%s.png" % what)
