class_name VharogSwamp
extends Node3D
## The drowned temple where Vharog waits: an island of mud, dark water around it, ruins, dead trees and the idol of the toad.
## The pieces come from Tripo and are prepared by art/vharog/swamp.py.

const RADIUS: float = 17.0
const SOLID: int = 65
const WET: Array[Vector3] = [Vector3(-6.0, 0.0, -5.0), Vector3(7.0, 0.0, 1.0), Vector3(-3.0, 0.0, 7.5), Vector3(4.0, 0.0, -9.0)]
const WET_RADIUS: float = 3.4
const FOLDER: String = "res://assets/models/swamp/%s.glb"

## Name, place, turn in degrees, size.
const PIECES: Array[Array] = [
	["idol", Vector3(0.0, 0.0, -19.2), 0.0, 1.0],
	["ruin", Vector3(-7.4, 0.0, -17.6), 22.0, 1.15], ["ruin_low", Vector3(7.4, 0.0, -17.6), -24.0, 1.15],
	["ruin_low", Vector3(-13.6, 0.0, -13.2), 48.0, 1.1], ["ruin", Vector3(17.6, 0.0, -7.2), -68.0, 1.2],
	["ruin_low", Vector3(-18.2, 0.0, 5.0), 104.0, 1.2], ["ruin", Vector3(12.6, 0.0, 14.2), 222.0, 1.1],
	["tree", Vector3(-19.5, -0.2, -4.0), 40.0, 1.15], ["tree", Vector3(19.0, -0.2, 3.5), 200.0, 1.25], ["tree", Vector3(-12.5, -0.2, 17.5), 110.0, 1.0],
	["tree", Vector3(12.5, -0.2, -20.5), 300.0, 1.35], ["tree", Vector3(-13.5, -0.2, -21.0), 170.0, 1.5], ["tree", Vector3(3.0, -0.2, 22.0), 20.0, 1.3],
	["tree", Vector3(27.0, -0.4, 14.0), 80.0, 1.6], ["tree", Vector3(-28.0, -0.4, 12.0), 250.0, 1.7], ["tree", Vector3(27.0, -0.4, -14.0), 10.0, 1.5],
	["tree", Vector3(-27.0, -0.4, -13.0), 130.0, 1.4], ["tree", Vector3(1.0, -0.4, -32.0), 60.0, 1.9], ["tree", Vector3(-8.0, -0.4, 31.0), 220.0, 1.7],
	["log", Vector3(-12.2, 0.0, 9.6), 38.0, 1.0], ["log", Vector3(14.4, 0.0, 7.4), 118.0, 0.85],
	["rocks", Vector3(-14.6, 0.0, 0.4), 15.0, 1.0], ["rocks", Vector3(13.8, 0.0, -11.2), 190.0, 1.15], ["rocks", Vector3(5.6, 0.0, 15.4), 80.0, 0.9],
	["boat", Vector3(-5.4, -0.05, 17.4), 24.0, 1.1],
]
## Which pieces stop who walks, with the size of the box.
const BLOCKS: Dictionary[String, Vector3] = {
	"log": Vector3(4.4, 1.5, 1.3), "rocks": Vector3(2.9, 1.7, 2.2), "ruin": Vector3(6.4, 3.0, 0.9), "ruin_low": Vector3(6.4, 2.6, 0.7), "boat": Vector3(4.2, 1.3, 1.7),
	"idol": Vector3(4.2, 5.2, 4.1),
}

const GROUND: String = """
shader_type spatial;
uniform sampler2D mud : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 wet[4];
varying vec3 where;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float broad = noise(where.xz * 0.22) * 0.6 + noise(where.xz * 0.9) * 0.4;
	float fine = noise(where.xz * 4.0);
	vec3 earth = texture(mud, where.xz * 0.30).rgb * vec3(0.62, 0.62, 0.50);
	vec3 green = texture(moss, where.xz * 0.36).rgb * vec3(0.42, 0.54, 0.24);
	float grown = smoothstep(0.50, 0.66, broad + (fine - 0.5) * 0.25);
	float soaked = smoothstep(17.6, 15.2, length(where.xz)) ;
	soaked = 1.0 - soaked;
	for (int i = 0; i < 4; i++) {
		float far = distance(where.xz, wet[i].xz) + (noise(where.xz * 1.3) - 0.5) * 1.6 + (fine - 0.5) * 0.4;
		soaked = max(soaked, 1.0 - smoothstep(wet[i].w - 1.3, wet[i].w, far));
	}
	ALBEDO = mix(earth, green, grown * (1.0 - soaked)) * mix(1.0, 0.36, soaked);
	ROUGHNESS = mix(0.95, 0.62, soaked);
	SPECULAR = mix(0.3, 0.10, soaked);
}
"""

