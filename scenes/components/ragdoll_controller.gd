class_name RagdollController
extends PhysicalBoneSimulator3D
## A limp body. Its parts are made from the joints of the skeleton, so every model with our names works.
## It starts from the pose and the speed of the moment and, once still, leaves the pose in the skeleton and the physics goes away.

## speed: how much was lost against the floor or a wall.
signal landed(where: Vector3, speed: float)
## Only for a wall, once for each fall. out: away from it.
signal hit_wall(where: Vector3, out: Vector3, speed: float)

enum Kind { ROOT, CONE, HINGE }

## bone: [where it ends, thickness, share of the mass, joint, widest turn, widest twist, middle of the joint].
## Hinges keep a margin: a hard landing takes them some degrees beyond the limit.
## The middle is a turn in degrees from the hanging limb: a knee only bends back because its middle is already bent.
const PARTS: Dictionary[StringName, Array] = {
	&"hips": [&"spine", 0.13, 0.20, Kind.ROOT, 0.0, 0.0, Vector3.ZERO],
	&"spine": [&"head", 0.13, 0.30, Kind.CONE, 30.0, 25.0, Vector3(-12, 0, 0)],
	&"head": [&"", 0.11, 0.07, Kind.CONE, 36.0, 45.0, Vector3(-6, 0, 0)],
	&"arm_r": [&"fore_r", 0.055, 0.035, Kind.CONE, 100.0, 45.0, Vector3(50, 0, 30)],
	&"arm_l": [&"fore_l", 0.055, 0.035, Kind.CONE, 100.0, 45.0, Vector3(50, 0, -30)],
	&"fore_r": [&"hand_r", 0.05, 0.03, Kind.HINGE, 60.0, 0.0, Vector3(80, 0, 0)],
	&"fore_l": [&"hand_l", 0.05, 0.03, Kind.HINGE, 60.0, 0.0, Vector3(80, 0, 0)],
	&"leg_r": [&"shin_r", 0.075, 0.09, Kind.CONE, 52.0, 22.0, Vector3(35, 0, 8)],
	&"leg_l": [&"shin_l", 0.075, 0.09, Kind.CONE, 52.0, 22.0, Vector3(35, 0, -8)],
	&"shin_r": [&"foot_r", 0.055, 0.045, Kind.HINGE, 59.0, 0.0, Vector3(-67, 0, 0)],
	&"shin_l": [&"foot_l", 0.055, 0.045, Kind.HINGE, 59.0, 0.0, Vector3(-67, 0, 0)],
	&"foot_r": [&"", 0.045, 0.02, Kind.CONE, 28.0, 12.0, Vector3.ZERO],
	&"foot_l": [&"", 0.045, 0.02, Kind.CONE, 28.0, 12.0, Vector3.ZERO],
}
## Parts whose falls are heard.
const LOUD: Array[StringName] = [&"hips", &"spine", &"head"]
const STILL_SPEED: float = 0.16
const STILL_TICKS: int = 24
const LONGEST_TICKS: int = 300
## The muscles let go little by little.
const TENSE_TICKS: int = 16
const TENSE_DAMP: float = 7.0
const LOOSE_DAMP: float = 1.4
## On the floor, the body calms down instead of trembling.
const SETTLE_FROM: int = 60
const SETTLE_DAMP: float = 9.0
const TOP_SPEED: float = 14.0

var slot: int = 0
var age: int = 0
## The dead stop for good; the living only wait on the floor.
var is_corpse: bool = false
var matters: bool = false
var is_still: bool = false

var _visual: CharacterVisual
var _skeleton: Skeleton3D
var _bodies: Dictionary[StringName, PhysicalBone3D] = {}
var _ways: Dictionary[StringName, Vector3] = {}
var _speeds: Dictionary[StringName, Vector3] = {}
var _cloth: LimpCloth = LimpCloth.new()
var _still_ticks: int = 0
var _quiet_ticks: int = 0
var _size: float = 1.0
var _met_wall: bool = false


