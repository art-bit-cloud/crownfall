extends Node
## Photographs Grito de Guerra on the grass of the open world. tools/small.sh -s res://tools/play.gd -- cry_world --mundo

const SHOTS: Array[int] = [26, 38, 46, 60, 80, 140]

var _main: Main


func _ready() -> void:
	get_tree().create_timer(80.0).timeout.connect(get_tree().quit.bind(1))
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await get_tree().create_timer(0.5).timeout
	Session.reset()
	Session.choose(Session.CLASSES[1])
	while not _main.is_playing or _main._is_moving or _main._curtain.visible:
		await get_tree().process_frame
	var here: Vector3 = _main.player.global_position
	_main.player.respawn(_main.field.ground_point(here.x + 14.0, here.z))
	await get_tree().create_timer(1.0).timeout
	Input.action_press(&"skill_4")
	for tick: int in SHOTS[-1] + 1:
		await get_tree().physics_frame
		if tick == 1:
			Input.action_release(&"skill_4")
		if tick in SHOTS:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://build/captures/cry_world_%03d.jpg" % tick)
	print("done ", _main.player.hero.id)
	get_tree().quit()
