class_name MantleCut
extends RefCounted
## The part of a body that fits under a mantle: shoulder plates, feathers and capes that would come out through the cloth end below it.

## Metres between what is left and the cloth.
const ROOM: float = 0.025
## The middle of the trunk, below the neck of the mantle: what is seen from here through the cloth is under it.
const MIDDLE: Vector3 = Vector3(0.0, -0.30, 0.0)
## What moves with these bones is never under a mantle.
const FREE: Array[String] = ["head", "hair", "fore", "hand", "grip"]

static var _done: Dictionary[String, Mesh] = {}


## place: where the mantle is, in the space of the body. What fits comes back as it is.
static func under(body: Mesh, ties: Skin, mantle: Mesh, place: Transform3D) -> Mesh:
	var key: String = "%d %d %s" % [body.get_instance_id(), mantle.get_instance_id(), place]
	if _done.has(key):
		return _done[key]
	var into: Transform3D = place.affine_inverse()
	var box: AABB = mantle.get_aabb().grow(0.20)
	box.position.y += 0.20
	box.size.y -= 0.20
	if not (into * body.get_aabb()).intersects(box):
		_done[key] = body
		return body
	var cloth: TriangleMesh = mantle.generate_triangle_mesh()
	var room: float = ROOM / place.basis.get_scale().x
	var free: PackedByteArray = PackedByteArray()
	free.resize(ties.get_bind_count())
	for i: int in free.size():
		var bone: String = ties.get_bind_name(i)
		free[i] = int(FREE.any(func(word: String) -> bool: return bone.begins_with(word)))
	var cut: ArrayMesh = ArrayMesh.new()
	var fits: bool = true
	for surface: int in body.get_surface_count():
		var arrays: Array = body.surface_get_arrays(surface)
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES] if arrays[Mesh.ARRAY_BONES] != null else PackedInt32Array()
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS] if arrays[Mesh.ARRAY_WEIGHTS] != null else PackedFloat32Array()
		var each: int = bones.size() / maxi(corners.size(), 1)
		var is_out: PackedByteArray = PackedByteArray()
		is_out.resize(corners.size())
		for i: int in corners.size():
			var at: Vector3 = into * corners[i]
			if not box.has_point(at):
				continue
			var loose: float = 0.0
			for k: int in range(i * each, (i + 1) * each):
				if free[bones[k]] == 1:
					loose += weights[k]
			if loose > 0.5:
				continue
			var way: Vector3 = at - MIDDLE
			var hit: Dictionary = cloth.intersect_ray(MIDDLE, way.normalized())
			is_out[i] = int(not hit.is_empty() and MIDDLE.distance_to(hit["position"]) - room < way.length())
		var kept: PackedInt32Array = PackedInt32Array()
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i: int in range(0, index.size(), 3):
			if is_out[index[i]] + is_out[index[i + 1]] + is_out[index[i + 2]] == 0:
				kept.append_array([index[i], index[i + 1], index[i + 2]])
		fits = fits and kept.size() == index.size()
		if kept.is_empty():
			# the paint of each surface is found by its number
			kept = PackedInt32Array([0, 0, 0])
		arrays[Mesh.ARRAY_INDEX] = kept
		cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if each == 8 else 0)
		cut.surface_set_material(cut.get_surface_count() - 1, body.surface_get_material(surface))
	_done[key] = body if fits else cut
	return _done[key]
