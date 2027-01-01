extends Node
## The picture behind the launcher: the hero before the portal of the Sky Lobby, without the interface, larger than the window.
## The eye looks a little higher than in the game, so that the name of the game has the dark wall to itself. One picture for each angle.
## Usage: BIG= tools/small.sh -s res://tools/play.gd -- launcher_art     Pictures: build/captures/launcher_<angle>.jpg; the chosen one is launcher/fundo.jpg

const SIZE: Vector2i = Vector2i(1680, 990)
const ANGLES: Array[float] = [4.0, 8.0, 12.0]


func _ready() -> void:
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit.bind(1))
	Session.store.folder = "user://launcher_art_saves"
	Session.reset()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.begins_in_field = false
	get_tree().root.add_child(main)
	await get_tree().create_timer(1.0).timeout
	main._begin_new(Session.CLASSES[0], BodyLook.new())
	while not main.is_in_square or main._curtain.visible:
		await get_tree().process_frame
	var out: Vector3 = -main.square.spot_view(&"portal")
	main._put_hero(main.square.spot_point(&"portal") - out * 2.5, out, false)
	main.hud.hide()
	await get_tree().create_timer(3.0).timeout
	var view: SubViewport = SubViewport.new()
	view.size = SIZE
	view.world_3d = get_viewport().find_world_3d()
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var from: Camera3D = get_viewport().get_camera_3d()
	var eye: Camera3D = Camera3D.new()
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.fov = from.fov
	eye.far = from.far
	eye.attributes = from.attributes
	view.add_child(eye)
	for angle: float in ANGLES:
		eye.global_transform = from.global_transform.rotated_local(Vector3.RIGHT, deg_to_rad(angle))
		eye.make_current()
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_jpg("res://build/captures/launcher_%d.jpg" % roundi(angle), 0.9)
	get_tree().quit()
