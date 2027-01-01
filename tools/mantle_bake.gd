extends Node
## Measures what of each body comes out through each mantle, over all the clips, with the hair and the capes moving.
## Run it again after a change in one of these bodies, its clips or a mantle. tests/test_mantles.gd tells when it is old.
## Usage: godot --headless --fixed-fps 60 --path . -s res://tools/play.gd -- mantle_bake     Writes data/gear/mantle_cuts.res

const SHOTS: int = 5

var _cuts: MantleCuts = MantleCuts.new()
var _poses: Array[Array] = []


class Recorder extends SkeletonModifier3D:
	var pose: Array[Transform3D] = []
	func _process_modification_with_delta(_delta: float) -> void:
		var skeleton: Skeleton3D = get_skeleton()
		pose.clear()
		for i: int in skeleton.get_bone_count():
			pose.append(skeleton.get_bone_global_pose(i))


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for id: StringName in BodyKits.MANTLE_HEROES:
		var bodies: Array[String] = []
		for chest: int in 3:
			var path: String = BodyKits.body_of(id, ItemData.SET_LOOKS[chest])
			if BodyKits.has_mantle(path) and not bodies.has(path):
				bodies.append(path)
				await _body(Session.find_class(id), chest)
	var error: int = ResourceSaver.save(_cuts, MantleCut.MEASURED, ResourceSaver.FLAG_COMPRESS)
	print("BAKE %d pairs, error %d" % [_cuts.runs.size(), error])
	get_tree().quit()


func _body(hero: HeroClass, chest: int) -> void:
	var began: int = Time.get_ticks_msec()
	var visual: CharacterVisual = CharacterVisual.new()
	var model: Node = hero.model.instantiate()
	model.name = "Model"
	visual.add_child(model)
	add_child(visual)
	_dress(visual, hero, chest, chest, null)
	await _record(visual)
	print("BAKE %s %d: %d poses, %d ms" % [hero.id, chest, _poses.size(), Time.get_ticks_msec() - began])
	for mantle: GearData in Session.GEAR.of_kind(GearData.Kind.MANTLE):
		for other: int in 3:
			_dress(visual, hero, chest, other, mantle)
			for part: MeshInstance3D in visual.meshes():
				if part.visible and part.skin != null:
					_measure(visual, part, mantle)
	visual.queue_free()
	print("BAKE %s %d: %d ms" % [hero.id, chest, Time.get_ticks_msec() - began])


func _dress(visual: CharacterVisual, hero: HeroClass, chest: int, other: int, mantle: GearData) -> void:
	for slot: ItemData.Slot in ItemData.PIECES:
		Session.inventory.equipped[slot] = ItemInstance.make(Session.CATALOG.piece(chest if slot == ItemData.Slot.ARMOR else other, slot), Rarity.RARE, 1)
	var sheet: HeroSheet = Session.sheet(hero)
	sheet.hat = null
	sheet.mantle = mantle
	visual.show_sheet(sheet, hero)


func _record(visual: CharacterVisual) -> void:
	_poses.clear()
	var player: AnimationPlayer = visual.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var skeleton: Skeleton3D = visual.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var recorder: Recorder = Recorder.new()
	skeleton.add_child(recorder)
	for clip: StringName in player.get_animation_list():
		if clip == &"RESET":
			continue
		visual.play(clip, 0, 0.0)
		var frames: int = maxi(ceili(player.get_animation(clip).length * 60.0), SHOTS)
		for i: int in frames:
			await get_tree().process_frame
			if (i + 1) % (frames / SHOTS) == 0 and not recorder.pose.is_empty():
				_poses.append(recorder.pose.duplicate())
	recorder.queue_free()


