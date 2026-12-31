extends Node
## Draws the portrait and the pictures of the abilities of the Mago dos Corvos for the bar, with the effects of the game itself.
## The portrait comes from the approved sketch.      Usage: tools/film.sh -- crow_pictures     Then import the project again.

const SIZE: int = 1024
const OUT: String = "res://assets/ui/crownfall_b/"
const SKETCH: String = "res://docs/estudos/esbocos/mago_dos_corvos.png"

var _view: SubViewport


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT + "habilidades/crow_mage")
	_portrait()
	for word: String in ["disc", "eclipse", "star", "orbit"]:
		_open()
		call(&"_" + word)
		for i: int in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_keep(_view.get_texture().get_image(), word)
		_view.queue_free()
	get_tree().quit()


func _portrait() -> void:
	var sketch: Image = Image.load_from_file(ProjectSettings.globalize_path(SKETCH))
	sketch.convert(Image.FORMAT_RGBA8)
	var share: float = sketch.get_width() / 864.0
	var part: Image = sketch.get_region(Rect2i(Vector2i(Vector2(250.0, 78.0) * share), Vector2i.ONE * int(384.0 * share)))
	part.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	for y: int in 256:
		for x: int in 256:
			var far: float = Vector2(x - 127.5, y - 127.5).length()
			var back: Color = Color(0.030, 0.026, 0.030).lerp(Color(0.13, 0.035, 0.035), clampf(1.0 - far / 125.0, 0.0, 1.0))
			var over: Color = part.get_pixel(x, y)
			var color: Color = back.lerp(Color(over.r * 1.25, over.g * 1.2, over.b * 1.2), over.a)
			part.set_pixel(x, y, Color(color, clampf(113.5 - far, 0.0, 1.0)))
	part.save_png(OUT + "retratos/crow_mage.png")


func _keep(image: Image, word: String) -> void:
	image.convert(Image.FORMAT_RGBA8)
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	for y: int in 256:
		for x: int in 256:
			var far: float = Vector2(x - 127.5, y - 127.5).length()
			image.set_pixel(x, y, Color(image.get_pixel(x, y), clampf((140.0 - far) / 8.0, 0.0, 1.0)))
	image.save_png(OUT + "habilidades/crow_mage/%s.png" % word)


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
	sky.background_color = Color(0.012, 0.008, 0.014)
	sky.glow_enabled = true
	sky.glow_intensity = 0.5
	camera.environment = sky
	camera.position.z = 4.0
	_view.add_child(camera)
	# A breath of red and violet behind everything.
	var mist: ShaderMaterial = SkyRite.paint(SkyRite.CORONA, SkyRite.HOT * 0.35, SkyRite.DEEP * 0.8)
	mist.set_shader_parameter(&"dark", 0.0)
	mist.set_shader_parameter(&"inner", 0.10)
	_put(SkyRite.quad(), mist, Vector3(0, 0, -1.5), 5.4)


func _put(mesh: Mesh, material: Material, where: Vector3, size: float, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var made: MeshInstance3D = MeshInstance3D.new()
	made.mesh = mesh
	made.material_override = material
	_view.add_child(made)
	made.position = where
	made.rotation = turn
	made.scale = Vector3.ONE * size
	return made


func _light(where: Vector3, size: float, dark: float, inner: float, hot: Color = SkyRite.HOT) -> void:
	var material: ShaderMaterial = SkyRite.paint(SkyRite.CORONA, hot)
	material.set_shader_parameter(&"dark", dark)
	material.set_shader_parameter(&"inner", inner)
	_put(SkyRite.quad(), material, where, size)


## A streak from one place to another, thinner and thinner.
func _streak(from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	for i: int in 26:
		var t: float = i / 25.0
		_light(from.lerp(to, t) + Vector3(sin(i * 2.4), cos(i * 1.7), 0.0) * 0.03 * t - Vector3(0, 0, 0.1 + 0.02 * i), wide * (1.0 - t * 0.85), 0.0, 0.05, color * (1.0 - t * 0.7))


func _disc() -> void:
	for one: Array in [[Vector3(0.92, 0.88, 0), 0.72], [Vector3(1.06, -0.22, 0), 0.62], [Vector3(0.46, -1.08, 0), 0.60]]:
		_streak(one[0] * 0.9, Vector3(-0.2, 0.0, 0), 0.62, SkyRite.HOT * 0.7)
		_put(SkyRite.quad(), SkyRite.paint(SkyRite.DISC), one[0], one[1], Vector3(-0.3, 0.3, 0))
	_put(SkyRite.quad(), SkyRite.paint(SkyRite.DISC), Vector3(-0.32, 0.06, 0.2), 2.05, Vector3(-0.25, 0.35, 0))


func _eclipse() -> void:
	var ground: ShaderMaterial = SkyRite.paint(Eclipse.FLOOR)
	_put(SkyRite.plate(), ground, Vector3(0, -0.88, -0.2), 2.6, Vector3(0.42, 0, 0))
	_light(Vector3(0, 0.42, 0.3), 2.3, 1.0, 0.42)


func _star() -> void:
	_streak(Vector3(-0.35, -0.42, 0), Vector3(1.35, 1.35, 0), 1.5, TornStar.GOLD)
	_light(Vector3(-0.38, -0.45, 0.1), 3.0, 0.0, 0.10, TornStar.GOLD)
	_put(SkyRite.ball(), SkyRite.paint(TornStar.STAR), Vector3(-0.38, -0.45, 0.2), 0.36)


func _orbit() -> void:
	for wide: float in [2.0, 2.7]:
		var way: ShaderMaterial = SkyRite.paint(SkyRite.SHOCK)
		way.set_shader_parameter(&"is_orbit", 1.0)
		_put(SkyRite.plate(), way, Vector3.ZERO, wide, Vector3(0.45, 0, -0.25))
	var places: Array[Vector3] = [Vector3(-1.05, 0.62, 0.1), Vector3(1.05, 0.52, 0.1), Vector3(-0.86, -0.72, 0.4), Vector3(0.72, -0.82, 0.4)]
	for i: int in 4:
		_world(FallingPlanets.WORLDS[[1, 2, 3, 5][i]], places[i], 0.20 + 0.03 * i)
	_world(FallingPlanets.WORLDS[6], Vector3(0, 0.05, 0.2), 0.58)
	var dust: ShaderMaterial = ShaderMaterial.new()
	dust.shader = FallingPlanets.RINGS
	dust.set_shader_parameter(&"noise", Vfx.NOISE)
	_put(SkyRite.plate(), dust, Vector3(0, 0.05, 0.2), 2.3, Vector3(0.42, 0, 0.30))


func _world(data: Array, where: Vector3, size: float) -> void:
	var material: ShaderMaterial = SkyRite.paint(FallingPlanets.PLANET)
	for pair: Array in [[&"low", data[2]], [&"high", data[3]], [&"cracks", data[4]], [&"rim", data[5]]]:
		var color: Color = pair[1]
		material.set_shader_parameter(pair[0], Vector3(color.r, color.g, color.b))
	material.set_shader_parameter(&"bands", data[6])
	_put(SkyRite.ball(), material, where, size, Vector3(0.3, 0.8, 0.2))
