class_name SmokeShot
extends EmberShot
## What the mage throws. The coil is a ball of smoke with a live coal inside. The ring is blown from the pipe, opens as it flies,
## and closes around the legs of whoever it reaches: the feet do not leave the ground until it is gone.

const HELD_TICKS: int = 72
const RING_FROM: float = 0.24
const RING_TO: float = 0.62

var is_ring: bool = false

var _ring: MeshInstance3D


func _dress() -> void:
	_burns = not is_ring
	if not _direction.is_zero_approx():
		basis = Basis.looking_at(_direction.normalized(), Vector3.UP)
	if is_ring:
		_ring = SmokeLook.ring(RING_FROM, 0.075)
		# the hole of the mesh looks up; the ring flies with the hole ahead
		_ring.rotation.x = PI * 0.5
		add_child(_ring)
		_ring.create_tween().tween_property(_ring, ^"scale", Vector3.ONE * RING_TO / RING_FROM, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		add_child(SmokeLook.wisp(8, 0.5, 0.45, 0.22))
	else:
		add_child(SmokeLook.ember(0.09))
		add_child(SmokeLook.wisp(20, 0.6, 0.62, 0.42))
	Sounds.add_loop(self, &"ember_fly_loop", -8.0 if is_ring else -3.0, 14.0)


func _reached(foe: Node3D) -> void:
	if not is_ring:
		return
	var body: Enemy = foe as Enemy
	if body != null:
		if body.is_alive():
			body.stun(HELD_TICKS, false)
	else:
		(foe as Player).hold_feet(0.0, HELD_TICKS)
	SmokeSnare.close(_effects, foe, HELD_TICKS)


func _burst() -> void:
	if is_ring:
		SmokeCloud.puff(_effects, global_position, 5, 0.9)
		queue_free()
		return
	SmokeCloud.puff(_effects, global_position, 8, 1.2)
	super()
