class_name MantleCut
extends RefCounted
## The part of a body that fits under a mantle: shoulder plates, feathers and capes that would come out through the cloth end below it,
## and long hair goes into the collar. What each clip moves was measured before (MantleCuts). A pair that was not uses the pose at rest.

const MEASURED: String = "res://data/gear/mantle_cuts.res"
## Metres between what is left and the cloth, at rest and in a clip.
const ROOM: float = 0.025
const ROOM_MOVING: float = 0.008
## Metres that a corner may slide away from its part of the cloth. Farther than that it is under another part, or out of it.
const SLIDE: float = 0.14
## The middle of the trunk, below the neck of the mantle: what is seen from here through the cloth is under it.
const MIDDLE: Vector3 = Vector3(0.0, -0.30, 0.0)
## What moves with these bones is never under a mantle.
const FREE: Array[String] = ["head", "fore", "hand", "grip"]
## Above the origin of the mantle, the base of the neck: lower than this the hair is inside.
const COLLAR: float = 0.02

static var _done: Dictionary[String, Mesh] = {}
static var _measured: MantleCuts


## place: where the mantle is, in the space of the body. What fits comes back as it is.
static func under(body: Mesh, ties: Skin, mantle: Mesh, place: Transform3D) -> Mesh:
	var key: String = "%d %d %s" % [body.get_instance_id(), mantle.get_instance_id(), place]
	if _done.has(key):
		return _done[key]
	if _measured == null:
		_measured = load(MEASURED) as MantleCuts if ResourceLoader.exists(MEASURED) else MantleCuts.new()
	var surfaces: Array[Array] = []
	for surface: int in body.get_surface_count():
		surfaces.append(body.surface_get_arrays(surface))
	var runs: Array = _measured.runs.get(key_of(surfaces, mantle, place), [])
	if runs.is_empty():
		runs = runs_of(surfaces, outs_at_rest(surfaces, ties, mantle, place)[0])
	_done[key] = _cut(body, surfaces, runs)
	return _done[key]


static func is_measured(body: Mesh, mantle: Mesh, place: Transform3D) -> bool:
	var surfaces: Array[Array] = []
	for surface: int in body.get_surface_count():
		surfaces.append(body.surface_get_arrays(surface))
	return ResourceLoader.exists(MEASURED) and (load(MEASURED) as MantleCuts).runs.has(key_of(surfaces, mantle, place))


## The same for the same shapes at the same place, in any run of the game. A model that changed has another one.
static func key_of(surfaces: Array[Array], mantle: Mesh, place: Transform3D) -> int:
	var parts: Array = [mantle.surface_get_array_len(0), mantle.surface_get_array_index_len(0), "%.3f %.3f" % [place.origin.y, place.basis.get_scale().x]]
	for arrays: Array in surfaces:
		parts.append(hash(arrays[Mesh.ARRAY_INDEX]))
		parts.append((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	parts.append("%.3f" % mantle.get_aabb().size.x)
	return hash(parts)


## Two lists with one entry for each surface. The corners that are out with the body at rest, and the ones with cloth over them:
## the number of each one and the triangle of the cloth.
static func outs_at_rest(surfaces: Array[Array], ties: Skin, mantle: Mesh, place: Transform3D) -> Array[Array]:
	var into: Transform3D = place.affine_inverse()
	var box: AABB = mantle.get_aabb().grow(0.20)
	box.position.y += 0.20
	box.size.y -= 0.20
	var cloth: TriangleMesh = mantle.generate_triangle_mesh()
	var room: float = ROOM / place.basis.get_scale().x
	var free: PackedByteArray = PackedByteArray()
	var hair: PackedByteArray = PackedByteArray()
	for i: int in ties.get_bind_count():
		var bone: String = ties.get_bind_name(i)
		free.append(int(FREE.any(func(word: String) -> bool: return bone.begins_with(word))))
		hair.append(int(bone.begins_with("hair")))
	var outs: Array = []
	var covers: Array = []
	for arrays: Array in surfaces:
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		var each: int = bones.size() / maxi(corners.size(), 1)
		var is_out: PackedByteArray = PackedByteArray()
		is_out.resize(corners.size())
		var covered: PackedInt32Array = PackedInt32Array()
		for i: int in corners.size():
			var at: Vector3 = into * corners[i]
			var loose: float = 0.0
			var hanging: float = 0.0
			for k: int in range(i * each, (i + 1) * each):
				loose += weights[k] * free[bones[k]]
				hanging += weights[k] * hair[bones[k]]
			if hanging > 0.3 and at.y < COLLAR:
				is_out[i] = 1
				continue
			if loose > 0.5 or not box.has_point(at):
				continue
			var way: Vector3 = at - MIDDLE
			var hit: Dictionary = cloth.intersect_ray(MIDDLE, way.normalized())
			if hit.is_empty():
				continue
			if MIDDLE.distance_to(hit["position"]) - room < way.length():
				is_out[i] = 1
			else:
				covered.append_array([i, hit["face_index"]])
		outs.append(is_out)
		covers.append(covered)
	return [outs, covers]


static func runs_of(surfaces: Array[Array], outs: Array) -> Array:
	var all: Array = []
	for surface: int in surfaces.size():
		var is_out: PackedByteArray = outs[surface]
		var index: PackedInt32Array = surfaces[surface][Mesh.ARRAY_INDEX]
		var runs: PackedInt32Array = PackedInt32Array()
		var start: int = -1
		for i: int in range(0, index.size(), 3):
			if is_out[index[i]] + is_out[index[i + 1]] + is_out[index[i + 2]] == 0:
				if start < 0:
					start = i
			elif start >= 0:
				runs.append_array([start, i])
				start = -1
		if start >= 0:
			runs.append_array([start, index.size()])
		all.append(runs)
	return all


static func _cut(body: Mesh, surfaces: Array[Array], all: Array) -> Mesh:
	var cut: ArrayMesh = ArrayMesh.new()
	var fits: bool = true
	for surface: int in surfaces.size():
		var arrays: Array = surfaces[surface]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var runs: PackedInt32Array = all[surface]
		var kept: PackedInt32Array = PackedInt32Array()
		for i: int in range(0, runs.size(), 2):
			kept.append_array(index.slice(runs[i], runs[i + 1]))
		fits = fits and kept.size() == index.size()
		if kept.is_empty():
			# the paint of each surface is found by its number
			kept = PackedInt32Array([0, 0, 0])
		arrays[Mesh.ARRAY_INDEX] = kept
		var bones: int = (arrays[Mesh.ARRAY_BONES] as PackedInt32Array).size() if arrays[Mesh.ARRAY_BONES] != null else 0
		cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if bones == (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() * 8 else 0)
		cut.surface_set_material(surface, body.surface_get_material(surface))
	return body if fits else cut
