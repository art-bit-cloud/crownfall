class_name GroundScars
extends Node3D
## The ground that a heavy blow broke. It stays broken for two minutes, or until nobody has seen it for a while.
## It is only seen: who walks there stays at the old height, and the ways of the enemies do not change.

const LASTS: float = 120.0
## Seconds out of the picture before it closes. More than a turn of the camera.
const UNSEEN: float = 10.0
const CLOSES: float = 5.0
## The oldest closes faster when there is no room for one more.
const HURRIES: float = 1.2
const MOST: Array[int] = [2, 4, 6, 8]
const STONES: Array[int] = [26, 40, 60, 80]
const SHADER: Shader = preload("res://scenes/effects/scar_stone.gdshader")
const STONE: String = "res://assets/map/materials/ground.tres"
## The surfaces that know how to break.
const SURFACES: Array[String] = ["res://assets/map/materials/ground.tres", "res://assets/map/lobby/ground.tres", "res://assets/map/materials/grass.tres"]


class Scar:
	var at: Vector3
	var radius: float
	var seed: float
	## Seconds in which the cracks glow.
	var heat: float = 0.0
	var age: float = 0.0
	var unseen: float = 0.0
	## Seconds that it takes to close. Zero: it is open.
	var closing: float = 0.0
	var closed: float = 0.0
	var stones: MultiMeshInstance3D

	func strength() -> float:
		return clampf(age / 0.10, 0.0, 1.0) * (1.0 - smoothstep(0.0, 1.0, closed))


var effects: Effects
var open: Array[Scar] = []
## The measurement of the game turns it off.
var works: bool = true