const WATER: String = """
shader_type spatial;
render_mode depth_draw_opaque;
varying vec3 where;
float wave(vec2 p) {
	return sin(p.x * 1.3 + TIME * 0.5) * 0.5 + sin(p.y * 1.7 - TIME * 0.42 + p.x * 0.6) * 0.5 + sin(p.x * 3.9 - p.y * 2.7 + TIME * 0.8) * 0.25;
}
void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = where.xz;
	vec3 slope = vec3(wave(p + vec2(0.06, 0.0)) - wave(p), 0.0, wave(p + vec2(0.0, 0.06)) - wave(p)) * 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x, 1.0, -slope.z)), 0.0)).xyz);
	float scum = smoothstep(0.35, 0.9, sin(p.x * 0.45 + sin(p.y * 0.6) * 1.4) * 0.5 + sin(p.y * 0.8 + p.x * 0.3) * 0.5);
	ALBEDO = mix(vec3(0.010, 0.017, 0.010), vec3(0.030, 0.046, 0.014), scum);
	ROUGHNESS = mix(0.16, 0.6, scum);
	SPECULAR = mix(0.30, 0.10, scum);
}
"""

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


static func is_wet(where: Vector3) -> bool:
	if Vector2(where.x, where.z).length() > RADIUS - 1.5:
		return true
	for spot: Vector3 in WET:
		if Vector2(where.x - spot.x, where.z - spot.z).length() < WET_RADIUS - 0.4:
			return true
	return false


func _ready() -> void:
	_dice.seed = 7
	_make_ground()
	_make_limits()
	for piece: Array in PIECES:
		_put(piece[0], piece[1], deg_to_rad(piece[2]), piece[3])
	_scatter("cattail", 54, func(i: int) -> Transform3D:
		var angle: float = floorf(_dice.randf() * 13.0) / 13.0 * TAU + _dice.randf_range(-0.16, 0.16)
		var far: float = _dice.randf_range(RADIUS - 1.2, RADIUS + 4.0)
		return Transform3D(Basis(Vector3.UP, _dice.randf() * TAU).scaled(Vector3.ONE * _dice.randf_range(0.7, 1.35)), Vector3(sin(angle) * far, -0.06 if far < RADIUS + 0.6 else -0.35, cos(angle) * far)))
	_scatter("lily", 46, func(i: int) -> Transform3D:
		var angle: float = _dice.randf() * TAU
		var far: float = _dice.randf_range(RADIUS + 2.2, RADIUS + 14.0)
		return Transform3D(Basis(Vector3.UP, _dice.randf() * TAU).scaled(Vector3.ONE * _dice.randf_range(0.7, 1.3)), Vector3(sin(angle) * far, -0.23, cos(angle) * far)))
	_light(Vector3(0.0, 5.6, -16.4), Color(0.45, 0.95, 0.25), 2.6, 11.0)
	_light(Vector3(-3.6, 2.0, 16.6), Color(1.0, 0.62, 0.28), 1.6, 6.5)
	_make_mist()
	_make_fireflies()


func _put(piece: String, where: Vector3, turn: float, size: float) -> void:
	var thing: Node3D = (load(FOLDER % piece) as PackedScene).instantiate()
	thing.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), where)
	add_child(thing)
	if BLOCKS.has(piece):
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = BLOCKS[piece] * size
		_wall(shape, where + Vector3.UP * shape.size.y * 0.5, turn)
	elif piece == "tree" and Vector2(where.x, where.z).length() < RADIUS + 4.0:
		var trunk: CylinderShape3D = CylinderShape3D.new()
		trunk.radius = 1.5 * size
		trunk.height = 9.0
		_wall(trunk, where + Vector3.UP * 4.0, 0.0)


func _wall(shape: Shape3D, where: Vector3, turn: float) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = SOLID
	body.collision_mask = 0
	body.position = where
	body.rotation.y = turn
	var touch: CollisionShape3D = CollisionShape3D.new()
	touch.shape = shape
	body.add_child(touch)
	add_child(body)


