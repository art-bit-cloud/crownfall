class_name LivingShadow
extends Node3D
## Turns a body into shadow: the paint of what is solid, the veil of smoke around it, the wisps that rise from it and the stain on
## the ground. It is only looks. Freeing it takes the smoke away; the paint is given back by who asked (CharacterVisual).

const BODY: Shader = preload("res://scenes/components/living_shadow.gdshader")
const VEIL: Shader = preload("res://scenes/components/living_shadow_veil.gdshader")
const WISP: Shader = preload("res://scenes/components/living_shadow_smoke.gdshader")
## How far each layer of the veil goes, in metres, how fast it rises and how thick it is.
const VEILS: Array[Vector3] = [Vector3(0.030, 0.45, 0.90), Vector3(0.055, 0.75, 0.55)]
## Where the smoke comes from: bone, wisps, size of the source and of the wisp, in metres, and how long each one lives.
const SOURCES: Array[Array] = [
	["hips", 30, Vector3(0.28, 0.42, 0.24), 0.62, 1.9],
	["spine", 18, Vector3(0.26, 0.20, 0.16), 0.52, 1.6],
	["head", 8, Vector3(0.08, 0.06, 0.08), 0.32, 1.2],
	["hand_l", 14, Vector3(0.05, 0.05, 0.05), 0.30, 1.0],
	["hand_r", 14, Vector3(0.05, 0.05, 0.05), 0.30, 1.0],
]
const STAIN: int = 96

static var _paints: Dictionary[Material, ShaderMaterial] = {}
static var _veil: ShaderMaterial
static var _wisp: ShaderMaterial
static var _stain: ImageTexture

var _holders: Array[Node3D] = []
var _mark: Decal


## The same surface made of shadow. Null for what is not a plain material.
static func paint(source: Material) -> ShaderMaterial:
	var old: BaseMaterial3D = source as BaseMaterial3D
	if old == null:
		return null
	if not _paints.has(source):
		var made: ShaderMaterial = ShaderMaterial.new()
		made.shader = BODY
		made.set_shader_parameter(&"noise", Vfx.NOISE)
		if old.normal_texture != null:
			made.set_shader_parameter(&"normal_map", old.normal_texture)
		if old.emission_enabled and old.emission_texture != null:
			made.set_shader_parameter(&"glow_map", old.emission_texture)
		made.next_pass = _veils()
		_paints[source] = made
	return _paints[source]


static func _veils() -> ShaderMaterial:
	if _veil == null:
		for layer: Vector3 in VEILS:
			var made: ShaderMaterial = ShaderMaterial.new()
			made.shader = VEIL
			made.set_shader_parameter(&"noise", Vfx.NOISE)
			made.set_shader_parameter(&"reach", layer.x)
			made.set_shader_parameter(&"speed", layer.y)
			made.set_shader_parameter(&"strength", layer.z)
			made.next_pass = _veil
			_veil = made
	return _veil


## The smoke of the bones and the stain. The body is painted apart, with paint().
func rise_from(skeleton: Skeleton3D) -> void:
	if _wisp == null:
		_wisp = ShaderMaterial.new()
		_wisp.shader = WISP
		_wisp.set_shader_parameter(&"noise", Vfx.NOISE)
	for source: Array in SOURCES:
		var holder: BoneAttachment3D = BoneAttachment3D.new()
		skeleton.add_child(holder)
		holder.bone_name = source[0]
		holder.add_child(_smoke(source[1], source[2], source[3], source[4]))
		_holders.append(holder)
	_mark = Decal.new()
	_mark.size = Vector3(2.7, 1.2, 2.7)
	_mark.texture_albedo = _stain_picture()
	_mark.cull_mask = 1
	_mark.upper_fade = 0.6
	_mark.lower_fade = 0.6
	add_child(_mark)


func _process(delta: float) -> void:
	if _mark != null:
		_mark.rotate_y(delta * 0.25)


func _exit_tree() -> void:
	for holder: Node3D in _holders:
		if is_instance_valid(holder):
			holder.queue_free()
	_holders.clear()


func _smoke(count: int, room: Vector3, size: float, life: float) -> GPUParticles3D:
	var way: ParticleProcessMaterial = ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = room
	way.direction = Vector3.UP
	way.spread = 25.0
	way.initial_velocity_min = 0.15
	way.initial_velocity_max = 0.5
	way.gravity = Vector3(0.0, 0.55, 0.0)
	way.scale_min = size * 0.7
	way.scale_max = size * 1.3
	var growth: Curve = Curve.new()
	growth.add_point(Vector2(0.0, 0.55))
	growth.add_point(Vector2(1.0, 1.0))
	var grows: CurveTexture = CurveTexture.new()
	grows.curve = growth
	way.scale_curve = grows
	var quad: QuadMesh = QuadMesh.new()
	quad.material = _wisp
	var made: GPUParticles3D = GPUParticles3D.new()
	made.amount = count
	made.lifetime = life
	# It stays where it was born: who runs leaves it behind.
	made.local_coords = false
	made.process_material = way
	made.draw_pass_1 = quad
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visibility_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	return made


## Black with torn edges, made once.
static func _stain_picture() -> ImageTexture:
	if _stain == null:
		var grain: FastNoiseLite = FastNoiseLite.new()
		grain.frequency = 0.045
		var image: Image = Image.create(STAIN, STAIN, true, Image.FORMAT_RGBA8)
		for y: int in STAIN:
			for x: int in STAIN:
				var far: float = Vector2(x - STAIN * 0.5, y - STAIN * 0.5).length() / (STAIN * 0.5)
				var seen: float = (1.0 - smoothstep(0.25, 0.95, far + grain.get_noise_2d(x, y) * 0.45)) * (1.0 - smoothstep(0.85, 1.0, far))
				image.set_pixel(x, y, Color(0.004, 0.004, 0.007, seen * 0.95))
		image.generate_mipmaps()
		_stain = ImageTexture.create_from_image(image)
	return _stain