## Null when the skeleton is another or there is no place for one more.
static func make(visual: CharacterVisual, mass: float, p_matters: bool = false) -> RagdollController:
	var skeleton: Skeleton3D = visual.skeleton()
	if skeleton == null:
		return null
	for bone: StringName in PARTS:
		if skeleton.find_bone(bone) < 0:
			return null
	var camera: Camera3D = visual.get_viewport().get_camera_3d()
	var here: Vector3 = visual.global_position
	var free: int = RagdollManager.ask(here, camera.global_position if camera != null else here, p_matters)
	if free < 0:
		return null
	var doll: RagdollController = RagdollController.new()
	doll.name = "Ragdoll"
	doll.slot = free
	doll.matters = p_matters
	doll._visual = visual
	doll._skeleton = skeleton
	visual.go_limp()
	skeleton.add_child(doll)
	doll._build(mass)
	doll._cloth.name = "LimpCloth"
	doll._cloth.setup(skeleton)
	doll._cloth.floor_height = here.y
	skeleton.add_child(doll._cloth)
	return doll


## The part of a body nearest to a place in the world.
static func struck_bone(skeleton: Skeleton3D, where: Vector3) -> StringName:
	var local: Vector3 = skeleton.global_transform.affine_inverse() * where
	var best: StringName = &"spine"
	var least: float = INF
	for bone: StringName in PARTS:
		var index: int = skeleton.find_bone(bone)
		if index < 0:
			continue
		var from: Vector3 = skeleton.get_bone_global_pose(index).origin
		var end: int = skeleton.find_bone(PARTS[bone][0]) if PARTS[bone][0] != &"" else -1
		var to: Vector3 = skeleton.get_bone_global_pose(end).origin if end >= 0 else from + skeleton.get_bone_global_pose(index).basis.y * 0.15
		var away: float = Geometry3D.get_closest_point_to_segment(local, from, to).distance_to(local) - float(PARTS[bone][1])
		if away < least:
			least = away
			best = bone
	return best


func _enter_tree() -> void:
	RagdollManager.enter(self)


func _exit_tree() -> void:
	RagdollManager.leave(self)


func center() -> Vector3:
	return _bodies[&"hips"].global_position if _bodies.has(&"hips") else global_position


func body(bone: StringName) -> PhysicalBone3D:
	return _bodies.get(bone)


func _build(mass: float) -> void:
	_size = _skeleton.get_bone_global_rest(_skeleton.find_bone(&"hips")).origin.y / 0.94
	for bone: StringName in PARTS:
		_add_body(bone, mass)


static func _radians(degrees: Vector3) -> Vector3:
	return Vector3(deg_to_rad(degrees.x), deg_to_rad(degrees.y), deg_to_rad(degrees.z))


