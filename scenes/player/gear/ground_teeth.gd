class_name GroundTeeth
extends MultiMeshInstance3D
## Things that break out of the ground one after the other, stay a moment and sink again: slabs of stone, or thorns.

const STONE: String = "res://assets/map/materials/ground.tres"

static var _thorn: CylinderMesh
static var _slab: PrismMesh

var _places: Array[Transform3D] = []
var _tall: Array[float] = []
var _late: Array[float] = []
var _age: float = 0.0
var _stay: float


static func thorn_mesh() -> CylinderMesh:
	if _thorn == null:
		_thorn = CylinderMesh.new()
		_thorn.top_radius = 0.0
		_thorn.bottom_radius = 0.085
		_thorn.height = 1.0
		_thorn.radial_segments = 6
		_thorn.rings = 1
		var steel: StandardMaterial3D = StandardMaterial3D.new()
		steel.albedo_color = Color(0.10, 0.012, 0.022)
		steel.metallic = 0.55
		steel.roughness = 0.28
		steel.rim_enabled = true
		steel.rim = 0.8
		steel.emission_enabled = true
		steel.emission = Color(0.55, 0.01, 0.04)
		steel.emission_energy_multiplier = 0.22
		_thorn.material = steel
	return _thorn


static func slab_mesh() -> PrismMesh:
	if _slab == null:
		_slab = PrismMesh.new()
		_slab.left_to_right = 0.3
		_slab.size = Vector3(0.62, 1.0, 0.24)
		_slab.material = load(STONE) as Material
	return _slab


func _init(shape: Mesh, stay: float) -> void:
	_stay = stay
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = shape
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## up: where its point looks. late: seconds until it comes out.
func add(where: Vector3, up: Vector3, turn: float, tall: float, late: float) -> void:
	var stand: Basis = Basis(Quaternion(Vector3.UP, up.normalized())) * Basis(Vector3.UP, turn)
	_places.append(Transform3D(stand, where))
	_tall.append(tall)
	_late.append(late)


func _ready() -> void:
	multimesh.instance_count = _places.size()
	_write()


func _process(delta: float) -> void:
	_age += delta
	_write()
	if _age > _late.max() + _stay + 0.6:
		queue_free()


func _write() -> void:
	for i: int in _places.size():
		var own: float = _age - _late[i]
		var out: float = clampf(own / 0.09, 0.0, 1.0)
		# It goes a little too far and comes back.
		out = out * (1.0 + 0.22 * exp(-maxf(own - 0.09, 0.0) * 14.0)) * (1.0 - smoothstep(_stay, _stay + 0.55, own))
		var place: Transform3D = _places[i]
		var tall: float = _tall[i]
		place.origin += place.basis.y * tall * (out - 0.55)
		place.basis = place.basis.scaled_local(Vector3(lerpf(0.5, 1.0, minf(out, 1.0)) * minf(tall * 1.2, 1.2), tall, minf(tall * 1.2, 1.2)))
		multimesh.set_instance_transform(i, place if own > 0.0 else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), place.origin + Vector3.DOWN * 3.0))
