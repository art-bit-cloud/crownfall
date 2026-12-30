extends Node
## The picture behind the launcher: the title of the game without the menu, twice the size of the window.
## Usage: tools/film.sh -- launcher_art     It writes launcher/fundo.jpg

const SIZE: Vector2i = Vector2i(1920, 1080)


func _ready() -> void:
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	Session.store.folder = "user://launcher_art_saves"
	Session.reset()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().create_timer(2.0).timeout
	var view: SubViewport = SubViewport.new()
	view.size = SIZE
	view.world_3d = get_viewport().find_world_3d()
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var from: Camera3D = get_viewport().get_camera_3d()
	var eye: Camera3D = Camera3D.new()
	eye.fov = from.fov
	eye.far = from.far
	eye.attributes = from.attributes
	view.add_child(eye)
	eye.global_transform = from.global_transform
	eye.make_current()
	await get_tree().create_timer(3.0).timeout
	view.get_texture().get_image().save_jpg("res://launcher/fundo.jpg", 0.88)
	get_tree().quit()