func _measure(visual: CharacterVisual, part: MeshInstance3D, mantle: GearData) -> void:
	var skeleton: Skeleton3D = visual.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var cloth: MeshInstance3D = visual.find_children("Mantle", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())[0]
	var body: Mesh = part.get_meta(&"whole", part.mesh)
	var place: Transform3D = visual.mantle_place()
	var surfaces: Array[Array] = []
	for surface: int in body.get_surface_count():
		surfaces.append(body.surface_get_arrays(surface))
	var key: int = MantleCut.key_of(surfaces, cloth.mesh, place)
	if _cuts.runs.has(key):
		return
	var rest: Array[Array] = MantleCut.outs_at_rest(surfaces, part.skin, cloth.mesh, place)
	var before: int = 0
	var after: int = 0
	var sheet: Array = cloth.mesh.surface_get_arrays(0)
	for surface: int in surfaces.size():
		var is_out: PackedByteArray = rest[0][surface]
		before += is_out.count(1)
		_move(skeleton, surfaces[surface], part.skin, sheet, cloth.skin, place, rest[1][surface], is_out)
		after += is_out.count(1)
		rest[0][surface] = is_out
	_cuts.runs[key] = MantleCut.runs_of(surfaces, rest[0])
	print("BAKE   %s %s: %d corners out at rest, %d over the clips" % [mantle.id, part.name, before, after])


## The corners that in some pose come through the part of the cloth that is over them at rest.
func _move(skeleton: Skeleton3D, arrays: Array, ties: Skin, sheet: Array, cloth_ties: Skin, place: Transform3D, covered: PackedInt32Array, is_out: PackedByteArray) -> void:
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each: int = bones.size() / corners.size()
	var threads: PackedVector3Array = sheet[Mesh.ARRAY_VERTEX]
	var knots: PackedInt32Array = sheet[Mesh.ARRAY_INDEX]
	var cloth_bones: PackedInt32Array = sheet[Mesh.ARRAY_BONES]
	var cloth_weights: PackedFloat32Array = sheet[Mesh.ARRAY_WEIGHTS]
	var cloth_each: int = cloth_bones.size() / threads.size()
	# which side of each triangle is out, seen from the middle of the trunk
	var sides: PackedFloat32Array = PackedFloat32Array()
	for k: int in range(0, covered.size(), 2):
		var t: int = covered[k + 1] * 3
		var a: Vector3 = threads[knots[t]]
		var way: Vector3 = place.affine_inverse() * corners[covered[k]] - MantleCut.MIDDLE
		sides.append(1.0 if (threads[knots[t + 1]] - a).cross(threads[knots[t + 2]] - a).dot(way) > 0.0 else -1.0)
	for pose: Array in _poses:
		var turns: Array[Transform3D] = _turns(skeleton, pose, ties)
		var cloth_turns: Array[Transform3D] = _turns(skeleton, pose, cloth_ties)
		var moved: Dictionary[int, Vector3] = {}
		for k: int in range(0, covered.size(), 2):
			var i: int = covered[k]
			if is_out[i] == 1:
				continue
			var t: int = covered[k + 1] * 3
			for n: int in 3:
				var knot: int = knots[t + n]
				if not moved.has(knot):
					moved[knot] = _at(threads[knot], knot, cloth_each, cloth_bones, cloth_weights, cloth_turns)
			var a: Vector3 = moved[knots[t]]
			var out: Vector3 = (moved[knots[t + 1]] - a).cross(moved[knots[t + 2]] - a).normalized() * sides[k / 2]
			var from: Vector3 = _at(corners[i], i, each, bones, weights, turns) - a
			var height: float = from.dot(out)
			if height > -MantleCut.ROOM_MOVING and (from - out * height).length() < MantleCut.SLIDE:
				is_out[i] = 1


func _turns(skeleton: Skeleton3D, pose: Array, ties: Skin) -> Array[Transform3D]:
	var turns: Array[Transform3D] = []
	for i: int in ties.get_bind_count():
		var bone: int = skeleton.find_bone(ties.get_bind_name(i)) if ties.get_bind_name(i) != &"" else ties.get_bind_bone(i)
		turns.append((pose[bone] as Transform3D) * ties.get_bind_pose(i))
	return turns


func _at(point: Vector3, i: int, each: int, bones: PackedInt32Array, weights: PackedFloat32Array, turns: Array[Transform3D]) -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for k: int in range(i * each, (i + 1) * each):
		if weights[k] > 0.0:
			sum += (turns[bones[k]] * point) * weights[k]
	return sum
