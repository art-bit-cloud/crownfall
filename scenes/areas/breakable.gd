class_name Breakable
extends StaticBody3D
## A crate or a barrel that a blow breaks: planks fly to where the blow goes and what was inside comes out.

signal broken(where: Vector3)

const ENEMY_LAYER: int = 16
const PLANKS: int = 9
const PLANK_SECONDS: float = 7.0
const WOOD: Texture2D = preload("res://assets/textures/map/medieval_wood_a.png")

@export var mesh: Mesh
## Metres of its highest side.
@export var size: float = 0.8

var effects: Effects

var _health: HealthComponent = HealthComponent.new()
var _model: MeshInstance3D = MeshInstance3D.new()
## Where the blow went.
var _way: Vector3 = Vector3.FORWARD


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var box: AABB = mesh.get_aabb()
	var share: float = size / box.size.y
	_model.mesh = mesh
	_model.scale = Vector3.ONE * share
	_model.position = -(box.get_center() - Vector3.UP * box.size.y * 0.5) * share
	add_child(_model)
	# lower than the chest, or the ray of the blows would take it for a wall
	var solid: BoxShape3D = BoxShape3D.new()
	solid.size = Vector3(box.size.x * share, minf(size, 0.85), box.size.z * share)
	_shape(self, solid)
	add_child(_health)
	_health.setup(1)
	_health.died.connect(_break)
	var hurtbox: Hurtbox = Hurtbox.new()
	hurtbox.health = _health
	hurtbox.body_radius = maxf(box.size.x, box.size.z) * share * 0.5
	hurtbox.collision_layer = ENEMY_LAYER
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	var around: BoxShape3D = BoxShape3D.new()
	around.size = Vector3(solid.size.x, 1.8, solid.size.z)
	_shape(hurtbox, around)
	add_child(hurtbox)
	hurtbox.hit_taken.connect(func(hit: Hit) -> void: _way = hit.way(global_position))


func _shape(body: CollisionObject3D, what: BoxShape3D) -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = what
	shape.position.y = what.size.y * 0.5
	body.add_child(shape)


func _break() -> void:
	broken.emit(global_position)
	if effects != null:
		effects.play_at(&"hit_wall", global_position, 0.85)
		effects.dust(global_position + Vector3.UP * 0.3, _way, 14)
	_throw.call_deferred()


func _throw() -> void:
	var wood: StandardMaterial3D = StandardMaterial3D.new()
	wood.albedo_texture = WOOD
	wood.albedo_color = Color(0.85, 0.74, 0.62)
	wood.roughness = 0.9
	for i: int in PLANKS:
		var plank: RigidBody3D = RigidBody3D.new()
		plank.collision_layer = 0
		plank.collision_mask = 1
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(randf_range(0.08, 0.15), 0.025, randf_range(0.35, 0.8)) * size / 0.8
		box.material = wood
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = box
		plank.add_child(piece)
		var solid: BoxShape3D = BoxShape3D.new()
		solid.size = box.size
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = solid
		plank.add_child(shape)
		get_parent().add_child(plank)
		plank.global_position = global_position + Vector3(randf_range(-0.25, 0.25), randf_range(0.2, size), randf_range(-0.25, 0.25))
		plank.rotation = Vector3(randf(), randf(), randf()) * TAU
		plank.linear_velocity = (_way * randf_range(1.2, 4.2) + Vector3(randf_range(-1.6, 1.6), randf_range(1.6, 4.2), randf_range(-1.6, 1.6)))
		plank.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		var end: Tween = plank.create_tween()
		end.tween_interval(PLANK_SECONDS + randf())
		end.tween_property(piece, ^"scale", Vector3.ONE * 0.01, 0.5)
		end.tween_callback(plank.queue_free)
	queue_free()
