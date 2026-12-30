extends Node
## Pictures of the places of the great bosses. Usage: godot --path . --resolution 1280x720 -s res://tools/play.gd -- boss_view <boss> <folder> [name,x,y,z,tx,ty,tz[,fov]] ...

const VIEWS: PackedStringArray = [
	"play,0,3.4,13.6,0,1.4,2", "left,11,3.0,6,-12,2.5,-6", "right,-11,3.0,6,14,2.5,-6", "back,0,3.4,-13,0,1.6,3", "high,0,16,26,0,-2,-20", "far,0,2.2,2,-6,4,-60,40",
]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var lab: BossLab = (load("res://scenes/lab/boss_lab.tscn") as PackedScene).instantiate()
	lab.which = StringName(words[1])
	get_tree().root.add_child(lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(lab.get_node(^"Gui") as CanvasLayer).visible = false
	DirAccess.make_dir_recursive_absolute(words[2])
	lab.player.has_controls = false
	lab.player.health.setup(1000000)
	lab.boss.rests = 1000000
	var eye: Camera3D = Camera3D.new()
	eye.far = 4000.0
	get_tree().root.add_child(eye)
	eye.make_current()
	var views: PackedStringArray = words.slice(3) if words.size() > 3 else VIEWS
	for i: int in 40:
		await get_tree().physics_frame
	for view: String in views:
		var part: PackedStringArray = view.split(",")
		eye.fov = float(part[7]) if part.size() > 7 else 60.0
		eye.look_at_from_position(Vector3(float(part[1]), float(part[2]), float(part[3])), Vector3(float(part[4]), float(part[5]), float(part[6])))
		for i: int in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [words[2], words[1], part[0]])
	get_tree().quit()
