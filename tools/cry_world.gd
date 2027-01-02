extends Node
## Photographs the last ability of a class on the grass of the open world. tools/small.sh -s res://tools/play.gd -- cry_world --mundo
## class=3: another class, in the order of Session.CLASSES, and at=28,61: other moments. Without them, Grito de Guerra.

var _shots: PackedInt32Array = [26, 38, 46, 60, 80, 140]
var _which: int = 1
var _main: Main


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("class="):
			_which = int(word.trim_prefix("class="))
		elif word.begins_with("at="):
			_shots.clear()
			for tick: String in word.trim_prefix("at=").split(","):
				_shots.append(int(tick))
	get_tree().create_timer(80.0).timeout.connect(get_tree().quit.bind(1))
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().create_timer(0.5).timeout
	Session.reset()
	Session.choose(Session.CLASSES[_which])
	while not _main.is_playing or _main._is_moving or _main._curtain.visible:
		await get_tree().process_frame
	var here: Vector3 = _main.player.global_position
	_main.player.respawn(_main.field.ground_point(here.x + 14.0, here.z))
	await get_tree().create_timer(1.0).timeout
	Input.action_press(&"skill_4")
	for tick: int in _shots[-1] + 1:
		await get_tree().physics_frame
		if tick == 1:
			Input.action_release(&"skill_4")
		if tick in _shots:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://build/captures/cry_world_%d_%03d.jpg" % [_which, tick])
	print("done ", _main.player.hero.id)
	get_tree().quit()
