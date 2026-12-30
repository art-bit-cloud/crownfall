class_name CastleMason
extends RefCounted
## Lays the castle of the open field: walls of laid stone, and every corner, arch, battlement and window frame with cut stones one by one.
## Places are in metres. A wall is seen from its front: `right` goes along it and `out` leaves it.
## The same work twice: `fine` for who is near, and with plain stones for the view from the hills.

const OUTSIDE: float = 0.03
const FORWARD: Array[int] = [0, 1, 2, 0, 2, 3]
const BACKWARD: Array[int] = [0, 2, 1, 0, 3, 2]

var fine: bool = true
var chance: RandomNumberGenerator = RandomNumberGenerator.new()
var _wall: SurfaceTool = SurfaceTool.new()
var _cut: SurfaceTool = SurfaceTool.new()
var _dark: SurfaceTool = SurfaceTool.new()


func _init(is_fine: bool) -> void:
	fine = is_fine
	chance.seed = 21
	for tool: SurfaceTool in [_wall, _cut, _dark]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)


## Everything laid so far, in one mesh of three materials.
func finish(stone: Material, hollow: Material) -> ArrayMesh:
	_wall.generate_tangents()
	_cut.generate_tangents()
	_wall.set_material(stone)
	_cut.set_material(stone)
	_dark.set_material(hollow)
	var mesh: ArrayMesh = _wall.commit()
	_cut.commit(mesh)
	_dark.commit(mesh)
	return mesh


func _quad(tool: SurfaceTool, points: Array[Vector3], uvs: Array[Vector2], out: Vector3, colors: Array[Color]) -> void:
	# Godot shows the side from which the corners turn as a clock does
	var is_front: bool = (points[1] - points[0]).cross(points[2] - points[0]).dot(out) > 0.0
	for i: int in (BACKWARD if is_front else FORWARD):
		tool.set_normal(out)
		tool.set_uv(uvs[i])
		tool.set_color(colors[i])
		tool.add_vertex(points[i])


## A piece of laid wall between two sides and two heights, measured on the wall. low and high: foot and top of the whole wall.
func _laid(at: Vector3, right: Vector3, out: Vector3, x0: float, x1: float, y0: float, y1: float, low: float, high: float, shift: float) -> void:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01:
		return
	var points: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var colors: Array[Color] = []
	for corner: Vector2 in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
		points.append(at + right * corner.x + Vector3.UP * corner.y)
		uvs.append(Vector2(corner.x + shift, -corner.y))
		colors.append(Color(1.0, clampf((corner.y - low) / (high - low), 0.0, 1.0), 0.0))
	_quad(_wall, points, uvs, out, colors)


## How high the pointed opening is at a distance from its middle.
static func arch_at(x: float, half: float, spring: float, apex: float) -> float:
	var rise: float = apex - spring
	var radius: float = (half * half + rise * rise) / (2.0 * half)
	return spring + sqrt(maxf(radius * radius - pow(absf(x) + radius - half, 2.0), 0.0))


