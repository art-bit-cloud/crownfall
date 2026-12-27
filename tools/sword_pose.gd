extends SceneTree
## Sample of another way to stand with the great sword up, only to look at: nothing in the game reads it and no clip changes.
## now: the guard of the game. left_up: the left hand near the guard of the sword and the right one by the pommel. right_up: the other way.
## Usage: godot --path . --windowed --resolution 700x860 -s res://tools/sword_pose.gd -- <tag> <male|female> <hair> <rarity>
## Pictures: build/captures/sword_<tag>_<pose>_<front|side|game>.png. The bones go to build/captures/sword_<tag>.json, to be measured.

const POSES: Array[String] = ["now", "left_up", "right_up"]
## The space of the model looks to -Z. The upper fist, and the way of the blade: 25 degrees ahead and a little to the right of the face.
const FIST: Vector3 = Vector3(0.15, 1.21, -0.35)
const LEAN: float = 25.0
const TO_THE_RIGHT: float = 8.0
## Between the middles of the two fists.
const APART: float = 0.125
const KNEES: float = 0.035
## Where each elbow points to.
const ELBOWS: Dictionary[String, Vector3] = {"l": Vector3(-0.35, -1.0, 0.25), "r": Vector3(0.75, -1.0, 0.25)}

var _skeleton: Skeleton3D
var _visual: Node3D
var _dump: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(120.0).timeout.connect(quit)
	physics_interpolation = false
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var room: Node3D = Node3D.new()
	root.add_child(room)
	var sky: WorldEnvironment = WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.32, 0.34, 0.38)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	sky.environment.ambient_light_energy = 0.8
	room.add_child(sky)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_energy = 1.7
	room.add_child(sun)
	var floor_mesh: PlaneMesh = PlaneMesh.new()
	floor_mesh.size = Vector2(12.0, 12.0)
	var stone: StandardMaterial3D = StandardMaterial3D.new()
	stone.albedo_color = Color(0.22, 0.23, 0.26)
	floor_mesh.material = stone
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = floor_mesh
	room.add_child(ground)
	var camera: Camera3D = Camera3D.new()
	room.add_child(camera)
	_visual = load("res://scenes/components/character_visual.gd").new()
	var model: Node = (load("res://assets/models/hero.glb") as PackedScene).instantiate()
	model.name = "Model"
	_visual.add_child(model)
	room.add_child(_visual)
	_visual.call("take_look", BodyLook.make(StringName(words[1]), StringName(words[2]), false))
	_visual.call("wear", int(words[3]))
	var warrior: Resource = root.get_node("Session").get("CLASSES")[0]
	var look: Resource = root.get_node("Session").call("weapon_look", warrior)
	_visual.call("hold_gear", look, warrior.get("id"), 0, false, Color.WHITE)
	_visual.set_physics_process(false)
	var player: AnimationPlayer = _visual.find_children("*", "AnimationPlayer", true, false)[0]
	_skeleton = _visual.find_children("*", "Skeleton3D", true, false)[0]
	for pose: String in POSES:
		player.play("idle" if pose == "now" else "relax")
		player.seek(0.0, true)
		player.pause()
		if pose != "now":
			_stand(pose == "left_up")
		await process_frame
		_keep(pose)
		for view: String in ["front", "side", "game"]:
			_aim(camera, sun, view)
			for i: int in 4:
				await process_frame
			root.get_texture().get_image().save_png("res://build/captures/sword_%s_%s_%s.png" % [words[0], pose, view])
	var file: FileAccess = FileAccess.open("res://build/captures/sword_%s.json" % words[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(_dump))
	file.close()
	quit()


func _aim(camera: Camera3D, sun: DirectionalLight3D, view: String) -> void:
	if view == "game":
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 60.0
		var tilt: Basis = Basis(Vector3.RIGHT, deg_to_rad(-35.0))
		camera.transform = Transform3D(tilt, Vector3.UP * 1.3 + tilt.z * 5.0)
		sun.look_at_from_position(Vector3(0.5, 1.2, 1.0), Vector3.ZERO)
		return
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.35
	var from: Vector3 = Vector3(0.0, 0.06, -1.0) if view == "front" else Vector3(1.0, 0.06, 0.0)
	var middle: Vector3 = Vector3(0.0, 1.5, 0.0 if view == "front" else -0.6)
	camera.look_at_from_position(middle + from * 6.0, middle)
	sun.look_at_from_position(from.rotated(Vector3.UP, 0.5) + Vector3.UP * 0.7, Vector3.ZERO)


func _stand(left_is_up: bool) -> void:
	_bend_knees()
	# Looks ahead with the trunk straight: the rest leans on one leg and turns a little.
	for bone: String in ["spine", "head"]:
		var index: int = _skeleton.find_bone(bone)
		var pose: Transform3D = _skeleton.get_bone_global_pose(index)
		var straight: Basis = _skeleton.get_bone_global_rest(index).basis
		_skeleton.set_bone_global_pose(index, Transform3D(pose.basis.orthonormalized().slerp(straight.orthonormalized(), 0.85), pose.origin))
	var blade: Vector3 = Vector3(sin(deg_to_rad(TO_THE_RIGHT)), cos(deg_to_rad(LEAN)), -sin(deg_to_rad(LEAN))).normalized()
	var low: Vector3 = FIST - blade * APART
	_hold("l", FIST if left_is_up else low, blade)
	_hold("r", low if left_is_up else FIST, blade)
	# The thin side looks ahead, so the blade does not cover the face.
	var back: Vector3 = -blade
	var up: Vector3 = -(Vector3.FORWARD - blade * Vector3.FORWARD.dot(blade)).normalized()
	var grip: int = _skeleton.find_bone("grip_r")
	_skeleton.set_bone_global_pose(grip, Transform3D(Basis(up.cross(back), up, back) * _skeleton.get_bone_global_rest(grip).basis, FIST))


## The hips go down and the feet stay.
func _bend_knees() -> void:
	var feet: Dictionary[String, Transform3D] = {}
	for side: String in ["l", "r"]:
		feet[side] = _skeleton.get_bone_global_pose(_skeleton.find_bone("foot_" + side))
	var hips: int = _skeleton.find_bone("hips")
	var pose: Transform3D = _skeleton.get_bone_global_pose(hips)
	_skeleton.set_bone_global_pose(hips, Transform3D(pose.basis, pose.origin + Vector3.DOWN * KNEES))
	for side: String in ["l", "r"]:
		_reach("leg_" + side, "shin_" + side, "foot_" + side, feet[side].origin, Vector3.FORWARD)
		var foot: int = _skeleton.find_bone("foot_" + side)
		_skeleton.set_bone_global_pose(foot, feet[side])


## Two bones to a place, with the joint in the middle bent to the side of the pole.
func _reach(first: String, second: String, last: String, goal: Vector3, pole: Vector3) -> void:
	var upper: int = _skeleton.find_bone(first)
	var fore: int = _skeleton.find_bone(second)
	var a_at: Transform3D = _skeleton.get_bone_global_pose(upper)
	var b_at: Transform3D = _skeleton.get_bone_global_pose(fore)
	var c_at: Vector3 = _skeleton.get_bone_global_pose(_skeleton.find_bone(last)).origin
	var a: float = a_at.origin.distance_to(b_at.origin)
	var b: float = b_at.origin.distance_to(c_at)
	var far: float = minf(a_at.origin.distance_to(goal), (a + b) * 0.998)
	var axis: Vector3 = (goal - a_at.origin).normalized()
	var along: float = (a * a - b * b + far * far) / (2.0 * far)
	var bent: Vector3 = a_at.origin + axis * along + pole.slide(axis).normalized() * sqrt(maxf(a * a - along * along, 0.0))
	_skeleton.set_bone_global_pose(upper, Transform3D(Basis(Quaternion((b_at.origin - a_at.origin).normalized(), (bent - a_at.origin).normalized())) * a_at.basis, a_at.origin))
	b_at = _skeleton.get_bone_global_pose(fore)
	c_at = _skeleton.get_bone_global_pose(_skeleton.find_bone(last)).origin
	_skeleton.set_bone_global_pose(fore, Transform3D(Basis(Quaternion((c_at - b_at.origin).normalized(), (goal - b_at.origin).normalized())) * b_at.basis, b_at.origin))


## The fist closes around the handle: thumbs to the blade, with the wrist as straight as it can be.
func _hold(side: String, fist: Vector3, blade: Vector3) -> void:
	var fore: int = _skeleton.find_bone("fore_" + side)
	var hand: int = _skeleton.find_bone("hand_" + side)
	var rest_hand: Transform3D = _skeleton.get_bone_global_rest(hand)
	var rest_fore: Transform3D = _skeleton.get_bone_global_rest(fore)
	var rest_way: Vector3 = (rest_hand.origin - rest_fore.origin).normalized()
	var palm: Vector3 = _skeleton.get_bone_global_rest(_skeleton.find_bone("grip_r")).origin
	palm.x *= 1.0 if side == "r" else -1.0
	var wrist: Vector3 = fist + Vector3(0.0, 0.0, 0.09)
	var turned: Basis = Basis.IDENTITY
	for i: int in 12:
		_reach("arm_" + side, "fore_" + side, "hand_" + side, wrist, ELBOWS[side])
		var elbow: Vector3 = _skeleton.get_bone_global_pose(fore).origin
		var way: Vector3 = (_skeleton.get_bone_global_pose(hand).origin - elbow).normalized()
		var straight: Basis = Basis(Quaternion(rest_way, way))
		var thumb: Vector3 = (straight * Vector3.FORWARD).slide(way).normalized()
		var twist: Basis = Basis(way, thumb.signed_angle_to(blade.slide(way).normalized(), way))
		straight = twist * straight
		turned = Basis(Quaternion((straight * Vector3.FORWARD).normalized(), blade)) * straight
		_skeleton.set_bone_global_pose(fore, Transform3D(straight * rest_fore.basis, elbow))
		wrist = fist - turned * (palm - rest_hand.origin)
	_skeleton.set_bone_global_pose(hand, Transform3D(turned * rest_hand.basis, _skeleton.get_bone_global_pose(hand).origin))
	var at: Vector3 = _skeleton.get_bone_global_pose(hand) * (rest_hand.affine_inverse() * palm)
	var arm: Vector3 = _skeleton.get_bone_global_pose(_skeleton.find_bone("arm_" + side)).origin
	var joint: Vector3 = _skeleton.get_bone_global_pose(fore).origin
	var end: Vector3 = _skeleton.get_bone_global_pose(hand).origin
	print("HOLD %s misses the handle by %.3f m, elbow %d degrees, wrist bent %d" % [side, at.distance_to(fist), roundi(180.0 - rad_to_deg((joint - arm).angle_to(end - joint))), roundi(rad_to_deg((end - joint).angle_to(turned * rest_way)))])


func _keep(pose: String) -> void:
	var row: Array = []
	var bones: Array[String] = []
	for bone: int in _skeleton.get_bone_count():
		bones.append(_skeleton.get_bone_name(bone))
		var move: Transform3D = _skeleton.get_bone_global_pose(bone) * _skeleton.get_bone_global_rest(bone).affine_inverse()
		for axis: Vector3 in [move.basis.x, move.basis.y, move.basis.z, move.origin]:
			for value: float in [axis.x, axis.y, axis.z]:
				row.append(snappedf(value, 0.00001))
	if _dump.is_empty():
		_dump = {"bones": bones, "clips": {}, "swords": {}}
	_dump["clips"][pose] = [row]
	var points: Array = []
	for held: Variant in _visual.get("_held"):
		for node: Node in held.node.find_children("*", "MeshInstance3D", true, false) + ([held.node] if held.node is MeshInstance3D else []):
			var to: Transform3D = _skeleton.global_transform.affine_inverse() * (node as Node3D).global_transform
			for point: Vector3 in (node as MeshInstance3D).mesh.get_faces():
				var at: Vector3 = to * point
				points.append([snappedf(at.x, 0.0001), snappedf(at.y, 0.0001), snappedf(at.z, 0.0001)])
	_dump["swords"][pose] = points
