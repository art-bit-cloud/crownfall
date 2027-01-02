class_name CrownSmith
extends RefCounted
## SKETCH. Forges the seventh part of the Crown that stands behind one throne: a band of black iron with gold rails, one great open point
## and two smaller ones. Part 0 looks to the north. Small, the seven together are the crown that floats in the middle.

const AWAY: float = 16.4
const HALF: float = 23.5
const TOP: float = 4.3
const IRON: Color = Color(1.0, 0.0, 0.0, 1.0)
const GOLD: Color = Color(1.0, 1.0, 0.0, 1.0)
const GEM: Color = Color(1.0, 0.0, 1.0, 1.0)

var _tool: SurfaceTool = SurfaceTool.new()
var _all: Color


## gilded: how much of it is gold, for the small crown.
static func part(height: float, gilded: bool, sheet: Material) -> ArrayMesh:
	var smith: CrownSmith = CrownSmith.new()
	smith._all = GOLD if gilded else IRON
	smith._tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	smith._band()
	smith._point(0.0, 4.4, height, 0.38)
	for side: float in [-1.0, 1.0]:
		smith._point(side * 15.5, 2.3, height * 0.50, 0.24)
	smith._tool.set_material(sheet)
	return smith._tool.commit()


func _at(around: float, y: float, out: float = 0.0) -> Vector3:
	var turn: float = deg_to_rad(around)
	return Vector3(sin(turn), 0.0, -cos(turn)) * (AWAY + out) + Vector3.UP * y


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	var turns: bool = (b - a).cross(c - a).dot(out) > 0.0
	_tool.set_normal(out)
	for corner: Vector3 in ([a, c, b, a, d, c] if turns else [a, b, c, a, c, d]) as Array[Vector3]:
		_tool.add_vertex(corner)


func _bar(form: Transform3D, size: Vector3, color: Color) -> void:
	_tool.set_color(color)
	var h: Vector3 = size * 0.5
	for axis: int in 3:
		for sign: float in [-1.0, 1.0]:
			var out: Vector3 = Vector3.ZERO
			out[axis] = sign
			var u: Vector3 = Vector3.ZERO
			u[(axis + 1) % 3] = h[(axis + 1) % 3]
			var v: Vector3 = Vector3.ZERO
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			var middle: Vector3 = out * h[axis]
			_quad(form * (middle - u - v), form * (middle + u - v), form * (middle + u + v), form * (middle - u + v), (form.basis * out).normalized())


## From a to b, as wide as this on the wall and as deep as that towards the middle of the room.
func _rod(a: Vector3, b: Vector3, wide: float, deep: float, color: Color) -> void:
	var way: Vector3 = (b - a).normalized()
	var middle: Vector3 = (a + b) * 0.5
	var inward: Vector3 = Vector3(middle.x, 0.0, middle.z).normalized()
	inward = (inward - way * way.dot(inward)).normalized()
	_bar(Transform3D(Basis(inward.cross(way), inward, way), middle), Vector3(wide, deep, a.distance_to(b) + wide * 0.5), color)


func _curve(y: float, high: float, out: float, deep: float, color: Color, half: float = HALF) -> void:
	const SIDES: int = 14
	for i: int in SIDES:
		var a: float = lerpf(-half, half, float(i) / SIDES)
		var b: float = lerpf(-half, half, float(i + 1) / SIDES)
		_rod(_at(a, y, out), _at(b, y, out), high, deep, color)


