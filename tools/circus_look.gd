extends Node
## Pictures of the kingdom of the circus. Usage: tools/film.sh -- circus_look <tag> --film [view=name ...]   They go to build/captures.

## Where the eye is, what it looks at, the angle of the lens and where the hero stands. An angle of 0 is the camera of the game.
const VIEWS: Dictionary[String, Array] = {
	"art": [Vector3(0.4, 3.2, 25.0), Vector3(0.4, 6.6, 0.0), 52.0, Vector3(-0.9, 0.05, 13.5)],
	"game": [Vector3.ZERO, Vector3.FORWARD, 0.0, Vector3(-0.6, 0.05, 15.0)],
	"town": [Vector3.ZERO, Vector3.FORWARD, 0.0, Vector3(1.5, 0.05, -9.0)],
	"plaza": [Vector3(9.0, 2.6, -44.0), Vector3(-1.0, 4.0, -66.0), 58.0, Vector3(5.0, 0.05, -52.0)],
	"crowd": [Vector3(3.0, 2.2, -26.5), Vector3(-3.0, 1.3, -36.0), 55.0, Vector3(4.0, 0.05, -33.0)],
	"back": [Vector3(4.0, 3.0, -30.0), Vector3(0.0, 6.0, 0.0), 58.0, Vector3(3.0, 0.05, -22.0)],
	"left": [Vector3(1.0, 2.4, -20.0), Vector3(-30.0, 4.0, -34.0), 62.0, Vector3(-3.0, 0.05, -22.5)],
	"tent": [Vector3.ZERO, Vector3.FORWARD, 0.0, Vector3(14.0, 0.05, -92.0)],
	"arrive": [Vector3(0.0, 2.6, 36.0), Vector3(0.0, 6.0, 0.0), 75.0, Vector3(-0.6, 0.05, 27.0)],
	"out": [Vector3(3.0, 2.2, -4.0), Vector3(0.0, 4.0, 30.0), 62.0, Vector3(0.5, 0.05, 6.0)],
	"faces": [Vector3(-3.4, 1.35, -30.8), Vector3(-3.6, 1.15, -36.0), 48.0, Vector3(-2.6, 0.05, -27.0)],
	"mid": [Vector3.ZERO, Vector3.FORWARD, 0.0, Vector3(4.0, 0.05, -68.0)],
	"king": [Vector3.ZERO, Vector3.FORWARD, 0.0, Vector3(-0.6, 0.05, 13.0)],
	"kingnear": [Vector3(1.8, 1.8, -5.5), Vector3(0.4, 1.7, -11.0), 40.0, Vector3(-0.6, 0.05, 13.0)],
	"backs": [Vector3(4.4, 1.7, -25.5), Vector3(-1.5, 1.2, -36.0), 40.0, Vector3(3.6, 0.05, -28.0)],
	"ring": [Vector3.ZERO, Vector3(-0.8, 0.0, -0.5), 0.0, Vector3(3.6, 0.05, -44.0), 330],
	"red": [Vector3.ZERO, Vector3.BACK, 0.0, Vector3(3.6, 0.05, -44.0)],
	"above": [Vector3(60.0, 90.0, 60.0), Vector3(2.0, 0.0, -80.0), 62.0, Vector3(-0.6, 0.05, 15.0)],
}


func _ready() -> void:
	get_window().unfocusable = true
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var lab: CircusLab = (load("res://scenes/lab/circus_lab.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	lab.player.has_controls = false
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var eye: Camera3D = Camera3D.new()
	eye.far = 700.0
	add_child(eye)
	var wanted: Array = Array(words).filter(func(word: String) -> bool: return word.begins_with("view=")).map(func(word: String) -> String: return word.trim_prefix("view="))
	for view: String in VIEWS:
		if not wanted.is_empty() and not view in wanted:
			continue
		var from: Vector3 = VIEWS[view][0]
		var lens: float = VIEWS[view][2]
		lab.player.respawn(VIEWS[view][3])
		lab.player.has_controls = lens == 0.0
		lab.player.visual.rotation.y = ViewMath.facing_yaw(Vector3.FORWARD)
		lab.hud.visible = lens == 0.0
		if lens == 0.0:
			lab.land.hero = lab.player
			lab.rig.look_to(VIEWS[view][1], CircusLab.VIEW)
			(lab.get_node("CameraRig/Camera3D") as Camera3D).make_current()
		else:
			eye.fov = lens
			eye.look_at_from_position(from, VIEWS[view][1])
			eye.make_current()
		lab.land.hero = lab.player if lens == 0.0 else null
		if view in ["faces", "backs"]:
			lab.land.hero = lab.player
			for doll: Node3D in lab.land._dolls:
				lab.land._look_at_hero(doll)
			lab.land.hero = null
		for i: int in (VIEWS[view][4] if VIEWS[view].size() > 4 else 70):
			await get_tree().process_frame
		print("%s: graphics card %.1f ms" % [view, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/circus_%s_%s.jpg" % [words[1], view], 0.92)
	print("CIRCUS_LOOK done; triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " video MB ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576)
	get_tree().quit()
