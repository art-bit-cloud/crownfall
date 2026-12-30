extends Node
## How long a frame of each place of the great bosses takes. Usage: godot --path . --resolution 1920x1080 --disable-vsync -s res://tools/play.gd -- boss_speed <boss>


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var lab: BossLab = (load("res://scenes/lab/boss_lab.tscn") as PackedScene).instantiate()
	lab.which = StringName(OS.get_cmdline_user_args()[1])
	get_tree().root.add_child(lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	lab.player.has_controls = false
	lab.player.health.setup(1000000)
	var screen: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	var eye: Camera3D = Camera3D.new()
	eye.far = 4000.0
	eye.fov = 60.0
	get_tree().root.add_child(eye)
	eye.make_current()
	await get_tree().create_timer(4.0).timeout
	for side: int in 4:
		var way: Vector3 = Vector3.BACK.rotated(Vector3.UP, side * PI / 2.0)
		eye.look_at_from_position(way * 13.6 + Vector3.UP * 3.4, way * 2.0 + Vector3.UP * 1.4)
		await get_tree().create_timer(0.5).timeout
		var card: float = 0.0
		var from: int = Time.get_ticks_usec()
		for i: int in 200:
			await get_tree().process_frame
			card += RenderingServer.viewport_get_measured_render_time_gpu(screen)
		print("SPEED side %d: %.1f ms a frame, %.1f ms on the card, %d draws, %d triangles, %d MB" % [side, (Time.get_ticks_usec() - from) / 200000.0, card / 200.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	get_tree().quit()
