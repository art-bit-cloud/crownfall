class_name HitQuery
extends RefCounted
## The same shape query for player and enemies: circle, then angle, then walls.

const WORLD_MASK: int = 1
const PLAYER_HURTBOX_MASK: int = 8
const ENEMY_HURTBOX_MASK: int = 16
## Who is on the side of the hero in the battles: his blows look only for the enemies, so they never find these.
const FRIEND_HURTBOX_MASK: int = 128
const CHEST_HEIGHT: float = 1.0


static func find(space: PhysicsDirectSpaceState3D, origin: Vector3, facing: Vector3,
		radius: float, arc_deg: float, mask: int) -> Array[Hurtbox]:
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.4
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, origin + Vector3.UP * CHEST_HEIGHT)
	query.collision_mask = mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var found: Array[Hurtbox] = []
	for result: Dictionary in space.intersect_shape(query, 64):
		var hurtbox: Hurtbox = result["collider"] as Hurtbox
		if hurtbox == null or found.has(hurtbox):
			continue
		if _inside_arc(origin, facing, hurtbox, arc_deg) and is_clear(space, origin, hurtbox.global_position):
			found.append(hurtbox)
	return found


## The first body that a small ball touches, or null.
static func touch(space: PhysicsDirectSpaceState3D, where: Vector3, radius: float, mask: int) -> Hurtbox:
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = radius
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform = Transform3D(Basis.IDENTITY, where)
	query.collision_mask = mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in space.intersect_shape(query, 4):
		if result["collider"] is Hurtbox:
			return result["collider"] as Hurtbox
	return null


## True when no wall stands between two points on the ground.
static func is_clear(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	var start: Vector3 = Vector3(from.x, from.y + CHEST_HEIGHT, from.z)
	var end: Vector3 = Vector3(to.x, to.y + CHEST_HEIGHT, to.z)
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(start, end, WORLD_MASK)).is_empty()


static func _inside_arc(origin: Vector3, facing: Vector3, hurtbox: Hurtbox, arc_deg: float) -> bool:
	if arc_deg >= 360.0:
		return true
	var offset: Vector3 = hurtbox.global_position - origin
	offset.y = 0.0
	var distance: float = offset.length()
	if distance <= hurtbox.body_radius:
		return true
	# The edge of the body counts, not only its center.
	var slack: float = asin(hurtbox.body_radius / distance)
	return facing.angle_to(offset) <= deg_to_rad(arc_deg) * 0.5 + slack
