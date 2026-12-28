extends Node
## Pictures of the opening at some seconds, as the player sees it, or of the talk with "talk".
## Usage: godot --path . --windowed --resolution 1600x900 -s res://tools/play.gd -- opening_shots <tag> 3.5 8 21 ... [free:x,y,z>x,y,z,fov]

const FOLDER: String = "user://film_saves"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.store.folder = FOLDER
	Session.reset()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	for i: int in 30:
		await get_tree().process_frame
	main._ask_new_game()
	main._on_new_name("Arthur", BodyLook.new(), Session.CLASSES[0])
	while main.opening == null or not main.opening._is_running:
		await get_tree().process_frame
	var free: Camera3D = Camera3D.new()
	main.field.add_child(free)
	var number: int = 0
	for i: int in range(2, args.size()):
		if args[i].begins_with("free:"):
			var ends: PackedStringArray = args[i].trim_prefix("free:").split(">")
			var a: PackedFloat64Array = ends[0].split_floats(",")
			var b: PackedFloat64Array = ends[1].split_floats(",")
			free.fov = b[3]
			free.look_at_from_position(main.field.to_global(Vector3(a[0], a[1], a[2])), main.field.to_global(Vector3(b[0], b[1], b[2])))
			free.make_current()
			continue
		main.opening.jump(float(args[i]) - 0.35)
		while main.opening.clock < float(args[i]) and not main.opening.is_done:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg("res://build/captures/open_%s_%d.jpg" % [args[1], number], 0.92)
		number += 1
	get_tree().quit()
