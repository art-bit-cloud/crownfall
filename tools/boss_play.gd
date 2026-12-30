extends Node
## Pictures of a fight with the camera of the game. Usage: godot --path . --fixed-fps 60 --resolution 1280x720 -s res://tools/play.gd -- boss_play <boss> <folder>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	seed(5)
	var lab: BossLab = (load("res://scenes/lab/boss_lab.tscn") as PackedScene).instantiate()
	lab.which = StringName(words[1])
	get_tree().root.add_child(lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DirAccess.make_dir_recursive_absolute(words[2])
	for i: int in 6:
		for t: int in 75:
			lab.player.health.setup(1000000)
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [words[2], words[1], i])
	get_tree().quit()
