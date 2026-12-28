extends Node
## Pictures of the field where the hero wakes, from given places. x,y,z>x,y,z,fov in the space of the field.
## Usage: godot --path . --windowed --resolution 1600x900 -s res://tools/play.gd -- field_shots <tag> "0,2,8>0,1,-20,50" ...


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var field: Node3D = (load("res://scenes/areas/battlefield.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(field)
	RenderingServer.global_shader_parameter_set(&"damp", Battlefield.DAMP)
	RenderingServer.global_shader_parameter_set(&"hero_open", 0.0)
	var eye: Camera3D = Camera3D.new()
	add_child(eye)
	eye.make_current()
	for i: int in range(2, args.size()):
		var ends: PackedStringArray = args[i].split(">")
		var a: PackedFloat64Array = ends[0].split_floats(",")
		var b: PackedFloat64Array = ends[1].split_floats(",")
		eye.fov = b[3]
		eye.look_at_from_position(Vector3(a[0], a[1], a[2]), Vector3(b[0], b[1], b[2]))
		for k: int in 45:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg("res://build/captures/field_%s_%d.jpg" % [args[1], i - 2], 0.92)
	print("draws %d tris %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()
