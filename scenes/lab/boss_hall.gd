class_name BossHall
extends Node3D
## The two places of the test: the chapel of wax and the hall of mirrors. Round, flat and free in the middle; the pieces stay on the edge.

const RADIUS: float = 14.0
const SOLID: int = 65
const SIDES: int = 16
const PILLAR: PackedScene = preload("res://assets/models/pillar.glb")
const CANDLE: PackedScene = preload("res://assets/models/bosses/candle.glb")
const STONE: Texture2D = preload("res://assets/textures/stone_color.png")
const STONE_NORMAL: Texture2D = preload("res://assets/textures/stone_normal.png")

const MIRROR: String = """
shader_type spatial;
// Old mirror: the hall is only guessed in it, with stains and a crack or two.
uniform float seed = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * vec2(2.0, 4.0) + seed;
	float stain = smoothstep(0.5, 0.8, noise(p * 2.0) * 0.6 + noise(p * 7.0) * 0.4);
	float edge = smoothstep(0.34, 0.5, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));
	ALBEDO = mix(vec3(0.60, 0.70, 0.80), vec3(0.06, 0.07, 0.08), clamp(stain + edge * 0.7, 0.0, 1.0));
	METALLIC = 1.0;
	ROUGHNESS = 0.10 + 0.5 * stain;
	vec3 seen = reflect(-VIEW, NORMAL);
	float band = smoothstep(0.35, 0.0, abs(fract(seen.x * 0.9 + UV.y * 0.35 + seed) - 0.5));
	EMISSION = vec3(0.34, 0.36, 0.40) * band * 0.22 * (1.0 - stain) * (1.0 - edge);
}
"""

