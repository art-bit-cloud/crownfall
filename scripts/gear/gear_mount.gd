class_name GearMount
extends Resource
## Where one part of an equipment goes. Places are in the space of the model, that looks to -Z.

## Node of the scene. Empty takes the whole scene.
@export var part: StringName
@export var bone: StringName = &"grip_r"
## Another bone when the body does not have the first one.
@export var spare_bone: StringName
## Where it rests out of combat. Empty: it never leaves the first bone.
@export var rest_bone: StringName
@export var rest_grip: Vector3
## How far behind the right hand the left one may hold, in metres (tools/hilt_look.gd measures the hilts). Only the warrior uses it.
@export var hilt: float = 0.088
## Where the point looks to while it rests, and the edge.
@export var rest_way: Vector3 = Vector3.DOWN
@export var rest_edge: Vector3 = Vector3.LEFT


func rest_transform() -> Transform3D:
	var back: Vector3 = -rest_way.normalized()
	var up: Vector3 = -(rest_edge - back * rest_edge.dot(back)).normalized()
	return Transform3D(Basis(up.cross(back), up, back), rest_grip)
