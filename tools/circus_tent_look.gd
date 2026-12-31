extends Node
## Pictures of the inside of the great tent. Usage: tools/film.sh -- circus_tent_look <tag> --film   They go to build/captures.

## Name, where the hero stands, where he looks, how many frames go by, and the eye of a free camera, if any: from, to.
const SHOTS: Array[Array] = [
	["door", Vector3(0.0, 0.05, 23.0), Vector3.FORWARD, 60],
	["found", Vector3(0.0, 0.05, 5.5), Vector3.FORWARD, 42],
	["lit", Vector3(0.0, 0.05, 5.5), Vector3.FORWARD, 200],
	["wide", Vector3(0.0, 0.05, 5.5), Vector3.FORWARD, 20, Vector3(6.5, 5.5, 23.0), Vector3(-1.0, 4.6, -6.0)],
	["guests", Vector3(4.0, 0.05, 2.0), Vector3.RIGHT, 40, Vector3(12.0, 2.3, 1.0), Vector3(20.0, 2.6, -2.0)],
	["king", Vector3(0.0, 0.05, -3.0), Vector3.FORWARD, 170],
	["stage", Vector3(0.0, 0.05, -3.0), Vector3.FORWARD, 20, Vector3(2.4, 2.0, -9.5), Vector3(0.0, 3.4, -21.0)],
	["behind", Vector3(0.0, 0.05, -13.0), Vector3.BACK, 170],
	["end", Vector3(0.0, 0.05, 4.0), Vector3.BACK, 40],
]


func _ready() -> void:
	get_window().unfocusable = true
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var lab: CircusLab = (load("res://scenes/lab/circus_lab.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	lab.go_in()
	var eye: Camera3D = Camera3D.new()
	eye.fov = 60.0
	add_child(eye)
	for shot: Array in SHOTS:
		var ahead: Vector3 = shot[2]
		lab.player.respawn(CircusLab.FAR + (shot[1] as Vector3))
		lab.player.visual.rotation.y = ViewMath.facing_yaw(ahead)
		lab.rig.look_to(ahead, CircusLab.VIEW)
		lab.hud.visible = shot.size() < 5
		if shot.size() < 5:
			(lab.get_node("CameraRig/Camera3D") as Camera3D).make_current()
		else:
			eye.look_at_from_position(CircusLab.FAR + (shot[4] as Vector3), CircusLab.FAR + (shot[5] as Vector3))
			eye.make_current()
		var until: float = lab.tent._time + (shot[3] as int) / 60.0
		while lab.tent._time < until:
			await get_tree().process_frame
		print("%s: graphics card %.1f ms" % [shot[0], RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/tent_%s_%s.jpg" % [OS.get_cmdline_user_args()[1], shot[0]], 0.92)
	print("TENT_LOOK done; guests ", lab.tent.guests.instance_count)
	get_tree().quit()
