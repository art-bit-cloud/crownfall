class_name CapeCloth
extends SkeletonModifier3D
## Moves the grid of "cape_column_row" bones as a piece of cloth. The first row is fixed to the shoulders.

const COLUMNS: int = 5
const ROWS: int = 7
const STEP: float = 1.0 / 90.0
const PASSES: int = 4
const GRAVITY: Vector3 = Vector3(0, -15.0, 0)
## How much the air holds the cloth: this makes it fly while running.
const AIR: float = 1.9
## Speed up is held more than speed to the sides: the cloth never flies over the head.
const RISE: float = 1.2
## How far under the shoulders each row stays, as a share of its length.
const HANG: float = 0.3
const BLADE_RADIUS: float = 0.09
const TELEPORT: float = 2.0
## From bone, to bone, radius. Keeps the cloth out of the body.
const BODY: Array[Array] = [[&"hips", &"head", 0.215], [&"leg_r", &"shin_r", 0.15], [&"leg_l", &"shin_l", 0.15], [&"shin_r", &"foot_r", 0.17], [&"shin_l", &"foot_l", 0.17]]

var _bones: PackedInt32Array = PackedInt32Array()
var _rest: PackedVector3Array = PackedVector3Array()
var _points: PackedVector3Array = PackedVector3Array()
var _speeds: PackedVector3Array = PackedVector3Array()
var _links: Array[PackedInt32Array] = []
var _lengths: PackedFloat32Array = PackedFloat32Array()
var _body: Array[PackedInt32Array] = []
var _spine: int = -1
## The sword on the back, in model space. Both ends together mean that there is none.
var _blade_from: Vector3 = Vector3.ZERO
var _blade_to: Vector3 = Vector3.ZERO
var _left: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	var skeleton: Skeleton3D = get_skeleton()
	_spine = skeleton.find_bone(&"spine")
	for column: int in COLUMNS:
		for row: int in ROWS:
			var bone: int = skeleton.find_bone("cape_%d_%d" % [column, row])
			_bones.append(bone)
			_rest.append(skeleton.get_bone_global_rest(bone).origin)
	for column: int in COLUMNS:
		for row: int in ROWS:
			var here: int = column * ROWS + row
			if row + 1 < ROWS:
				_link(here, here + 1)
			if column + 1 < COLUMNS and row > 0:
				_link(here, here + ROWS)
				# diagonal, so that the cloth does not shear like a net
				_link(here - 1, here + ROWS)
			# two rows apart, so that it does not fold like paper
			if row + 2 < ROWS:
				_link(here, here + 2)
	for part: Array in BODY:
		_body.append(PackedInt32Array([skeleton.find_bone(part[0]), skeleton.find_bone(part[1])]))


func set_blade(from: Vector3, to: Vector3) -> void:
	_blade_from = from
	_blade_to = to


func _link(a: int, b: int) -> void:
	_links.append(PackedInt32Array([a, b]))
	_lengths.append(_rest[a].distance_to(_rest[b]))


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	var world: Transform3D = skeleton.get_global_transform_interpolated()
	var shoulders: Transform3D = world * skeleton.get_bone_global_pose(_spine) * skeleton.get_bone_global_rest(_spine).affine_inverse()
	if _points.is_empty() or _points[0].distance_to(shoulders * _rest[0]) > TELEPORT:
		_points.clear()
		for point: Vector3 in _rest:
			_points.append(shoulders * point)
		_speeds.resize(_points.size())
		_speeds.fill(Vector3.ZERO)
	if not HitStop.is_active():
		_left = minf(_left + delta, STEP * 6.0)
	var steps: int = floori(_left / STEP)
	_left -= steps * STEP
	var from: PackedVector3Array = PackedVector3Array()
	var to: PackedVector3Array = PackedVector3Array()
	for part: PackedInt32Array in _body:
		from.append(world * skeleton.get_bone_global_pose(part[0]).origin)
		to.append(world * skeleton.get_bone_global_pose(part[1]).origin)
	var radii: PackedFloat32Array = PackedFloat32Array()
	for part: Array in BODY:
		radii.append(part[2])
	if not _blade_from.is_equal_approx(_blade_to):
		from.append(shoulders * _blade_from)
		to.append(shoulders * _blade_to)
		radii.append(BLADE_RADIUS)
	var starts: PackedVector3Array = _points.duplicate()
	for step: int in steps:
		var share: float = float(step + 1) / steps
		for column: int in COLUMNS:
			var top: int = column * ROWS
			_points[top] = starts[top].lerp(shoulders * _rest[top], share)
		_step(from, to, radii, world.origin.y + 0.03)
	# between two steps the first row still follows the body
	for column: int in COLUMNS:
		_points[column * ROWS] = shoulders * _rest[column * ROWS]
	_apply(skeleton, world.affine_inverse())


