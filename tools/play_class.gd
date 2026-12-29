extends SceneTree
## Opens the game straight in the arena with one class, to play it. It never touches the saves of the player.
## godot_console --path . -s res://tools/play_class.gd -- class=4

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var session: Node = root.get_node("Session")
	session.get("store").folder = "user://try_saves"
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.set("starts_in_menu", false)
	root.add_child(main)
	for i: int in 10:
		await physics_frame
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("class="):
			var hero: Resource = session.get("CLASSES")[int(word.trim_prefix("class="))]
			session.call("choose", hero)
			main.get("player").call("become", hero)
	if OS.get_cmdline_user_args().has("proof"):
		await create_timer(5.0).timeout
		root.get_texture().get_image().save_png("res://build/captures/play_class.png")