func _add_body(bone: StringName, mass: float) -> void:
	var info: Array = PARTS[bone]
	var index: int = _skeleton.find_bone(bone)
	var rest: Vector3 = _skeleton.get_bone_global_rest(index).origin
	var end: int = _skeleton.find_bone(info[0]) if info[0] != &"" else -1
	var way: Vector3 = _skeleton.get_bone_global_rest(end).origin - rest if end >= 0 else Vector3.UP * 0.2 * _size
	var wide: float = float(info[1]) * _size
	var place: Transform3D
	var form: Shape3D
	match bone:
		&"hips", &"spine":
			# Flat boxes: a trunk lies down, it does not roll.
			var across: float = absf(_skeleton.get_bone_global_rest(_skeleton.find_bone(&"leg_r" if bone == &"hips" else &"arm_r")).origin.x)
			var box: BoxShape3D = BoxShape3D.new()
			box.size = Vector3(across * (1.9 if bone == &"hips" else 1.45), way.length() * 0.92, wide * 1.7)
			form = box
			place = Transform3D(Basis.IDENTITY, way * 0.5)
		&"foot_r", &"foot_l":
			var sole: BoxShape3D = BoxShape3D.new()
			sole.size = Vector3(0.09 * _size, wide * 1.6, 0.24 * _size)
			form = sole
			way = Vector3.DOWN
			place = Transform3D(Basis.IDENTITY, Vector3(0.0, -rest.y + wide * 0.8, -0.06 * _size))
		_:
			var length: float = maxf(way.length(), 0.05)
			var capsule: CapsuleShape3D = CapsuleShape3D.new()
			capsule.radius = minf(wide, length * 0.48)
			capsule.height = maxf(length * 0.96, capsule.radius * 2.0)
			form = capsule
			place = Transform3D(Basis(_turn_to(Vector3.UP, way / length)), way * 0.5)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = form
	var part: PhysicalBone3D = PhysicalBone3D.new()
	part.name = "Body_" + bone
	part.bone_name = bone
	part.mass = maxf(75.0 * mass * float(info[2]), 0.8)
	part.friction = 0.85
	part.bounce = 0.0
	part.linear_damp = 0.12
	part.angular_damp = TENSE_DAMP
	part.can_sleep = true
	part.collision_layer = 1 << (RagdollManager.FIRST_LAYER + slot)
	part.collision_mask = HitQuery.WORLD_MASK | part.collision_layer
	part.body_offset = place
	part.add_child(shape)
	add_child(part)
	part.global_transform = _skeleton.global_transform * _skeleton.get_bone_global_pose(index) * place
	_ways[bone] = way.normalized()
	_bodies[bone] = part


## The joints remember the pose in which they are made as their middle, so the parts take that pose for a moment.
## The order matters: changing the offset puts the part back in the skeleton, and the type is what makes the joint.
func _join() -> void:
	var before: Dictionary[StringName, Transform3D] = {}
	var middle: Dictionary[StringName, Transform3D] = {}
	for bone: StringName in _bodies:
		var part: PhysicalBone3D = _bodies[bone]
		before[bone] = part.global_transform
		if PARTS[bone][3] != Kind.ROOT:
			# A hinge turns around its Z, a cone opens around its X.
			var axes: Basis = Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT) if PARTS[bone][3] == Kind.HINGE else Basis(_turn_to(Vector3.RIGHT, _ways[bone]))
			part.joint_offset = part.body_offset.affine_inverse() * Transform3D(axes, Vector3.ZERO)
	for bone: StringName in _bodies:
		var above: StringName = _above(bone)
		var own: Transform3D = Transform3D(Basis.from_euler(_radians(PARTS[bone][6])), _rest_from(above, bone))
		middle[bone] = middle[above] * own if above != &"" else _skeleton.global_transform.orthonormalized() * own
		_bodies[bone].global_transform = middle[bone] * _bodies[bone].body_offset
	for bone: StringName in _bodies:
		var info: Array = PARTS[bone]
		var part: PhysicalBone3D = _bodies[bone]
		if info[3] == Kind.HINGE:
			part.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
			part.set(&"joint_constraints/angular_limit_enabled", true)
			part.set(&"joint_constraints/angular_limit_upper", float(info[4]))
			part.set(&"joint_constraints/angular_limit_lower", -float(info[4]))
		elif info[3] == Kind.CONE:
			part.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
			part.set(&"joint_constraints/swing_span", float(info[4]))
			part.set(&"joint_constraints/twist_span", float(info[5]))
	for bone: StringName in before:
		_bodies[bone].global_transform = before[bone]


static func _turn_to(from: Vector3, to: Vector3) -> Quaternion:
	return Quaternion(from, to) if from.dot(to) > -0.999 else Quaternion(Vector3.BACK if absf(from.z) < 0.5 else Vector3.RIGHT, PI)