var _slab: CylinderMesh
var _paint: ShaderMaterial
var _sharp: Dictionary[GeometryInstance3D, float] = {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_slab = CylinderMesh.new()
	_slab.top_radius = 0.5
	_slab.bottom_radius = 0.42
	_slab.height = 1.0
	_slab.radial_segments = 6
	_slab.rings = 0
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	_slab.material = _paint
	set_process(false)


func _exit_tree() -> void:
	clear()


func most() -> int:
	return MOST[Settings.effects_quality]


## heat: seconds in which it helps the allies, and glows.
func break_at(where: Vector3, radius: float, heat: float = 0.0) -> void:
	if not works:
		return
	var at: Vector3 = effects.ground(where)
	for scar: Scar in open:
		# A blow on ground that is already broken throws the same stones up again.
		if scar.closing > 0.0 or scar.at.distance_to(at) >= maxf(radius, scar.radius) * 0.6:
			continue
		# A much bigger blow swallows the small hole.
		if radius > scar.radius * 1.3:
			scar.closing = HURRIES
		else:
			scar.age = 0.0
			scar.heat = maxf(scar.heat, heat)
			scar.unseen = 0.0
			_tell()
			return
	var room: int = most()
	var alive: Array[Scar] = open.filter(func(scar: Scar) -> bool: return scar.closing == 0.0)
	if alive.size() >= room:
		alive.sort_custom(func(a: Scar, b: Scar) -> bool: return a.unseen > b.unseen if a.unseen != b.unseen else a.age > b.age)
		alive[0].closing = HURRIES
	if open.size() >= 8:
		_drop(open[0])
	var fresh: Scar = Scar.new()
	fresh.at = at
	fresh.radius = radius
	fresh.seed = randf()
	fresh.heat = heat
	fresh.stones = _throw(fresh)
	open.append(fresh)
	_sharpen(fresh)
	set_process(true)
	_tell()


func is_broken(where: Vector3) -> bool:
	return open.any(func(scar: Scar) -> bool: return scar.closing == 0.0 and scar.radius > 1.3 and scar.at.distance_to(where) < scar.radius)


func clear() -> void:
	while not open.is_empty():
		_drop(open[0])
	_tell()


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	for scar: Scar in open.duplicate():
		scar.age += delta
		scar.heat = maxf(scar.heat - delta, 0.0)
		scar.unseen = 0.0 if camera == null or _is_seen(scar, camera) else scar.unseen + delta
		if scar.closing == 0.0 and (scar.age >= LASTS or scar.unseen >= UNSEEN):
			scar.closing = CLOSES
		if scar.closing > 0.0:
			scar.closed += delta / scar.closing
			if scar.closed >= 1.0:
				_drop(scar)
	_tell()


func _is_seen(scar: Scar, camera: Camera3D) -> bool:
	if camera.is_position_in_frustum(scar.at):
		return true
	for i: int in 8:
		if camera.is_position_in_frustum(scar.at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * scar.radius):
			return true
	return false


## Tells the ground where it is broken.
func _tell() -> void:
	var places: PackedVector4Array = []
	var floors: PackedVector4Array = []
	for scar: Scar in open:
		places.append(Vector4(scar.at.x, scar.at.z, scar.radius, scar.strength()))
		floors.append(Vector4(scar.at.y, scar.seed, smoothstep(0.0, 1.5, scar.heat) * scar.strength(), 0.0))
		scar.stones.set_instance_shader_parameter(&"age", scar.age)
		scar.stones.set_instance_shader_parameter(&"gone", scar.closed)
	places.resize(8)
	floors.resize(8)
	for path: String in SURFACES:
		if ResourceLoader.has_cached(path):
			var material: ShaderMaterial = load(path) as ShaderMaterial
			# In the pack of the server the materials are left out.
			if material == null:
				continue
			material.set_shader_parameter(&"scars", places)
			material.set_shader_parameter(&"scar_floors", floors)
			material.set_shader_parameter(&"scar_count", open.size())
	if open.is_empty():
		set_process(false)


func _drop(scar: Scar) -> void:
	open.erase(scar)
	scar.stones.queue_free()
	if open.is_empty():
		for piece: GeometryInstance3D in _sharp:
			if is_instance_valid(piece):
				piece.lod_bias = _sharp[piece]
		_sharp.clear()


## The slabs of the rim lean out as petals, and the small pieces fall around.
func _throw(scar: Scar) -> MultiMeshInstance3D:
	dress(_paint, scar.at)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _slab
	var poses: Array[Transform3D] = []
	var big: int = roundi(STONES[Settings.effects_quality] * 0.4)
	for i: int in STONES[Settings.effects_quality]:
		var is_slab: bool = i < big
		var angle: float = TAU * (i + randf_range(-0.35, 0.35)) / big if is_slab else randf() * TAU
		var far: float = scar.radius * (randf_range(0.70, 0.98) if is_slab else randf_range(0.25, 1.35))
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, angle)
		var at: Vector3 = effects.ground(scar.at + out * far)
		if absf(at.y - scar.at.y) > 0.6:
			continue
		var turned: Basis = Basis(Vector3.UP, randf() * TAU)
		var size: Vector3
		if is_slab:
			var wide: float = randf_range(0.55, 1.05)
			size = Vector3(wide, randf_range(0.16, 0.26), wide * randf_range(0.7, 1.0))
			turned = Basis(out.cross(Vector3.UP).normalized(), deg_to_rad(randf_range(22.0, 58.0))) * turned
			at.y += wide * 0.16
		else:
			size = Vector3.ONE * randf_range(0.08, 0.24) * Vector3(1.0, randf_range(0.6, 1.0), 1.0)
			turned = Basis(Vector3(randf() - 0.5, 0.0, randf() - 0.5).normalized(), randf_range(0.0, 1.2)) * turned
			at.y += size.y * 0.25 - (0.14 if far < scar.radius * 0.6 else 0.0)
		poses.append(Transform3D(turned * Basis.from_scale(size), at))
	many.instance_count = poses.size()
	for i: int in poses.size():
		many.set_instance_transform(i, poses[i])
		many.set_instance_custom_data(i, Color(randf(), randf(), poses[i].origin.distance_to(scar.at) / scar.radius, 0.0))
	var stones: MultiMeshInstance3D = MultiMeshInstance3D.new()
	stones.multimesh = many
	stones.custom_aabb = AABB(scar.at - Vector3(1.0, 0.5, 1.0) * scar.radius * 1.6, Vector3(3.2, 1.2, 3.2) * scar.radius)
	add_child(stones)
	return stones


## Flat ground loses its points with the distance, and then it could not sink.
func _sharpen(scar: Scar) -> void:
	var zone: AABB = AABB(scar.at - Vector3.ONE * scar.radius * 1.2, Vector3.ONE * scar.radius * 2.4)
	for folder: Node in get_tree().root.find_children("Ground", "Node3D", true, false):
		for piece: Node in folder.get_children() + [folder]:
			var ground: MeshInstance3D = piece as MeshInstance3D
			if ground != null and not _sharp.has(ground) and (ground.global_transform * ground.get_aabb()).intersects(zone):
				_sharp[ground] = ground.lod_bias
				ground.lod_bias = 60.0


## The same stone as the floor of that place.
func dress(paint: ShaderMaterial, where: Vector3) -> void:
	if ResourceLoader.has_cached(STONE):
		var name_of: StringName = &"slab_a" if effects.surface_at.call(where) == &"footstep_stone" or effects.surface_at.call(where) == &"stone" else &"dirt_a"
		paint.set_shader_parameter(&"stone_a", (load(STONE) as ShaderMaterial).get_shader_parameter(name_of))
