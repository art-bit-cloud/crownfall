extends Node
## One computer of tools/account_try.sh. The first begins a game as the Sineira and goes up to level 6; the second only continues. Each one takes
## pictures of the title and of the lobby, and closes by the same way as who plays.
## Usage: see tools/account_try.sh


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(100.0, true, false, true).timeout.connect(get_tree().quit.bind(1))
	var which: String = OS.get_cmdline_user_args()[1]
	print("account %s: line %s, nick %s, photo %s, level %d" % [which, Account.Line.keys()[Account.line], Account.nick, Account.photo != null, Session.level])
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.begins_in_field = false
	get_tree().root.add_child(main)
	await get_tree().create_timer(5.0).timeout
	print("account %s: title, save %s, level %d, class %s" % [which, Session.has_save(), Session.level, Session.hero.id])
	await _shot(which + "_titulo")
	if which == "pc1":
		main._begin_new(Session.find_class("bellringer"))
	else:
		main._begin()
	while not main.is_playing or main._is_moving:
		await get_tree().process_frame
	while which == "pc1" and Session.level < 6:
		Session.add_xp(Formulas.xp_to_next(Session.level) - Session.xp)
	await get_tree().create_timer(6.0).timeout
	await _shot(which + "_lobby")
	main._quit()


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/captures/conta_%s.png" % title)