## A wall from its foot to its top, with openings: {x, half, foot, spring, apex, deep, back}. back: closed by the dark, else one goes through.
func wall(at: Vector3, right: Vector3, wide: float, low: float, high: float, openings: Array[Dictionary] = []) -> void:
	var out: Vector3 = right.cross(Vector3.UP)
	var shift: float = chance.randf() * 20.0
	openings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.x < b.x)
	var from: float = 0.0
	for hole: Dictionary in openings:
		_laid(at, right, out, from, hole.x - hole.half, low, high, low, high, shift)
		_laid(at, right, out, hole.x - hole.half, hole.x + hole.half, low, hole.foot, low, high, shift)
		var steps: int = 12 if fine else 6
		var inside: Vector3 = -out * float(hole.deep)
		for i: int in steps:
			var x0: float = lerpf(-hole.half, hole.half, float(i) / steps)
			var x1: float = lerpf(-hole.half, hole.half, float(i + 1) / steps)
			var y0: float = arch_at(x0, hole.half, hole.spring, hole.apex)
			var y1: float = arch_at(x1, hole.half, hole.spring, hole.apex)
			var a: Vector3 = at + right * (hole.x + x0)
			var b: Vector3 = at + right * (hole.x + x1)
			var tone: float = clampf((hole.apex - low) / (high - low), 0.0, 1.0)
			_quad(_wall, [a + Vector3.UP * y0, b + Vector3.UP * y1, b + Vector3.UP * high, a + Vector3.UP * high],
				[Vector2(hole.x + x0 + shift, -y0), Vector2(hole.x + x1 + shift, -y1), Vector2(hole.x + x1 + shift, -high), Vector2(hole.x + x0 + shift, -high)], out,
				[Color(1, tone, 0), Color(1, tone, 0), Color(1, 1, 0), Color(1, 1, 0)])
			# the ceiling of the opening
			var down: Vector3 = (b - a + Vector3.UP * (y1 - y0)).normalized().cross(out)
			if down.y > 0.0:
				down = -down
			_quad(_wall, [a + Vector3.UP * y0, b + Vector3.UP * y1, b + Vector3.UP * y1 + inside, a + Vector3.UP * y0 + inside],
				[Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, hole.deep), Vector2(x0, hole.deep)], down, [Color(0.7, 0.5, 0), Color(0.7, 0.5, 0), Color(0.6, 0.5, 0), Color(0.6, 0.5, 0)])
			if hole.back:
				_quad(_dark, [a + inside + Vector3.UP * hole.foot, b + inside + Vector3.UP * hole.foot, b + inside + Vector3.UP * y1, a + inside + Vector3.UP * y0],
					[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], out, [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
		for side: float in [-1.0, 1.0]:
			var foot: Vector3 = at + right * (hole.x + side * hole.half) + Vector3.UP * hole.foot
			var tall: Vector3 = Vector3.UP * (hole.spring - hole.foot)
			_quad(_wall, [foot, foot + inside, foot + inside + tall, foot + tall],
				[Vector2(0, -hole.foot), Vector2(hole.deep, -hole.foot), Vector2(hole.deep, -hole.spring), Vector2(0, -hole.spring)], -right * side,
				[Color(0.85, 0.3, 0), Color(0.7, 0.3, 0), Color(0.7, 0.5, 0), Color(0.85, 0.5, 0)])
		if hole.foot > low + 0.05:
			var sill: Vector3 = at + right * (hole.x - hole.half) + Vector3.UP * hole.foot
			_quad(_wall, [sill, sill + right * hole.half * 2.0, sill + right * hole.half * 2.0 + inside, sill + inside],
				[Vector2(0, 0), Vector2(hole.half * 2.0, 0), Vector2(hole.half * 2.0, hole.deep), Vector2(0, hole.deep)], Vector3.UP, [Color(0.9, 0.6, 0), Color(0.9, 0.6, 0), Color(0.8, 0.6, 0), Color(0.8, 0.6, 0)])
		frame(at + right * float(hole.x), right, hole)
		from = hole.x + hole.half
	_laid(at, right, out, from, wide, low, high, low, high, shift)


## A closed slit in a wall that already has its opening: only the dark and its frame.
func blind_slit(at: Vector3, right: Vector3, foot: float) -> void:
	var out: Vector3 = right.cross(Vector3.UP)
	var hole: Dictionary = slit(0.0, foot)
	frame(at, right, hole)
	var corner: Vector3 = at - right * hole.half + Vector3.UP * foot + out * 0.015
	var up: Vector3 = Vector3.UP * (hole.apex - foot - 0.04)
	_quad(_dark, [corner, corner + right * hole.half * 2.0, corner + right * hole.half * 2.0 + up, corner + up], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], out, [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])


## The cut stones around an opening: jambs, arch, and in the wide windows a stone between two lights.
func frame(at: Vector3, right: Vector3, hole: Dictionary) -> void:
	var out: Vector3 = right.cross(Vector3.UP)
	var thick: float = hole.get("frame", 0.24)
	var tone: float = 0.6
	var y: float = hole.foot
	var is_long: bool = false
	while y < hole.spring - 0.05:
		var tall: float = minf(thick * 1.35, hole.spring - y)
		for side: float in [-1.0, 1.0]:
			var wide: float = thick * (1.55 if is_long else 1.0)
			stone(at + right * side * (hole.half + wide * 0.5 - 0.02) + Vector3.UP * (y + tall * 0.5) - out * 0.10, right, Vector3.UP, Vector3(wide, tall, 0.30 + thick * 0.2), tone)
		is_long = not is_long
		y += tall
	var many: int = maxi(roundi((hole.apex - hole.spring + hole.half) * 1.15 / (thick * 1.1)), 3) if fine else 3
	for side: float in [-1.0, 1.0]:
		var last: Vector2 = Vector2(side * hole.half, hole.spring)
		for i: int in many:
			var x: float = side * hole.half * (1.0 - _along(float(i + 1) / many))
			var now: Vector2 = Vector2(x, arch_at(x, hole.half, hole.spring, hole.apex))
			var way: Vector2 = (now - last).normalized()
			var away: Vector2 = Vector2(-way.y, way.x) * -side * -1.0
			if away.y < 0.0:
				away = -away
			var middle: Vector2 = (now + last) * 0.5 + away * (thick * 0.5 - 0.02)
			stone(at + right * middle.x + Vector3.UP * middle.y - out * 0.09, right * way.x + Vector3.UP * way.y, right * away.x + Vector3.UP * away.y, Vector3(now.distance_to(last) * 1.08, thick, 0.32 + thick * 0.2), tone)
			last = now
	if hole.foot > 0.5 and hole.half > 0.35:
		stone(at + Vector3.UP * (hole.foot - 0.09) + out * 0.02, right, Vector3.UP, Vector3(hole.half * 2.0 + thick * 2.4, 0.18, 0.42), tone)
		var post: float = hole.foot
		while post < hole.apex - 0.35:
			var tall: float = minf(0.8, hole.apex - 0.2 - post)
			stone(at + Vector3.UP * (post + tall * 0.5) - out * 0.20, right, Vector3.UP, Vector3(0.13, tall, 0.2), tone)
			post += tall
		stone(at + Vector3.UP * lerpf(hole.foot, hole.spring, 0.55) - out * 0.21, right, Vector3.UP, Vector3(hole.half * 2.0, 0.12, 0.16), tone)


## Steps of the same length along an arch: it is steep at its foot.
static func _along(share: float) -> float:
	return pow(share, 1.55) * 0.75 + share * 0.25


## One cut stone, by its middle: worn edges near, a plain box far.
func stone(middle: Vector3, right: Vector3, top: Vector3, size: Vector3, tone: float, slope: float = 1.0) -> void:
	var out: Vector3 = right.cross(top).normalized()
	var shade: float = chance.randf_range(0.82, 1.14)
	var paint: Color = Color(shade, tone, 1.0)
	var place: Vector2 = Vector2(chance.randf(), chance.randf_range(0.765, 0.84))
	var worn: float = minf(chance.randf_range(0.012, 0.030), minf(size.x, minf(size.y, size.z)) * 0.2) if fine else 0.0
	if fine:
		middle += out * chance.randf_range(-0.008, 0.012)
	var axes: Array[Vector3] = [right.normalized(), top.normalized(), out]
	var half: Vector3 = size * 0.5
	# corner k of the box moved in along the axes that are not the one of the face
	var corner: Callable = func(sign_of: Vector3, face: int) -> Vector3:
		var spot: Vector3 = Vector3.ZERO
		var narrow: float = slope if sign_of.y > 0.0 else 1.0
		for axis: int in 3:
			var reach: float = half[axis] * (narrow if axis != 1 else 1.0)
			spot += axes[axis] * sign_of[axis] * (reach - (0.0 if axis == face else worn))
		return middle + spot
	for face: int in 3:
		var u: int = (face + 1) % 3
		var v: int = (face + 2) % 3
		for side: float in [-1.0, 1.0]:
			if not fine and face == 1 and side < 0.0:
				continue
			var points: Array[Vector3] = []
			var uvs: Array[Vector2] = []
			for turn: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var sign_of: Vector3 = Vector3.ZERO
				sign_of[face] = side
				sign_of[u] = turn.x
				sign_of[v] = turn.y
				points.append(corner.call(sign_of, face))
				uvs.append(place + _on_image(turn, half, u, v))
			var normal: Vector3 = (points[1] - points[0]).cross(points[2] - points[0]).normalized()
			_quad(_cut, points, uvs, normal if normal.dot(axes[face] * side) > 0.0 else -normal, [paint, paint, paint, paint])
	if worn <= 0.0:
		return
	# the twelve worn edges
	for along: int in 3:
		var a: int = (along + 1) % 3
		var b: int = (along + 2) % 3
		for turn: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var low: Vector3 = Vector3.ZERO
			low[a] = turn.x
			low[b] = turn.y
			var high: Vector3 = low
			low[along] = -1.0
			high[along] = 1.0
			var points: Array[Vector3] = [corner.call(low, a), corner.call(high, a), corner.call(high, b), corner.call(low, b)]
			var edge: Vector3 = (axes[a] * turn.x + axes[b] * turn.y).normalized()
			var long: float = half[along] * 2.0
			var light: Color = Color(shade * 1.12, tone, 1.0)
			_quad(_cut, points, [place, place + Vector2(long * 0.2, 0), place + Vector2(long * 0.2, 0.01), place + Vector2(0, 0.01)], edge, [light, light, light, light])


## The plain band of the image is wide and low: stones lie along it.
func _on_image(turn: Vector2, half: Vector3, u: int, v: int) -> Vector2:
	var across: float = half[u] * turn.x
	var up: float = half[v] * turn.y
	if half[u] < half[v]:
		return Vector2(up, across) * 0.20
	return Vector2(across, up) * 0.20


## Long and short stones up a corner. a and b leave the corner along its two walls.
func quoins(at: Vector3, a: Vector3, b: Vector3, low: float, high: float, tall: float = 0.42) -> void:
	var y: float = low
	var turn: bool = false
	while y < high - 0.05:
		var now: float = minf(tall * chance.randf_range(0.88, 1.12), high - y)
		var long: float = chance.randf_range(0.66, 0.86)
		var short: float = chance.randf_range(0.36, 0.46)
		var one: float = long if turn else short
		var two: float = short if turn else long
		stone(at + a * (one * 0.5 - OUTSIDE) + b * (two * 0.5 - OUTSIDE) + Vector3.UP * (y + now * 0.5), a, Vector3.UP, Vector3(one, now - 0.012, two), clampf((y - low) / (high - low) + 0.12, 0.0, 1.0))
		turn = not turn
		y += now


## A row of long stones that stands out of a wall.
func course(at: Vector3, right: Vector3, wide: float, y: float, size: Vector2, tone: float = 0.6) -> void:
	var out: Vector3 = right.cross(Vector3.UP)
	var many: int = maxi(roundi(wide / 1.05), 1) if fine else 1
	for i: int in many:
		stone(at + right * wide * (i + 0.5) / many + Vector3.UP * y + out * (size.x * 0.5 - 0.1), right, Vector3.UP, Vector3(wide / many - 0.012, size.y, size.x + 0.2), tone)


## Corbels, a parapet that they carry and its battlements. broken: how much of it fell.
func battlements(at: Vector3, right: Vector3, wide: float, y: float, reach: float, broken: float) -> void:
	var out: Vector3 = right.cross(Vector3.UP)
	if reach > 0.1:
		var many: int = maxi(roundi(wide / 0.78), 2)
		for i: int in many + 1:
			var foot: Vector3 = at + right * wide * i / many
			for step: int in (3 if fine else 1):
				var share: float = (step + 1) / 3.0 if fine else 0.8
				stone(foot + Vector3.UP * (y - 0.75 + step * 0.25 if fine else y - 0.45) + out * (reach * share * 0.5 - 0.08), right, Vector3.UP, Vector3(0.27, 0.25 if fine else 0.75, reach * share + 0.16), 0.8)
	var start: Vector3 = at + out * reach - right * reach
	var long: float = wide + reach * 2.0
	course(start, right, long, y + 0.1, Vector2(0.09, 0.22), 0.85)
	# the parapet: what is behind the teeth and the teeth
	_box(start, right, long, y + 0.2, y + 0.95, 0.42)
	var teeth: int = maxi(roundi(long / 1.75), 2)
	var step_long: float = long / (teeth - 0.42)
	for i: int in teeth:
		var from: float = i * step_long
		var tooth: float = step_long * 0.58
		var is_broken: bool = chance.randf() < broken
		var tall: float = chance.randf_range(0.1, 0.45) if is_broken else 0.95
		_box(start + right * from, right, tooth, y + 0.95, y + 0.95 + tall, 0.42)
		if not is_broken:
			stone(start + right * (from + tooth * 0.5) + Vector3.UP * (y + 2.0) - out * 0.21, right, Vector3.UP, Vector3(tooth + 0.12, 0.2, 0.56), 0.9, 0.86)
		elif fine:
			for k: int in 3:
				stone(start + right * (from + tooth * chance.randf_range(0.1, 0.9)) + Vector3.UP * (y + 0.98 + tall) - out * chance.randf_range(0.1, 0.32), right.rotated(Vector3.UP, chance.randf_range(-0.5, 0.5)), Vector3.UP, Vector3(0.36, 0.2, 0.3), 0.9)
		if i < teeth - 1:
			stone(start + right * (from + tooth + step_long * 0.21) + Vector3.UP * (y + 1.0) - out * 0.21, right, Vector3.UP, Vector3(step_long * 0.42, 0.12, 0.5), 0.9)


## A thin wall with both faces, its ends and its top.
func _box(at: Vector3, right: Vector3, wide: float, low: float, high: float, deep: float) -> void:
	var out: Vector3 = right.cross(Vector3.UP)
	_laid(at, right, out, 0.0, wide, low, high, low - 6.0, high + 0.5, at.x + at.z)
	_laid(at - out * deep + right * wide, -right, -out, 0.0, wide, low, high, low - 6.0, high + 0.5, at.x)
	_laid(at - out * deep, out, -right, 0.0, deep, low, high, low - 6.0, high + 0.5, at.z)
	_laid(at + right * wide, -out, right, 0.0, deep, low, high, low - 6.0, high + 0.5, at.z)
	lid(at + Vector3.UP * high, right, wide, deep)


func lid(at: Vector3, right: Vector3, wide: float, deep: float) -> void:
	var out: Vector3 = right.cross(Vector3.UP)
	_quad(_wall, [at, at + right * wide, at + right * wide - out * deep, at - out * deep],
		[Vector2(0, 0), Vector2(wide, 0), Vector2(wide, deep), Vector2(0, deep)], Vector3.UP, [Color(0.9, 0.8, 0), Color(0.9, 0.8, 0), Color(0.9, 0.8, 0), Color(0.9, 0.8, 0)])
	# seen from the ground, between the corbels
	at += Vector3.DOWN * 0.02
	_quad(_wall, [at, at + right * wide, at + right * wide - out * deep, at - out * deep],
		[Vector2(0, 0), Vector2(wide, 0), Vector2(wide, deep), Vector2(0, deep)], Vector3.DOWN, [Color(0.5, 0.8, 0), Color(0.5, 0.8, 0), Color(0.5, 0.8, 0), Color(0.5, 0.8, 0)])


## A square tower by the middle of its foot. openings: for each of its sides (south, east, north, west), as in wall().
func tower(middle: Vector3, wide: float, deep: float, low: float, high: float, reach: float, broken: float, openings: Array = [[], [], [], []], points: float = 0.0) -> void:
	for turn: int in 4:
		var right: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, turn * PI * 0.5)
		var out: Vector3 = right.cross(Vector3.UP)
		var long: float = wide if turn % 2 == 0 else deep
		var away: float = (deep if turn % 2 == 0 else wide) * 0.5
		var at: Vector3 = Vector3(middle.x, 0.0, middle.z) + out * away - right * long * 0.5
		var holes: Array[Dictionary] = []
		holes.assign(openings[turn])
		wall(at, right, long, low, high, holes)
		quoins(at, right, -out, 1.0, high)
		# a foot that leans on the ground
		_slope(at, right, long, low, 0.55, 1.35, 0.32)
		course(at - right * 0.05, right, long + 0.1, high * 0.56, Vector2(0.10, 0.16))
		battlements(at, right, long, high, reach, broken)
	lid(Vector3(middle.x - wide * 0.5 - reach, high + 0.16, middle.z + deep * 0.5 + reach), Vector3.RIGHT, wide + reach * 2.0, deep + reach * 2.0)
	if points > 0.0:
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var foot: Vector3 = Vector3(middle.x + corner.x * (wide * 0.5 + reach - 0.25), high + 0.2, middle.z + corner.y * (deep * 0.5 + reach - 0.25))
			for k: int in 4:
				stone(foot + Vector3.UP * points * (0.1 + k * 0.2) * 0.62, Vector3.RIGHT, Vector3.UP, Vector3(points * 0.36, points * 0.124, points * 0.36), 0.9)
			stone(foot + Vector3.UP * points * 0.52, Vector3.RIGHT, Vector3.UP, Vector3(points * 0.46, points * 0.05, points * 0.46), 0.9)
			stone(foot + Vector3.UP * points * 0.80, Vector3.RIGHT, Vector3.UP, Vector3(points * 0.38, points * 0.52, points * 0.38), 0.9, 0.08)