## The same mesh many times, in one draw.
func _scatter(piece: String, amount: int, place: Callable) -> void:
	var sample: Node = (load(FOLDER % piece) as PackedScene).instantiate()
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = (sample.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	many.instance_count = amount
	sample.free()
	for i: int in amount:
		many.set_instance_transform(i, place.call(i))
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = many
	drawn.visibility_range_end = 46.0
	add_child(drawn)


## An island: flat where they fight, and going down under the water at the edge. The floor that is touched is flat.
func _make_ground() -> void:
	var slab: BoxShape3D = BoxShape3D.new()
	slab.size = Vector3(90.0, 1.0, 90.0)
	_wall(slab, Vector3(0.0, -0.5, 0.0), 0.0)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(6.0, 0.0), Vector2(12.0, 0.0), Vector2(16.4, 0.0), Vector2(17.6, -0.10), Vector2(18.8, -0.30), Vector2(20.5, -0.75), Vector2(24.0, -1.4)]
	const SIDES: int = 72
	for ring: Vector2 in rings:
		for k: int in SIDES + 1:
			var angle: float = TAU * k / SIDES
			var far: float = ring.x + (sin(angle * 5.0) * 0.5 + sin(angle * 11.0 + 1.0) * 0.3 if ring.y < 0.0 else 0.0)
			tool.add_vertex(Vector3(sin(angle) * far, ring.y, cos(angle) * far))
	for i: int in rings.size() - 1:
		for k: int in SIDES:
			var a: int = i * (SIDES + 1) + k
			for index: int in [a, a + 1, a + SIDES + 1, a + 1, a + SIDES + 2, a + SIDES + 1]:
				tool.add_index(index)
	tool.generate_normals()
	var island: MeshInstance3D = MeshInstance3D.new()
	island.mesh = tool.commit()
	var paint: ShaderMaterial = _paint(GROUND)
	paint.set_shader_parameter(&"mud", load("res://assets/textures/map/brown_mud_02_a.png"))
	paint.set_shader_parameter(&"moss", load("res://assets/textures/map/mud_forest_a.png"))
	var spots: Array[Vector4] = []
	for spot: Vector3 in WET:
		spots.append(Vector4(spot.x, 0.0, spot.z, WET_RADIUS))
	paint.set_shader_parameter(&"wet", spots)
	island.material_override = paint
	add_child(island)
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2.ONE * 130.0
	var water: MeshInstance3D = MeshInstance3D.new()
	water.mesh = sheet
	water.material_override = _paint(WATER)
	water.position.y = -0.24
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


func _paint(code: String) -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = code
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	return paint


## Nobody goes into the deep water. These walls do not push the camera.
func _make_limits() -> void:
	const SIDES: int = 28
	for i: int in SIDES:
		var angle: float = TAU * i / SIDES
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(4.4, 5.0, 1.0)
		_wall(shape, Vector3(sin(angle), 0.0, cos(angle)) * (RADIUS + 0.5) + Vector3.UP * 2.5, angle)
		(get_child(-1) as StaticBody3D).collision_layer = 1


func _light(where: Vector3, color: Color, energy: float, reach: float) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = where
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.light_volumetric_fog_energy = 0.7
	add_child(lamp)


## Low mist, thicker over the water.
func _make_mist() -> void:
	for ring: Array in [[Vector3(120.0, 2.6, 120.0), 0.035], [Vector3(34.0, 0.9, 34.0), 0.03]]:
		var fog: FogVolume = FogVolume.new()
		fog.size = ring[0]
		fog.position.y = (ring[0] as Vector3).y * 0.3
		var thick: FogMaterial = FogMaterial.new()
		thick.density = ring[1]
		thick.albedo = Color(0.58, 0.64, 0.58)
		thick.height_falloff = 1.2
		thick.edge_fade = 0.4
		fog.material = thick
		add_child(fog)


func _make_fireflies() -> void:
	var flies: CPUParticles3D = CPUParticles3D.new()
	flies.amount = 46
	flies.lifetime = 7.0
	flies.preprocess = 7.0
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(20.0, 1.4, 20.0)
	flies.position.y = 1.7
	flies.gravity = Vector3.ZERO
	flies.spread = 180.0
	flies.initial_velocity_min = 0.1
	flies.initial_velocity_max = 0.4
	flies.scale_amount_min = 0.5
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.018
	ball.height = 0.036
	ball.radial_segments = 6
	ball.rings = 3
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(1.1, 1.9, 0.5)
	ball.material = paint
	flies.mesh = ball
	var blink: Curve = Curve.new()
	for point: Vector2 in [Vector2(0.0, 0.0), Vector2(0.2, 1.0), Vector2(0.5, 0.25), Vector2(0.75, 1.0), Vector2(1.0, 0.0)]:
		blink.add_point(point)
	flies.scale_amount_curve = blink
	add_child(flies)