const GLASS_FLOOR: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;
// Dark polished glass: whoever has an image is seen under it.
varying vec3 where;
void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 tile = abs(fract(where.xz / 2.0) - 0.5);
	float seam = smoothstep(0.490, 0.496, max(tile.x, tile.y));
	float far = length(where.xz);
	float ring = smoothstep(0.05, 0.03, abs(far - 11.4)) + smoothstep(0.05, 0.03, abs(far - 11.8)) + smoothstep(0.04, 0.02, abs(far - 3.0));
	ALBEDO = mix(vec3(0.022, 0.022, 0.025), vec3(0.20, 0.19, 0.16), clamp(ring + seam * 0.35, 0.0, 1.0));
	METALLIC = clamp(ring, 0.0, 1.0) * 0.8;
	ROUGHNESS = 0.24;
	SPECULAR = 0.5;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALPHA = clamp(mix(0.46, 0.34, fresnel) + ring + seam * 0.3, 0.0, 1.0);
}
"""

const TILES: String = """
shader_type spatial;
// Worn slabs in rings around the middle of the chapel, with old wax between them.
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 where;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float far = length(where.xz);
	float ring = floor(far / 1.35);
	float count = max(floor((ring + 0.5) * 1.35 * TAU / 1.7), 1.0);
	float around = (atan(where.z, where.x) / TAU + 0.5 + hash(vec2(ring, 3.0))) * count;
	vec2 slab = vec2(ring, floor(around));
	float across = min(fract(far / 1.35), 1.0 - fract(far / 1.35)) * 1.35;
	float along = min(fract(around), 1.0 - fract(around)) * (far * TAU / count);
	float seam = smoothstep(0.045, 0.015, min(across, along));
	float tone = 0.72 + 0.5 * hash(slab);
	vec3 rock = texture(stone, where.xz * 0.45 + hash(slab) * 7.0).rgb;
	ALBEDO = rock * vec3(0.23, 0.205, 0.19) * tone * (1.0 - 0.75 * seam);
	ROUGHNESS = mix(0.62 + 0.25 * rock.r, 0.95, seam);
	SPECULAR = 0.35;
}
"""

var is_glass: bool = false


func _init(glass: bool = false) -> void:
	is_glass = glass


func _ready() -> void:
	_lay_floor()
	_raise_walls()
	if is_glass:
		_hang_mirrors()
	else:
		_light_candles()


func _paint(tint: Color, scale_uv: float) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_texture = STONE
	paint.albedo_color = tint
	paint.normal_enabled = true
	paint.normal_texture = STONE_NORMAL
	paint.uv1_triplanar = true
	paint.uv1_world_triplanar = true
	paint.uv1_scale = Vector3.ONE * scale_uv
	paint.roughness = 0.85
	return paint


func _tiles() -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = TILES
	paint.set_shader_parameter(&"stone", STONE)
	return paint


func _solid(shape: Shape3D, where: Vector3, turn: float, on_camera: bool) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = SOLID if on_camera else 1
	body.collision_mask = 0
	body.position = where
	body.rotation.y = turn
	var touch: CollisionShape3D = CollisionShape3D.new()
	touch.shape = shape
	body.add_child(touch)
	add_child(body)


func _box_shape(size: Vector3) -> BoxShape3D:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	return shape


func _show(mesh: Mesh, paint: Material, where: Vector3, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = paint
	piece.position = where
	piece.rotation = turn
	add_child(piece)
	return piece


func _box(size: Vector3) -> BoxMesh:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return mesh


func _lay_floor() -> void:
	_solid(_box_shape(Vector3(60.0, 1.0, 60.0)), Vector3(0.0, -0.5, 0.0), 0.0, true)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * 40.0
	if is_glass:
		var glass: ShaderMaterial = ShaderMaterial.new()
		glass.shader = Shader.new()
		glass.shader.code = GLASS_FLOOR
		glass.render_priority = -10
		_show(plane, glass, Vector3.ZERO).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dark: StandardMaterial3D = StandardMaterial3D.new()
		dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dark.albedo_color = Color(0.004, 0.004, 0.006)
		_show(plane, dark, Vector3.DOWN * 7.0)
	else:
		_show(plane, _tiles(), Vector3.ZERO)


func _raise_walls() -> void:
	var wall: StandardMaterial3D = _paint(Color(0.34, 0.33, 0.34) if not is_glass else Color(0.27, 0.255, 0.25), 0.28)
	var wide: float = 2.0 * (RADIUS + 1.6) * tan(PI / SIDES) + 0.3
	for i: int in SIDES:
		var turn: float = TAU * i / SIDES
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn)
		_show(_box(Vector3(wide, 9.0, 0.8)), wall, out * (RADIUS + 2.0) + Vector3.UP * 4.5, Vector3(0.0, turn, 0.0))
		_solid(_box_shape(Vector3(wide, 9.0, 0.8)), out * (RADIUS + 1.0) + Vector3.UP * 4.5, turn, true)
		if i % 2 == 0:
			var pillar: Node3D = PILLAR.instantiate()
			pillar.position = out.rotated(Vector3.UP, PI / SIDES) * (RADIUS + 0.9)
			pillar.rotation.y = turn
			add_child(pillar)


func _hang_mirrors() -> void:
	var gold: StandardMaterial3D = StandardMaterial3D.new()
	gold.albedo_color = Color(0.34, 0.26, 0.15)
	gold.metallic = 0.9
	gold.roughness = 0.42
	var shader: Shader = Shader.new()
	shader.code = MIRROR
	for i: int in SIDES:
		var turn: float = TAU * i / SIDES
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn)
		var where: Vector3 = out * (RADIUS + 1.52) + Vector3.UP * 3.0
		var glass: ShaderMaterial = ShaderMaterial.new()
		glass.shader = shader
		glass.set_shader_parameter(&"seed", i * 3.7)
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(2.6, 4.8)
		_show(quad, glass, where, Vector3(0.0, turn, 0.0))
		for side: float in [-1.0, 1.0]:
			_show(_box(Vector3(0.16, 5.1, 0.16)), gold, where + out.cross(Vector3.UP) * side * 1.36, Vector3(0.0, turn, 0.0))
			_show(_box(Vector3(2.9, 0.18, 0.18)), gold, where + Vector3.UP * side * 2.46, Vector3(0.0, turn, 0.0))
		if i % 4 == 1:
			_lamp(out * (RADIUS - 1.0) + Vector3.UP * 4.6, Color(1.0, 0.80, 0.58), 2.2, 11.0)


func _lamp(where: Vector3, color: Color, energy: float, reach: float) -> void:
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.position = where
	add_child(lamp)


func _light_candles() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 7
	for i: int in SIDES:
		var turn: float = TAU * (i + 0.25) / SIDES
		for k: int in 3:
			var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + (k - 1) * 0.055)
			var size: float = dice.randf_range(0.45, 1.05)
			var candle: Node3D = CANDLE.instantiate()
			candle.position = out * (RADIUS + dice.randf_range(-0.1, 0.35))
			candle.scale = Vector3(0.8, size, 0.8)
			candle.rotation.y = dice.randf() * TAU
			add_child(candle)
			var flame: WickFlame = WickFlame.new(0.42)
			flame.position = candle.position + Vector3.UP * (1.47 * size - 0.02)
			add_child(flame)
		if i % 2 == 0:
			_lamp(Vector3.FORWARD.rotated(Vector3.UP, turn) * (RADIUS - 0.9) + Vector3.UP * 1.9, Color(1.0, 0.60, 0.28), 1.3, 8.0)
