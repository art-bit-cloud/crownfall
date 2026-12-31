extends Node
## Pictures of the court of the first king and of the dungeon, alone, by the views written in the scene.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1280x720 -s res://tools/play.gd -- throne_look <tag> [view ...]
## Pictures: build/captures/throne_<tag>_<view>.jpg


func _ready() -> void:
	get_window().unfocusable = true
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var court: ThroneCourt = (load("res://scenes/areas/lobby_throne.tscn") as PackedScene).instantiate()
	add_child(court)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 60.0
	eye.far = 800.0
	add_child(eye)
	eye.make_current()
	var king: Node3D = (load("res://assets/models/king.glb") as PackedScene).instantiate()
	add_child(king)
	king.position = Vector3(8.0, 0.0, 3.0)
	await get_tree().create_timer(1.0).timeout
	for view: Array in court.views:
		if words.size() > 2 and not String(view[0]) in words:
			continue
		eye.look_at_from_position(view[1], view[2])
		court.get_node(^"WorldEnvironment").environment.fog_enabled = view[0] != "above"
		court.get_node(^"WorldEnvironment").environment.volumetric_fog_enabled = view[0] != "above"
		for i: int in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/throne_%s_%s.jpg" % [words[1], view[0]], 0.9)
	get_tree().quit()
