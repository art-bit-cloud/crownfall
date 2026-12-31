class_name RiokRite
extends SkyRite
## What the abilities of the Riok share: his arms leave his back to work somewhere else, and his body is without them until they return.

const RIOK: StringName = &"riok"
## The light of his ring, and what burns under it.
const HALO: Color = Color(1.0, 0.58, 0.20)
const EMBER: Color = Color(0.55, 0.10, 0.03)

const RING: Shader = preload("res://scenes/player/riok/riok_ring.gdshader")

var _lent: Array[MeshInstance3D] = []


## Leaves the body of the hero. In the game and not on his back while this rite lasts, or until give_back().
func lend(which: String) -> RiokArm:
	var arm: RiokArm = make_arm(which)
	var worn: MeshInstance3D = _on_body(which)
	if worn != null:
		worn.hide()
		_lent.append(worn)
	arm.go(from_body(which))
	return arm


## One more arm, in the color of the armor that he wears.
func make_arm(which: String) -> RiokArm:
	var arm: RiokArm = RiokArm.make(which)
	add_child(arm)
	var worn: MeshInstance3D = _on_body(which)
	if worn != null:
		arm.dye(worn.get_active_material(0) as ShaderMaterial)
	return arm


## Where this arm is, or would be, on the body.
func from_body(which: String) -> RiokArm.Pose:
	var pose: RiokArm.Pose = RiokArm.Pose.new()
	pose.shoulder = player.visual.bone_point(StringName(which + "_upper"))
	pose.wrist = player.visual.bone_point(StringName(which + "_hand"))
	pose.palm = player.get_facing()
	pose.fingers = (pose.wrist - player.visual.bone_point(StringName(which + "_fore"))).normalized()
	pose.bend = side_of(which)
	return pose


func side_of(which: String) -> Vector3:
	return player.get_facing().cross(Vector3.UP) * (1.0 if which.ends_with("_r") else -1.0)


## The light of his ring, somewhere. The size is from side to side, with the fire.
func ring(where: Vector3, size: float) -> MeshInstance3D:
	return shape(quad(), paint(RING, HALO, EMBER), where, size)


func give_back() -> void:
	for worn: MeshInstance3D in _lent:
		if is_instance_valid(worn):
			worn.show()
	_lent.clear()


## A step from one place to another, with the elbow and the hand.
static func between(a: RiokArm.Pose, b: RiokArm.Pose, t: float) -> RiokArm.Pose:
	var made: RiokArm.Pose = RiokArm.Pose.new()
	made.shoulder = a.shoulder.lerp(b.shoulder, t)
	made.wrist = a.wrist.lerp(b.wrist, t)
	made.fingers = a.fingers.lerp(b.fingers, t)
	made.palm = a.palm.lerp(b.palm, t)
	made.bend = a.bend.lerp(b.bend, t)
	made.size = lerpf(a.size, b.size, t)
	return made


## Every hero that may strike with him, he too.
func heroes() -> Array[Player]:
	var found: Array[Player] = []
	for node: Node in get_tree().get_nodes_in_group(StatusComponent.GROUP):
		var hero: Player = (node as StatusComponent).body() as Player
		if hero != null:
			found.append(hero)
	return found


func puff(where: Vector3, amount: int = 8) -> void:
	effects.shadow_puff(where, Settings.amount(amount))


func _on_body(which: String) -> MeshInstance3D:
	var rig: Skeleton3D = player.visual.skeleton()
	return rig.get_node_or_null("Riok_Arm_" + which) as MeshInstance3D if rig != null else null


func _exit_tree() -> void:
	give_back()
