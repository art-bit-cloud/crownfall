extends TestCase
## The feet of the Guerreiro on a floor that is not flat.

const SIDES: Array[String] = ["l", "r"]

var _arena: Arena
## Height of each sole over the ground under it, in the pose that is drawn.
var _over: Array[float] = [0.0, 0.0]


func _open(turn: Basis = Basis.IDENTITY) -> void:
	Session.reset()
	HitStop.clear()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	if turn != Basis.IDENTITY:
		var floor_body: StaticBody3D = StaticBody3D.new()
		var shape: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(30.0, 1.0, 30.0)
		shape.shape = box
		floor_body.add_child(shape)
		_arena.add_child(floor_body)
		floor_body.global_transform = Transform3D(turn, Vector3(0.0, 40.0, 0.0))
		_arena.player.global_position = Vector3(0.0, 41.2, 0.0)
		_arena.player.reset_physics_interpolation()
	var bones: Skeleton3D = _arena.player.visual.skeleton()
	bones.skeleton_updated.connect(_measure.bind(bones))
	await wait_ticks(90)


func _measure(bones: Skeleton3D) -> void:
	for i: int in 2:
		var bone: int = bones.find_bone("foot_" + SIDES[i])
		var at: Vector3 = bones.global_transform * bones.get_bone_global_pose(bone).origin
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.6, at - Vector3.UP * 1.2, 1)
		var found: Dictionary = bones.get_world_3d().direct_space_state.intersect_ray(ray)
		_over[i] = at.y - (found.position as Vector3).y - bones.get_bone_global_rest(bone).origin.y if not found.is_empty() else INF


func _close() -> void:
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame
	Session.reset()


func test_both_feet_touch_a_slope() -> void:
	await _open(Basis(Vector3.BACK, deg_to_rad(20.0)))
	check(_arena.player.is_on_floor(), "he stands on the slope")
	check(absf(_over[0]) < 0.05 and absf(_over[1]) < 0.05, "both soles on it (%.3f and %.3f)" % [_over[0], _over[1]])
	_arena.player.visual.plant_feet(false)
	await wait_ticks(30)
	check(absf(_over[0] - _over[1]) > 0.06, "without it, one foot is in the air or in the ground (%.3f and %.3f)" % [_over[0], _over[1]])
	await _close()


func test_the_flat_floor_changes_nothing() -> void:
	await _open()
	var bones: Skeleton3D = _arena.player.visual.skeleton()
	var gaps: PackedFloat32Array = (bones.find_children("*", "FootPlant", false, false)[0] as FootPlant).gaps()
	check(absf(gaps[0]) < 0.02 and absf(gaps[1]) < 0.02, "nothing to look for (%.3f and %.3f)" % [gaps[0], gaps[1]])
	await _close()


func test_only_who_was_approved_has_it() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(hero.plants_feet == (hero.id == &"warrior"), "%s" % hero.id)