## The body leaves with one speed and one turn, and the struck part goes ahead of it.
func throw(speed: Vector3, turn: Vector3, struck: StringName = &"spine", more: Vector3 = Vector3.ZERO) -> void:
	physical_bones_start_simulation()
	_join()
	_part_overlaps()
	var middle: Vector3 = center()
	for bone: StringName in _bodies:
		var part: PhysicalBone3D = _bodies[bone]
		part.linear_velocity = (speed + turn.cross(part.global_position - middle)).limit_length(TOP_SPEED)
		part.angular_velocity = turn
	push(struck, more)
	for bone: StringName in LOUD:
		_speeds[bone] = _bodies[bone].linear_velocity


## A blow on one part of a body that is already limp.
func push(struck: StringName, more: Vector3) -> void:
	if not _bodies.has(struck):
		return
	var part: PhysicalBone3D = _bodies[struck]
	part.linear_velocity = (part.linear_velocity + more).limit_length(TOP_SPEED)
	var above: StringName = _above(struck)
	if above != &"":
		_bodies[above].linear_velocity = (_bodies[above].linear_velocity + more * 0.5).limit_length(TOP_SPEED)
	_still_ticks = 0
	is_still = false


func _above(bone: StringName) -> StringName:
	# Some skeletons have more bones in between, such as a waist.
	var parent: int = _skeleton.get_bone_parent(_skeleton.find_bone(bone))
	while parent >= 0:
		if _bodies.has(StringName(_skeleton.get_bone_name(parent))):
			return StringName(_skeleton.get_bone_name(parent))
		parent = _skeleton.get_bone_parent(parent)
	return &""


## Where a bone starts at rest, seen from the part above it.
func _rest_from(above: StringName, bone: StringName) -> Vector3:
	var own: Vector3 = _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).origin
	return _skeleton.get_bone_global_rest(_skeleton.find_bone(above)).affine_inverse() * own if above != &"" else own


## Neighbours never collide, nor do parts that are already one inside the other: they would jump apart.
func _part_overlaps() -> void:
	var names: Array = _bodies.keys()
	for i: int in names.size():
		for j: int in range(i + 1, names.size()):
			var a: PhysicalBone3D = _bodies[names[i]]
			var b: PhysicalBone3D = _bodies[names[j]]
			var reach: float = _half_width(a) + _half_width(b) + 0.02
			var ends: PackedVector3Array = Geometry3D.get_closest_points_between_segments(_tip(a, -1.0), _tip(a, 1.0), _tip(b, -1.0), _tip(b, 1.0))
			if _above(names[j]) == names[i] or _above(names[i]) == names[j] or _above(names[i]) == _above(names[j]) or ends[0].distance_to(ends[1]) < reach:
				a.add_collision_exception_with(b)
				b.add_collision_exception_with(a)


func _tip(part: PhysicalBone3D, side: float) -> Vector3:
	var form: Shape3D = (part.get_child(0) as CollisionShape3D).shape
	var half: Vector3 = Vector3.UP * ((form as CapsuleShape3D).height * 0.5 - (form as CapsuleShape3D).radius) if form is CapsuleShape3D else Vector3.UP * (form as BoxShape3D).size.y * 0.3
	return part.global_transform * (half * side)


func _half_width(part: PhysicalBone3D) -> float:
	var form: Shape3D = (part.get_child(0) as CollisionShape3D).shape
	return (form as CapsuleShape3D).radius if form is CapsuleShape3D else maxf((form as BoxShape3D).size.x, (form as BoxShape3D).size.z) * 0.5


