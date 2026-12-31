extends Node
## Draws the pictures of the abilities of the Riok for the bar, with his own arms, and his portrait.
## Usage: tools/film.sh -- riok_pictures     Then import the project again.

const SIZE: int = 1024
const OUT: String = "res://assets/ui/crownfall_b/habilidades/riok/%s.png"

var _view: SubViewport


func _ready() -> void:
	for word: String in ["lent_hand", "tear", "tithe", "eight_hands", "portrait"]:
		_open()
		call(&"_" + word)
		for i: int in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_keep(_view.get_texture().get_image(), word)
		_view.queue_free()
	get_tree().quit()


func _keep(image: Image, word: String) -> void:
	image.convert(Image.FORMAT_RGBA8)
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	var wide: float = 113.5 if word == "portrait" else 140.0
	for y: int in 256:
		for x: int in 256:
			var far: float = Vector2(x - 127.5, y - 127.5).length()
			image.set_pixel(x, y, Color(image.get_pixel(x, y), clampf((wide - far) / (1.0 if word == "portrait" else 8.0), 0.0, 1.0)))
	image.save_png(OUT % word if word != "portrait" else "res://assets/ui/crownfall_b/retratos/riok.png")


func _open() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i.ONE * SIZE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 40.0
	var sky: Environment = Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color(0.016, 0.010, 0.008)
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color(0.62, 0.60, 0.70)
	sky.ambient_light_energy = 0.9
	sky.glow_enabled = true
	sky.glow_intensity = 0.4
	camera.environment = sky
	camera.position.z = 4.0
	_view.add_child(camera)
	for one: Array in [[Vector3(-0.6, -0.7, 0.0), Color(1.0, 0.80, 0.55), 3.2], [Vector3(-0.3, 2.6, 0.0), Color(1.0, 0.52, 0.20), 2.6]]:
		var lamp: DirectionalLight3D = DirectionalLight3D.new()
		lamp.rotation = one[0]
		lamp.light_color = one[1]
		lamp.light_energy = one[2]
		_view.add_child(lamp)
	_light(Vector3(0, 0, -1.5), 5.2, 0.10, RiokRite.HALO * 0.22)


func _light(where: Vector3, size: float, inner: float, hot: Color = RiokRite.HALO) -> void:
	var material: ShaderMaterial = SkyRite.paint(SkyRite.CORONA if inner < 0.4 else RiokRite.RING, hot, RiokRite.EMBER)
	if inner < 0.4:
		material.set_shader_parameter(&"dark", 0.0)
	material.set_shader_parameter(&"inner", inner)
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = SkyRite.quad()
	made.material_override = material
	_view.add_child(made)
	made.position = where
	made.scale = Vector3.ONE * size


func _arm(which: String, shoulder: Vector3, wrist: Vector3, size: float, fingers: Vector3, palm: Vector3, bend: Vector3) -> void:
	var arm: RiokArm = RiokArm.make(which)
	_view.add_child(arm)
	var pose: RiokArm.Pose = RiokArm.Pose.new()
	pose.shoulder = shoulder
	pose.wrist = wrist
	pose.size = size
	pose.fingers = fingers
	pose.palm = palm
	pose.bend = bend
	arm.go(pose)


## One hand that offers itself.
func _lent_hand() -> void:
	_light(Vector3(0.05, 0.35, -0.6), 2.6, 0.55)
	_arm("high_r", Vector3(-0.75, -1.75, 0), Vector3(0.0, -0.15, 0.1), 2.9, Vector3(0.12, 1.0, 0.1), Vector3.BACK, Vector3(-1, 0, 0))


## Two hands that pull something apart.
func _tear() -> void:
	_light(Vector3(0, 0.0, -0.2), 2.2, 0.05, RiokRite.HALO * 1.2)
	_arm("low_r", Vector3(1.9, -0.9, 0), Vector3(0.72, 0.0, 0.2), 2.6, Vector3(-0.8, 0.5, 0.2), Vector3(-0.3, -0.4, 1.0), Vector3(0, -1, 0))
	_arm("low_l", Vector3(-1.9, -0.9, 0), Vector3(-0.72, 0.0, 0.2), 2.6, Vector3(0.8, 0.5, 0.2), Vector3(0.3, -0.4, 1.0), Vector3(0, -1, 0))


## The hand from above, over the ring.
func _tithe() -> void:
	_light(Vector3(0.0, -0.62, 0.0), 2.3, 0.62)
	_arm("high_l", Vector3(0.55, 2.2, -0.3), Vector3(0.0, 0.62, 0.0), 2.9, Vector3(0.0, -1.0, 0.1), Vector3.BACK, Vector3(1, 0, 0))


func _eight_hands() -> void:
	_light(Vector3.ZERO, 1.7, 0.30, RiokRite.HALO * 1.2)
	for i: int in 8:
		var out: Vector3 = Vector3.UP.rotated(Vector3.BACK, TAU * (i + 0.5) / 8.0)
		_arm(EightHands.HANDS[i], out * 2.3, out * 1.02, 1.75, -out, Vector3.BACK, out.cross(Vector3.BACK))


func _portrait() -> void:
	var whole: Node3D = (load(RiokArm.MODEL) as PackedScene).instantiate()
	_view.add_child(whole)
	var player: AnimationPlayer = whole.find_children("*", "AnimationPlayer", true, false)[0]
	player.play(&"idle")
	whole.position = Vector3(0.0, -1.68 * 2.4, 0.6)
	whole.scale = Vector3.ONE * 2.4
	whole.rotation.y = PI - 0.35
