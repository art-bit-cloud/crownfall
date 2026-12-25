extends SceneTree
## Saves screenshots of both cameras and the pause menu to build/captures.
## Usage: godot --path . --windowed --resolution 1920x1080 -s res://tools/capture.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	FileAccess.open("res://build/.gdignore", FileAccess.WRITE)
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	await _save("third_person")
	main.camera_rig.set_mode(CameraRig.Mode.TOP_DOWN)
	await create_timer(0.3).timeout
	await _save("top_down")
	main.pause_menu.set_paused(true)
	await create_timer(0.3).timeout
	await _save("pause")
	quit()


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/captures/%s.png" % name)