func _physics_process(_delta: float) -> void:
	if not is_simulating_physics():
		return
	age += 1
	if age <= TENSE_TICKS:
		for bone: StringName in _bodies:
			_bodies[bone].angular_damp = lerpf(TENSE_DAMP, LOOSE_DAMP, float(age) / TENSE_TICKS)
	elif age > SETTLE_FROM:
		for bone: StringName in _bodies:
			_bodies[bone].angular_damp = minf(_bodies[bone].angular_damp + 0.12, SETTLE_DAMP)
			_bodies[bone].linear_damp = minf(_bodies[bone].linear_damp + 0.05, 3.0) if _bodies[bone].linear_velocity.length() < 1.0 else 0.12
	_quiet_ticks = maxi(_quiet_ticks - 1, 0)
	var fastest: float = 0.0
	for bone: StringName in _bodies:
		# A finger may still tremble; the trunk may not.
		fastest = maxf(fastest, _bodies[bone].linear_velocity.length() * (1.0 if LOUD.has(bone) else 0.4))
	for bone: StringName in LOUD:
		var now: Vector3 = _bodies[bone].linear_velocity
		var lost: float = _speeds[bone].length() - now.length() if (now - _speeds[bone]).length() > GameFeel.now().fall_speed else 0.0
		var before: Vector3 = _speeds[bone]
		_speeds[bone] = now
		if lost > GameFeel.now().fall_speed and not _met_wall and age > 1:
			_look_for_wall(_bodies[bone].global_position, before, lost)
		if lost > GameFeel.now().fall_speed and _quiet_ticks == 0 and age > 3:
			_quiet_ticks = 14
			landed.emit(_bodies[bone].global_position, lost)
	if age % 10 == 1:
		_cloth.floor_height = _floor_below()
	_still_ticks = _still_ticks + 1 if fastest < STILL_SPEED * _size else 0
	is_still = _still_ticks >= STILL_TICKS or age >= LONGEST_TICKS
	if is_still and is_corpse:
		rest()


func _look_for_wall(where: Vector3, speed: Vector3, lost: float) -> void:
	var flat: Vector3 = Vector3(speed.x, 0.0, speed.z)
	if flat.length() < GameFeel.now().fall_speed:
		return
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(where - flat.normalized() * 0.2, where + flat.normalized() * 0.6 * _size, HitQuery.WORLD_MASK)
	var found: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if found.is_empty() or absf((found["normal"] as Vector3).y) > 0.5:
		return
	_met_wall = true
	hit_wall.emit(found["position"], found["normal"], lost)


func _floor_below() -> float:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(center() + Vector3.UP * 0.3, center() + Vector3.DOWN * 6.0, HitQuery.WORLD_MASK)
	var found: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return (found["position"] as Vector3).y if not found.is_empty() else _cloth.floor_height


## Local pose of every part, as the physics left it.
func pose() -> Dictionary[int, Transform3D]:
	var inverse: Transform3D = _skeleton.global_transform.affine_inverse()
	var whole: Dictionary[int, Transform3D] = {}
	var local: Dictionary[int, Transform3D] = {}
	for bone: StringName in _bodies:
		var index: int = _skeleton.find_bone(bone)
		var part: PhysicalBone3D = _bodies[bone]
		whole[index] = inverse * part.global_transform * part.body_offset.affine_inverse()
		var parent: int = _skeleton.get_bone_parent(index)
		var base: Transform3D = whole[parent] if whole.has(parent) else _skeleton.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
		var turned: Transform3D = (base.affine_inverse() * whole[index]).orthonormalized()
		# Only the hips travel; the others stay in their joints.
		local[index] = turned if bone == &"hips" else Transform3D(turned.basis, _skeleton.get_bone_pose_position(index))
	for index: int in _cloth.last:
		local[index] = Transform3D(Basis(_cloth.last[index]), _skeleton.get_bone_pose_position(index))
	return local


## Ends the physics and keeps the pose.
func rest() -> void:
	if is_queued_for_deletion():
		return
	var last: Dictionary[int, Transform3D] = pose()
	physical_bones_stop_simulation()
	active = false
	for index: int in last:
		_skeleton.set_bone_pose_rotation(index, last[index].basis.get_rotation_quaternion())
		_skeleton.set_bone_pose_position(index, last[index].origin)
	_cloth.active = false
	_cloth.queue_free()
	RagdollManager.leave(self)
	set_physics_process(false)
	queue_free()
