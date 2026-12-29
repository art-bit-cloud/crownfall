class_name BoneBits
extends Node3D
## The bones of the field that come up around the necromancer when he wakes. Everything comes from the clock of the opening, so a jump
## to any moment shows what belongs there.

const COUNT: int = 34
const MODELS: PackedScene = preload("res://assets/models/map/bone_bits.glb")
const SHADER: Shader = preload("res://scenes/opening/bone_bits.gdshader")
const GRAIN: Texture2D = preload("res://assets/textures/field/rock_08_a.webp")
## Clock of the opening: the first one moves, the last one has left the ground, they are let go.
const FIRST: float = 28.4
const LAST: float = 31.6
const DROP: float = 47.95
const GLOW: Color = Color(0.20, 1.0, 0.45)

var _bits: Array[MeshInstance3D] = []
## For each: when it goes up, its place around him (angle, reach, height), its turn in a second, its size.
var _plans: Array[Dictionary] = []
var _light: OmniLight3D = OmniLight3D.new()


func _init() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 12
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"grain", GRAIN)
	var all: Node = MODELS.instantiate()
	var meshes: Array[Mesh] = []
	for one: Node in all.find_children("*", "MeshInstance3D", true, false):
		meshes.append((one as MeshInstance3D).mesh)
	all.free()
	for i: int in COUNT:
		var bit: MeshInstance3D = MeshInstance3D.new()
		bit.mesh = meshes[i % meshes.size()]
		bit.material_override = material
		bit.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(bit)
		_bits.append(bit)
		var share: float = float(i) / COUNT
		_plans.append({
			"since": lerpf(FIRST, LAST, share) + dice.randf_range(-0.15, 0.15),
			"angle": dice.randf() * TAU, "reach": dice.randf_range(0.62, 1.15), "height": dice.randf_range(0.35, 1.85),
			"far": dice.randf_range(0.1, 0.55), "spin": Vector3(dice.randf_range(-1.0, 1.0), dice.randf_range(-1.0, 1.0), dice.randf_range(-1.0, 1.0)).normalized(),
			"speed": dice.randf_range(0.5, 1.7), "size": dice.randf_range(0.65, 1.15), "drop": dice.randf_range(0.0, 0.35), "beat": dice.randf_range(0.7, 1.3),
		})
	_light.light_color = GLOW
	_light.omni_range = 2.6
	_light.light_energy = 0.0
	_light.position = Vector3(-0.1, 0.55, -0.55)
	_light.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_light)


func show_at(clock: float, eye: Vector3) -> void:
	visible = clock > FIRST - 6.0
	if not visible:
		return
	for i: int in COUNT:
		var plan: Dictionary = _plans[i]
		var up: float = maxf(clock - plan["since"], 0.0)
		var rise: float = 1.0 - exp(-up * 0.85) * (1.0 + up * 0.85)
		var turned: float = plan["angle"] + 0.42 * maxf(up - 0.6, 0.0) * smoothstep(0.0, 2.5, up)
		var reach: float = lerpf(plan["reach"] + plan["far"], plan["reach"], rise)
		var at: Vector3 = Vector3(sin(turned) * reach, 0.0, cos(turned) * reach)
		var floor_here: float = 0.012
		var high: float = plan["height"] + 0.045 * sin(clock * plan["beat"] * 1.7 + plan["angle"] * 3.0)
		var fallen: float = maxf(clock - DROP - plan["drop"], 0.0)
		at.y = maxf(lerpf(floor_here, high, rise) - 4.9 * fallen * fallen, floor_here)
		# it trembles before it leaves the earth
		var tremble: float = smoothstep(plan["since"] - 0.7, plan["since"], clock) * (1.0 - smoothstep(0.0, 0.3, up))
		at += Vector3(sin(clock * 71.0 + i), 0.0, cos(clock * 83.0 + i)) * 0.004 * tremble
		var landed: float = sqrt(maxf(high - floor_here, 0.0) / 4.9)
		var turning: float = plan["speed"] * (up * rise if fallen <= 0.0 else (DROP + plan["drop"] - plan["since"]) + minf(fallen, landed) * 3.0)
		var bit: MeshInstance3D = _bits[i]
		# none of them passes in front of the lens
		var near: float = smoothstep(0.42, 0.80, (global_transform * at).distance_to(eye))
		bit.visible = near > 0.02
		bit.transform = Transform3D(Basis(plan["spin"], turning) * Basis(Vector3.UP, plan["angle"] * 5.0), at).scaled_local(Vector3.ONE * maxf(plan["size"] * near, 0.01))
		bit.set_instance_shader_parameter(&"held", smoothstep(0.0, 1.2, up) * (1.0 - smoothstep(0.0, 0.25, fallen)) * (0.75 + 0.25 * sin(clock * 3.0 + i)))
	_light.light_energy = 0.42 * smoothstep(FIRST, LAST, clock) * (1.0 - smoothstep(DROP, DROP + 0.4, clock)) * (0.9 + 0.1 * sin(clock * 5.0))