func _band() -> void:
	_curve(TOP * 0.5 - 0.4, TOP + 0.8, 0.35, 0.5, IRON)
	_curve(0.25, 0.55, 0.0, 0.55, IRON)
	_curve(0.62, 0.12, -0.08, 0.5, GOLD)
	_curve(TOP - 0.55, 0.12, -0.08, 0.5, GOLD)
	_curve(TOP - 0.10, 0.50, 0.0, 0.75, _all)
	_curve(TOP + 0.20, 0.10, 0.0, 0.85, GOLD)
	# pointed arches in relief, with a stone between each two
	const MANY: int = 9
	var step: float = HALF * 2.0 / MANY
	for i: int in MANY:
		var middle: float = -HALF + step * (i + 0.5)
		for side: float in [-1.0, 1.0]:
			var last: Vector3 = _at(middle + side * step * 0.40, 0.7, 0.02)
			for k: int in 7:
				var share: float = k / 6.0
				var next: Vector3 = _at(middle + side * step * 0.40 * cos(share * PI * 0.5), 2.1 + 1.35 * sin(share * PI * 0.5), 0.02)
				_rod(last, next, 0.13, 0.30, _all)
				last = next
			_rod(_at(middle, 0.7, 0.04), _at(middle + side * step * 0.26, 2.35, 0.04), 0.05, 0.14, GOLD)
			_rod(_at(middle, 3.1, 0.04), _at(middle + side * step * 0.26, 2.35, 0.04), 0.05, 0.14, GOLD)
		_gem(_at(middle, 2.05, 0.0), 0.34)
	for side: float in [-1.0, 1.0]:
		_rod(_at(side * HALF, -0.4, 0.2), _at(side * HALF, TOP + 0.5, 0.2), 0.45, 1.0, IRON)


func _gem(at: Vector3, size: float) -> void:
	var inward: Vector3 = Vector3(at.x, 0.0, at.z).normalized()
	var form: Transform3D = Transform3D(Basis(inward.cross(Vector3.UP), inward, Vector3.UP).rotated(inward, PI * 0.25), at)
	_bar(form, Vector3(size, 0.16, size), GOLD)
	_bar(form, Vector3(size * 0.72, 0.24, size * 0.72), IRON)
	_bar(form, Vector3(size * 0.46, 0.32, size * 0.46), GEM)


## A tall leaf of iron: two rims that close in a point, a spine and veins of gold.
func _point(around: float, wide: float, height: float, thick: float) -> void:
	const STEPS: int = 30
	var degree: float = deg_to_rad(1.0) * AWAY
	var shape: Callable = func(share: float) -> float:
		var body: float = lerpf(1.0, 0.34, smoothstep(0.0, 0.42, share)) + 0.36 * exp(-pow((share - 0.66) / 0.13, 2.0))
		return body * (1.0 - smoothstep(0.66, 1.0, share)) * wide * 0.5
	var spot: Callable = func(share: float, side: float) -> Vector3:
		return _at(around + side * shape.call(share) / degree, TOP + share * height, 0.1 + share * share * height * 0.16)
	for i: int in STEPS:
		var a: float = float(i) / STEPS
		var b: float = float(i + 1) / STEPS
		for side: float in [-1.0, 1.0]:
			_rod(spot.call(a, side), spot.call(b, side), thick * lerpf(1.0, 0.45, a), thick * 1.5, _all)
			_rod(spot.call(a, side * 0.80), spot.call(b, side * 0.80), thick * 0.20, thick * 0.9, GOLD)
			if i % 5 == 2 and i < STEPS - 6:
				_rod(spot.call(a, side * 0.72), spot.call(a + 2.2 / STEPS, 0.0), thick * 0.20, thick * 0.7, GOLD)
		_rod(spot.call(a, 0.0), spot.call(b, 0.0), thick * lerpf(0.42, 0.25, a), thick * 1.1, IRON)
		# the leaf itself, beaten thin between the rims
		var outside: Vector3 = _at(around, 0.0).normalized() * thick * 0.15
		var inward: Vector3 = -outside.normalized()
		_tool.set_color(_all * Color(0.75, 1.0, 1.0, 1.0))
		_quad(spot.call(a, -1.0) + outside, spot.call(a, 1.0) + outside, spot.call(b, 1.0) + outside, spot.call(b, -1.0) + outside, inward)
		_quad(spot.call(a, -1.0) + outside * 2.0, spot.call(a, 1.0) + outside * 2.0, spot.call(b, 1.0) + outside * 2.0, spot.call(b, -1.0) + outside * 2.0, -inward)
	_gem(spot.call(0.66, 0.0), wide * 0.30)
	_gem(spot.call(0.05, 0.0), wide * 0.24)
	_rod(spot.call(0.97, 0.0), spot.call(1.06, 0.0), thick * 0.4, thick * 0.4, GOLD)
