class_name HatCut
extends RefCounted
## The part of a helm, a hair or a whole body that fits under a hat: horns, crests and locks end where the cloth begins.

## Metres between what is left and the cloth.
const ROOM: float = 0.01

static var _done: Dictionary[String, Mesh] = {}


## place: where the hat is, in the space of the body. A corner with cloth below it is outside of the hat. What fits comes back as it is.
static func under(body: Mesh, hat: Mesh, place: Transform3D) -> Mesh:
	var key: String = "%d %d %s" % [body.get_instance_id(), hat.get_instance_id(), place]
	if _done.has(key):
		return _done[key]
	var lowest: float = (place * hat.get_aabb()).position.y
	if body.get_aabb().end.y < lowest:
		_done[key] = body
		return body
	var cloth: TriangleMesh = hat.generate_triangle_mesh()
	var into_hat: Transform3D = place.affine_inverse()
	var down: Vector3 = (into_hat.basis * Vector3.DOWN).normalized()
	var cut: ArrayMesh = ArrayMesh.new()
	var fits: bool = true
	for surface: int in body.get_surface_count():
		var arrays: Array = body.surface_get_arrays(surface)
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var is_out: PackedByteArray = PackedByteArray()
		is_out.resize(corners.size())
		for i: int in corners.size():
			is_out[i] = int(corners[i].y > lowest and not cloth.intersect_ray(into_hat * (corners[i] + Vector3.UP * ROOM), down).is_empty())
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
		var bones: int = (arrays[Mesh.ARRAY_BONES] as PackedInt32Array).size() if arrays[Mesh.ARRAY_BONES] != null else 0
		cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if bones == corners.size() * 8 else 0)
		cut.surface_set_material(cut.get_surface_count() - 1, body.surface_get_material(surface))
	_done[key] = body if fits else cut
	return _done[key]