func _step(from: PackedVector3Array, to: PackedVector3Array, radii: PackedFloat32Array, floor_height: float) -> void:
	_time += STEP
	var before: PackedVector3Array = _points.duplicate()
	for i: int in _points.size():
		var row: int = i % ROWS
		if row == 0:
			continue
		var wave: float = _time * 2.3 + (i / ROWS) * 0.9 - row * 0.7
		var wind: Vector3 = Vector3(sin(_time * 0.7) * 0.5 + sin(wave) * 0.35, 0.0, cos(wave * 1.3) * 0.45)
		var speed: Vector3 = _speeds[i]
		speed += (GRAVITY - (speed - wind) * AIR) * STEP
		speed.y = minf(speed.y, RISE)
		_points[i] += speed * STEP
	for attempt: int in PASSES:
		for i: int in _links.size():
			var a: int = _links[i][0]
			var b: int = _links[i][1]
			var gap: Vector3 = _points[b] - _points[a]
			var length: float = gap.length()
			if length < 0.0001:
				continue
			var fix: Vector3 = gap * ((length - _lengths[i]) / length)
			if a % ROWS == 0:
				if b % ROWS != 0:
					_points[b] -= fix
			elif b % ROWS == 0:
				_points[a] += fix
			else:
				_points[a] += fix * 0.5
				_points[b] -= fix * 0.5
		for i: int in _points.size():
			if i % ROWS == 0:
				continue
			for part: int in from.size():
				var radius: float = radii[part]
				var near: Vector3 = Geometry3D.get_closest_point_to_segment(_points[i], from[part], to[part])
				var out: Vector3 = _points[i] - near
				if out.length_squared() < radius * radius:
					_points[i] = near + out.normalized() * radius
			var top: int = i - i % ROWS
			var highest: float = _points[top].y - (_rest[top].y - _rest[i].y) * HANG
			_points[i].y = maxf(minf(_points[i].y, highest), floor_height)
	for i: int in _points.size():
		_speeds[i] = ((_points[i] - before[i]) / STEP).limit_length(16.0)


func _apply(skeleton: Skeleton3D, to_model: Transform3D) -> void:
	var places: PackedVector3Array = to_model * _points
	for column: int in COLUMNS:
		var left: int = maxi(column - 1, 0) * ROWS
		var right: int = mini(column + 1, COLUMNS - 1) * ROWS
		for row: int in ROWS - 1:
			var i: int = column * ROWS + row
			var now: Basis = _frame(places[i + 1] - places[i], places[right + row] - places[left + row])
			var rest: Basis = _frame(_rest[i + 1] - _rest[i], _rest[right + row] - _rest[left + row])
			var turn: Basis = now * rest.transposed()
			skeleton.set_bone_global_pose(_bones[i], Transform3D(turn * skeleton.get_bone_global_rest(_bones[i]).basis, places[i]))


func _frame(down: Vector3, side: Vector3) -> Basis:
	var y: Vector3 = down.normalized()
	var z: Vector3 = side.cross(y).normalized()
	return Basis(y.cross(z), y, z)
