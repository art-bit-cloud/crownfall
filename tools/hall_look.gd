extends Node
## Pictures of the halls of the castle, alone, by the views written in the scene.
## Usage: tools/small.sh -s res://tools/play.gd -- hall_look <tag> [view ...]     Pictures: build/captures/hall_<tag>_<view>.jpg


func _ready() -> void:
	get_window().unfocusable = true
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var hall: CastleHall = (load("res://scenes/areas/lobby_hall.tscn") as PackedScene).instantiate()
	add_child(hall)
	RenderingServer.global_shader_parameter_set(&"damp", Lobby.DAMP)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 60.0
	eye.far = 800.0
	add_child(eye)
	eye.make_current()
	for view: Array in hall.views:
		if words.size() > 2 and not String(view[0]) in words:
			continue
		eye.look_at_from_position(view[1], view[2])
		for i: int in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print(view[0], " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " triangles ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/hall_%s_%s.jpg" % [words[1], view[0]], 0.9)
	get_tree().quit()
