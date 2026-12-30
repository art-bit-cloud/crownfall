class_name BossVista
extends Node3D
## A place of a great boss: a round floor to fight on and, around it, a land that seems to go on for ever. Nobody can walk there: what stops
## the hero is the edge of the floor, and nothing tall stands where the camera goes.

## Where the hero stops, in metres.
const RADIUS: float = 14.4
## The camera never goes farther than this. Beyond it things may be tall.
const CLEAR: float = 22.0
const SIDES: int = 24
const CANDLE: PackedScene = preload("res://assets/models/bosses/candle.glb")
const FLAMES: Shader = preload("res://scenes/areas/bosses/far_flames.gdshader")

var dice: RandomNumberGenerator = RandomNumberGenerator.new()


## The air of the place: sky, fog and light.
func air() -> Environment:
	return null


## Colour, strength and turn of the light that casts shadows, and of the one behind.
func lights(_key: DirectionalLight3D, _rim: DirectionalLight3D) -> void:
	pass


func has_mirror() -> bool:
	return false


func _ready() -> void:
	dice.seed = 11
	_close()
	_build()


func _build() -> void:
	pass


## The floor under the feet and a fence that is not seen and does not stop the camera.
func _close() -> void:
	_solid(Vector3(80.0, 1.0, 80.0), Vector3.DOWN * 0.5, 0.0, 65)
	var wide: float = 2.0 * (RADIUS + 0.6) * tan(PI / SIDES) + 0.1
	for i: int in SIDES:
		var turn: float = TAU * i / SIDES
		_solid(Vector3(wide, 12.0, 0.8), ahead(turn) * (RADIUS + 0.4) + Vector3.UP * 6.0, turn, 1)


static func ahead(turn: float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, turn)


func _solid(size: Vector3, where: Vector3, turn: float, layer: int) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = where
	body.rotation.y = turn
	var touch: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	touch.shape = shape
	body.add_child(touch)
	add_child(body)


func show_mesh(mesh: Mesh, paint: Material, where: Vector3 = Vector3.ZERO, casts: bool = false) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = paint
	piece.position = where
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece


static func paint_of(shader: Shader, values: Dictionary[StringName, Variant] = {}) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	for key: StringName in values:
		paint.set_shader_parameter(key, values[key])
	return paint


## Many copies of a model in as many draws as it has parts.
func crowd(model: PackedScene, places: Array[Transform3D], casts: bool = false, paint: Material = null) -> Array[MultiMeshInstance3D]:
	var made: Array[MultiMeshInstance3D] = []
	var sample: Node3D = model.instantiate()
	for node: Node in sample.find_children("*", "MeshInstance3D", true, false):
		var source: MeshInstance3D = node as MeshInstance3D
		var own: Transform3D = Transform3D.IDENTITY
		var above: Node = source
		while above != sample:
			own = (above as Node3D).transform * own
			above = above.get_parent()
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = source.mesh
		many.instance_count = places.size()
		for i: int in places.size():
			many.set_instance_transform(i, places[i] * own)
		var piece: MultiMeshInstance3D = MultiMeshInstance3D.new()
		piece.multimesh = many
		piece.material_override = paint
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		made.append(piece)
	sample.free()
	return made


## Flames that always face the camera, all in one draw: the foot of each one and its height.
func flames(places: Array[Vector4], color: Color, power: float) -> void:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.5, 1.0)
	quad.center_offset = Vector3(0.0, 0.5, 0.0)
	many.mesh = quad
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * places[i].w), Vector3(places[i].x, places[i].y, places[i].z)))
	var piece: MultiMeshInstance3D = MultiMeshInstance3D.new()
	piece.multimesh = many
	piece.material_override = paint_of(FLAMES, {&"color": color, &"power": power})
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.extra_cull_margin = 10.0
	add_child(piece)


func lamp(where: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = where
	add_child(light)
	return light


## What floats in the air around the fight.
func floating(amount: int, seconds: float, size: float, color: Color, drift: Vector3) -> void:
	var way: ParticleProcessMaterial = ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(20.0, 5.0, 20.0)
	way.gravity = Vector3.ZERO
	way.direction = drift.normalized()
	way.spread = 25.0
	way.initial_velocity_min = drift.length() * 0.6
	way.initial_velocity_max = drift.length() * 1.4
	way.turbulence_enabled = true
	way.turbulence_noise_strength = 0.6
	way.turbulence_noise_scale = 3.0
	way.scale_min = 0.5
	way.scale_max = 1.4
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	ramp.colors = PackedColorArray([Color(color, 0.0), color, color, Color(color, 0.0)])
	var fade: GradientTexture1D = GradientTexture1D.new()
	fade.gradient = ramp
	fade.use_hdr = true
	way.color_ramp = fade
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.albedo_texture = _dot()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = paint
	var motes: GPUParticles3D = GPUParticles3D.new()
	motes.amount = amount
	motes.lifetime = seconds
	motes.preprocess = seconds
	motes.process_material = way
	motes.draw_pass_1 = quad
	motes.position = Vector3.UP * 4.0
	motes.visibility_aabb = AABB(Vector3.ONE * -28.0, Vector3.ONE * 56.0)
	add_child(motes)


static func _dot() -> GradientTexture2D:
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color.WHITE)
	ramp.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var dot: GradientTexture2D = GradientTexture2D.new()
	dot.gradient = ramp
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = 32
	dot.height = 32
	return dot
