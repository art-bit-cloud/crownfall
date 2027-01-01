class_name PhotoFriend
extends Node3D
## A hero of another class who comes only for the photo. Nothing of him can be hit, and he does not fight.

const RISE_SECONDS: float = 0.28

var kind: HeroClass
var pose: int = 0

var _visual: CharacterVisual
var _gaze: PhotoGaze = PhotoGaze.new()


static func make(p_kind: HeroClass, p_pose: int) -> PhotoFriend:
	var friend: PhotoFriend = PhotoFriend.new()
	friend.kind = p_kind
	friend.pose = p_pose
	return friend


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_visual = CharacterVisual.new()
	var body: Node = kind.model.instantiate()
	body.name = "Model"
	_visual.add_child(body)
	add_child(_visual)
	_visual.show_sheet(Session.sheet(kind), kind)
	_visual.bridge_poses(true)
	_visual.skeleton().add_child(_gaze)
	PhotoPoses.strike(_visual, kind.id, pose)
	_visual.scale = Vector3.ONE * 0.86
	create_tween().tween_property(_visual, ^"scale", Vector3.ONE, RISE_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func look_at_lens(lens: Vector3) -> void:
	_gaze.lens = lens


func next_pose() -> void:
	pose += 1
	PhotoPoses.strike(_visual, kind.id, pose)
