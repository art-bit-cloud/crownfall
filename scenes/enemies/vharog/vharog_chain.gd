class_name VharogChain
extends Node
## The three loose ends of the chain of the mace: small pendulums that follow the wood some frames late (art/vharog/chain.py).

const PIVOTS: Array[Vector3] = [Vector3(-0.03, -0.10, -0.77), Vector3(-0.15, 0.02, -0.82), Vector3(0.21, 0.03, -1.09)]
const LENGTHS: Array[float] = [0.33, 0.22, 0.27]
const DAMPING: float = 2.6
const WIDEST: float = 1.25
const SHADER: Shader = preload("res://scenes/enemies/vharog/vharog_mace.gdshader")
const INK: Shader = preload("res://scenes/components/ink.gdshader")

var _paints: Array[ShaderMaterial] = []
var _wood: Node3D
var _way: Array[Vector3] = []
var _speed: Array[Vector3] = []
var _held: Array[Vector3] = []
var _held_speed: Array[Vector3] = []


func dress(weapon: Node3D) -> void:
	for mesh: MeshInstance3D in weapon.find_children("*", "MeshInstance3D", true, false):
		_wood = mesh
		var paint: BaseMaterial3D = mesh.mesh.surface_get_material(0) as BaseMaterial3D
		var skin: ShaderMaterial = ShaderMaterial.new()
		skin.shader = SHADER
		skin.set_shader_parameter(&"albedo_map", paint.albedo_texture)
		skin.set_shader_parameter(&"rough_map", paint.roughness_texture)
		skin.set_shader_parameter(&"normal_map", paint.normal_texture)
		# The same line of ink of everybody, on the same loose ends.
		var line: ShaderMaterial = Ink.LINE.duplicate() as ShaderMaterial
		var shader: Shader = Shader.new()
		shader.code = INK.code.replace("void vertex() {", "#include \"res://scenes/enemies/vharog/vharog_chain.gdshaderinc\"\n\nvoid vertex() {\n\tVERTEX = chain_turned(VERTEX, UV2);")
		line.shader = shader
		skin.next_pass = line
		mesh.set_surface_override_material(0, skin)
		mesh.extra_cull_margin = 0.4
		_paints = [skin, line]
	for i: int in PIVOTS.size():
		_way.append(Vector3.ZERO)
		_speed.append(Vector3.ZERO)
		_held.append(Vector3.INF)
		_held_speed.append(Vector3.ZERO)


func _process(delta: float) -> void:
	if _wood == null or not _wood.is_visible_in_tree() or HitStop.is_active() or delta <= 0.0:
		return
	delta = minf(delta, 0.05)
	var space: Transform3D = _wood.global_transform
	var turns: Array[Vector3] = []
	for i: int in PIVOTS.size():
		var rest: Vector3 = (space.basis * Vector3.BACK).normalized()
		var pivot: Vector3 = space * PIVOTS[i]
		if not _held[i].is_finite() or _held[i].distance_to(pivot) > 1.5:
			_held[i] = pivot
			_way[i] = rest
			_speed[i] = Vector3.ZERO
			_held_speed[i] = Vector3.ZERO
		var speed: Vector3 = (pivot - _held[i]) / delta
		var pull: Vector3 = Vector3.DOWN * 9.8 - ((speed - _held_speed[i]) / delta).limit_length(60.0)
		_held[i] = pivot
		_held_speed[i] = speed
		var steps: int = maxi(ceili(delta * 120.0), 1)
		for step: int in steps:
			var share: float = delta / steps
			_speed[i] += (pull - _way[i] * pull.dot(_way[i])) / LENGTHS[i] * share
			_speed[i] *= exp(-DAMPING * share)
			_way[i] = (_way[i] + _speed[i] * share).normalized()
			_speed[i] -= _way[i] * _speed[i].dot(_way[i])
		# It never goes into the wood.
		var out: Vector3 = (space.basis * Vector3(PIVOTS[i].x, PIVOTS[i].y, 0.0)).normalized()
		var inward: float = _way[i].dot(out)
		if inward < 0.0:
			_way[i] = (_way[i] - out * inward).normalized()
			_speed[i] -= out * minf(_speed[i].dot(out), 0.0)
		var angle: float = rest.angle_to(_way[i])
		if angle > WIDEST:
			var axis: Vector3 = rest.cross(_way[i]).normalized()
			if axis.is_normalized():
				_way[i] = rest.rotated(axis, WIDEST)
				_speed[i] *= 0.6
				angle = WIDEST
		var around: Vector3 = rest.cross(_way[i])
		turns.append(space.basis.inverse() * around.normalized() * angle if around.length() > 0.001 else Vector3.ZERO)
	for paint: ShaderMaterial in _paints:
		paint.set_shader_parameter(&"chain_pivot", PIVOTS)
		paint.set_shader_parameter(&"chain_turn", turns)