## The leaning foot of a wall: straight up to one height, and then back to the wall.
func _slope(at: Vector3, right: Vector3, wide: float, low: float, straight: float, high: float, reach: float) -> void:
	var out: Vector3 = right.cross(Vector3.UP)
	var start: Vector3 = at + out * reach - right * reach
	_laid(start, right, out, 0.0, wide + reach * 2.0, low, straight, low, high * 8.0, at.x)
	var many: int = maxi(roundi((wide + reach * 2.0) / 0.95), 1) if fine else 1
	var up: Vector3 = (Vector3.UP * (high - straight) - out * reach).normalized()
	var tall: float = Vector2(high - straight, reach).length()
	for i: int in many:
		stone(start + right * (wide + reach * 2.0) * (i + 0.5) / many + Vector3.UP * (straight + high) * 0.5 - out * (reach * 0.5 + 0.13), right, up, Vector3((wide + reach * 2.0) / many - 0.012, tall + 0.04, 0.3), 0.1)


## A straight wall between two towers, with a walk on the top.
func curtain(from: Vector3, to: Vector3, low: float, high: float, deep: float, broken: float, slits: int) -> void:
	var right: Vector3 = (to - from).normalized()
	var out: Vector3 = right.cross(Vector3.UP)
	var long: float = from.distance_to(to)
	var holes: Array[Dictionary] = []
	for i: int in slits:
		holes.append(slit(long * (i + 0.5) / slits, high * 0.52))
	wall(from, right, long, low, high, holes)
	wall(to - out * deep, -right, long, low, high)
	_slope(from, right, long, low, 0.55, 1.35, 0.32)
	course(from, right, long, high - 1.25, Vector2(0.10, 0.16))
	lid(from + Vector3.UP * (high + 0.16) + out * 0.34, right, long, deep + 0.34)
	battlements(from, right, long, high, 0.34, broken)


static func slit(x: float, foot: float) -> Dictionary:
	return {"x": x, "half": 0.11, "foot": foot, "spring": foot + 1.35, "apex": foot + 1.5, "deep": 0.45, "back": true, "frame": 0.2}


static func window(x: float, half: float, foot: float, tall: float) -> Dictionary:
	return {"x": x, "half": half, "foot": foot, "spring": foot + tall - half * 1.5, "apex": foot + tall, "deep": 0.55, "back": true, "frame": 0.24}


## A stone that leans on the wall of the hall, in three steps.
func buttress(at: Vector3, right: Vector3, low: float, high: float) -> void:
	var out: Vector3 = right.cross(Vector3.UP)
	var y: float = low
	for step: int in 3:
		var top: float = lerpf(1.6, high, step / 2.0)
		var deep: float = [1.25, 0.95, 0.62][step]
		_box(at - right * 0.42 + out * deep, right, 0.84, y, top, deep)
		stone(at + out * (deep - 0.2) + Vector3.UP * (top + 0.1), right, (Vector3.UP - out * 0.7).normalized(), Vector3(0.94, 0.62, 0.22), 0.7)
		y = top
