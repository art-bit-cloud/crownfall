class_name PickupTrail
extends LightRibbons
## The strand behind something that flies to the hero. It ends by itself after the thing is gone.

var _of: Node3D


func follow(of: Node3D, color: Color, width: float, head: float) -> void:
	_of = of
	add_strand(color, width, head)


func _process(delta: float) -> void:
	if is_instance_valid(_of) and not _of.is_queued_for_deletion():
		move(strands[0], delta, _of.get_global_transform_interpolated().origin)
	else:
		move(strands[0], delta)
		if is_out():
			queue_free()
	draw()
