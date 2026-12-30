class_name AbsorbSwirl
extends LightRibbons
## What was collected turns around the hero, closing in from the feet to the chest.

const TURNS: float = 1.15

var _to: Node3D
var _age: float = 0.0
var _seconds: float = 0.5
var _start: float = 0.0


func run(to: Node3D, color: Color, amount: int, seconds: float) -> void:
	_to = to
	_seconds = seconds
	_start = randf() * TAU
	for i: int in amount:
		add_strand(color, 0.12, 0.24)


func _process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(_to):
		queue_free()
		return
	var part: float = _age / _seconds
	var feet: Vector3 = _to.get_global_transform_interpolated().origin
	for i: int in strands.size():
		if part >= 1.0:
			move(strands[i], delta)
			continue
		var angle: float = _start + TAU * i / strands.size() + part * TURNS * TAU
		var radius: float = lerpf(0.95, 0.25, part * part)
		var height: float = lerpf(0.1, 1.5, smoothstep(0.0, 1.0, part))
		strands[i].power = minf(part * 6.0, 1.0)
		move(strands[i], delta, feet + Vector3(cos(angle) * radius, height, sin(angle) * radius))
	draw()
	if part >= 1.0 and is_out():
		queue_free()
