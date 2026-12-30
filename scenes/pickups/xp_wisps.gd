class_name XpWisps
extends LightRibbons
## Experience leaving the body: strands of golden light that rise, hang for an instant and run into the hero.
## It is only the picture. The experience was already paid.

signal arrived

## From the body to the hero. The bar of experience waits for the first one.
const FIRST_SECONDS: float = 0.75
const BETWEEN: float = 0.05
## Share of the way that is only rising.
const RISE: float = 0.42
const GOLD: Color = Color(1.0, 0.62, 0.20)

var _to: Node3D
var _from: Vector3
var _age: float = 0.0
var _peaks: PackedVector3Array = []
var _bends: PackedVector3Array = []
var _done: Array[bool] = []


func run(from: Vector3, to: Node3D, amount: int) -> void:
	_from = from
	_to = to
	var turn: float = randf() * TAU
	for i: int in amount:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, turn + TAU * i / amount)
		_peaks.append(out * randf_range(0.5, 1.0) + Vector3.UP * randf_range(1.0, 1.7))
		_bends.append(out.rotated(Vector3.UP, 0.9) * randf_range(0.5, 1.1) + Vector3.UP * randf_range(0.1, 0.7))
		_done.append(false)
		add_strand(GOLD, randf_range(0.09, 0.13), randf_range(0.26, 0.36))


func _process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(_to):
		queue_free()
		return
	var goal: Vector3 = _to.get_global_transform_interpolated().origin + Vector3.UP * 1.1
	for i: int in strands.size():
		if _done[i]:
			move(strands[i], delta)
			continue
		var part: float = (_age - BETWEEN * i) / FIRST_SECONDS
		if part <= 0.0:
			continue
		move(strands[i], delta, _place(i, minf(part, 1.0), goal))
		if part >= 1.0:
			_done[i] = true
			arrived.emit()
	draw()
	if not _done.has(false) and is_out():
		queue_free()


func _place(i: int, part: float, goal: Vector3) -> Vector3:
	var peak: Vector3 = _from + _peaks[i]
	var rise: float = minf(part / RISE, 1.0)
	var risen: Vector3 = _from.lerp(peak, 1.0 - pow(1.0 - rise, 3.0))
	if part <= RISE:
		return risen
	var run_part: float = pow((part - RISE) / (1.0 - RISE), 2.2)
	return peak.lerp(goal, run_part) + _bends[i] * sin(PI * run_part)
