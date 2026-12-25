@tool
class_name Block
extends StaticBody3D
## Grey box for test areas: one size drives both the mesh and the collision.

@export var size: Vector3 = Vector3.ONE:
	set(value):
		size = value
		_refresh()
@export var material: Material:
	set(value):
		material = value
		_refresh()

## Off when a model stands in for the grey box.
@export var is_drawn: bool = true:
	set(value):
		is_drawn = value
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	($Mesh as MeshInstance3D).visible = is_drawn
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = material
	($Mesh as MeshInstance3D).mesh = mesh
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	($Shape as CollisionShape3D).shape = shape
