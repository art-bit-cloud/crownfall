extends Node
## Takes the picture behind the title: arches of the map and the castle of the king, in the mist. Made once, kept in assets/ui/title/ruins.png.
## Usage: tools/small.sh -s res://tools/play.gd -- title_ruins

const SIZE: Vector2i = Vector2i(2880, 1080)
const ARCH: String = "res://assets/models/map/arch.glb"
const CASTLE: String = "res://assets/models/map/court_castle.glb"
const MIST: Color = Color(0.105, 0.130, 0.160)
## Model, place, turn and scale.
const PARTS: Array[Array] = [
	[ARCH, Vector3(-10.2, -1.2, -6.0), 0.12, 1.45],
	[ARCH, Vector3(-18.0, -2.6, -9.0), 0.2, 1.5],
	[ARCH, Vector3(-4.6, -2.4, -14.0), 0.1, 1.2],
	[ARCH, Vector3(3.6, -3.6, -26.0), 0.0, 1.2],
	[ARCH, Vector3(15.5, -1.4, -9.0), -0.2, 1.6],
	[ARCH, Vector3(24.0, -2.2, -13.0), -0.2, 1.9],
	[ARCH, Vector3(12.5, -3.2, -24.0), -0.1, 1.5],
	[CASTLE, Vector3(-13.0, -12.0, -105.0), 0.2, 0.9],
	[CASTLE, Vector3(52.0, -14.0, -120.0), -0.3, 0.95],
]


func _ready() -> void:
	var room: SubViewport = SubViewport.new()
	room.size = SIZE
	room.own_world_3d = true
	room.msaa_3d = Viewport.MSAA_8X
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room)
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = MIST
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.4, 0.52, 0.7)
	air.ambient_light_energy = 0.10
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_DEPTH
	air.fog_light_color = MIST
	air.fog_depth_begin = 8.0
	air.fog_depth_end = 260.0
	air.fog_depth_curve = 0.62
	air.fog_density = 1.0
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = air
	room.add_child(world)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 40.0
	eye.far = 400.0
	room.add_child(eye)
	eye.look_at_from_position(Vector3(0.0, 2.2, 14.0), Vector3(0.0, 2.9, 0.0))
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.72, 1.0)
	moon.light_energy = 0.35
	moon.shadow_enabled = true
	room.add_child(moon)
	moon.look_at_from_position(Vector3(6.0, 14.0, -8.0), Vector3.ZERO)
	for place: Vector3 in [Vector3(-13.0, -0.8, -3.0), Vector3(-6.4, -1.0, -10.0)] as Array[Vector3]:
		var fire: OmniLight3D = OmniLight3D.new()
		fire.light_color = Color(1.0, 0.36, 0.1)
		fire.light_energy = 0.9
		fire.omni_range = 5.5
		fire.position = place
		room.add_child(fire)
	for part: Array in PARTS:
		var model: Node3D = (load(part[0]) as PackedScene).instantiate()
		model.position = part[1]
		model.rotation.y = part[2]
		model.scale = Vector3.ONE * float(part[3])
		room.add_child(model)
	for i: int in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture: Image = room.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	picture.save_png("res://assets/ui/title/ruins.png")
	get_tree().quit()
