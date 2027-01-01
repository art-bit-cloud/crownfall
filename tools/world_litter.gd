extends RefCounted
## The small things on the ground of the open world, as little patches of about a metre: pebbles, stones half sunk, dry leaves and twigs.
## Made here with few triangles; the colour is in the vertices (alpha: how much moss). Used by tools/build_world.gd.


static func mesh(kind: String, paint: Material) -> ArrayMesh:
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = kind.hash()
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"pebbles":
			for i: int in 11:
				var size: float = lerpf(0.014, 0.060, pow(chance.randf(), 2.8))
				_stone(tool, chance, _around(chance, 0.62), size, 5, 0.15)
		"stones":
			_stone(tool, chance, Vector2.ZERO, 0.15, 7, 0.9)
			for i: int in 3:
				_stone(tool, chance, _around(chance, 0.45), chance.randf_range(0.05, 0.10), 6, 0.7)
		"leaves":
			for i: int in 20:
				_leaf(tool, chance, _around(chance, 0.75))
		"twigs":
			for i: int in 4:
				_twig(tool, chance, _around(chance, 0.4))
	tool.set_material(paint)
	return tool.commit()


static func _around(chance: RandomNumberGenerator, reach: float) -> Vector2:
	return Vector2.from_angle(chance.randf() * TAU) * reach * sqrt(chance.randf())


## A worn stone: two rings and a top, half in the ground.
static func _stone(tool: SurfaceTool, chance: RandomNumberGenerator, at: Vector2, size: float, sides: int, moss: float) -> void:
	var grey: float = lerpf(0.045, 0.135, pow(chance.randf(), 1.4))
	var warm: float = chance.randf()
	var color: Color = Color(grey * lerpf(1.0, 1.22, warm), grey, grey * lerpf(0.98, 0.72, warm), moss * chance.randf_range(0.3, 1.0))
	var long: Vector2 = Vector2(1.0, chance.randf_range(0.6, 0.95)).rotated(0.0)
	var turn: float = chance.randf() * TAU
	var tall: float = size * chance.randf_range(0.30, 0.56)
	var rings: Array[PackedVector3Array] = []
	for ring: Vector2 in [Vector2(1.06, -0.5), Vector2(0.92, 0.42), Vector2(0.58, 0.86)]:
		var points: PackedVector3Array = []
		for k: int in sides:
			var off: Vector2 = (Vector2.from_angle(TAU * k / sides) * ring.x * size * chance.randf_range(0.84, 1.12) * long).rotated(turn)
			points.append(Vector3(at.x + off.x, tall * ring.y * chance.randf_range(0.85, 1.1), at.y + off.y))
		rings.append(points)
	var top: Vector3 = Vector3(at.x, tall, at.y)
	var middle: Vector3 = Vector3(at.x, tall * 0.1, at.y)
	for k: int in sides:
		var n: int = (k + 1) % sides
		for r: int in 2:
			_face(tool, color, middle, [rings[r][k], rings[r][n], rings[r + 1][n]])
			_face(tool, color, middle, [rings[r][k], rings[r + 1][n], rings[r + 1][k]])
		_face(tool, color, middle, [rings[2][k], rings[2][n], top])


## Rounded light: half of the face and half of the way out of the stone.
static func _face(tool: SurfaceTool, color: Color, middle: Vector3, corners: Array[Vector3]) -> void:
	var flat: Vector3 = (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	if flat.dot((corners[0] + corners[1] + corners[2]) / 3.0 - middle) < 0.0:
		corners.reverse()
		flat = -flat
	for corner: Vector3 in corners:
		# darker where it goes into the ground
		var lit: float = clampf(0.55 + corner.y / maxf(middle.y * 10.0, 0.001) * 0.6, 0.35, 1.0)
		tool.set_color(Color(color.r * lit, color.g * lit, color.b * lit, color.a))
		tool.set_normal((flat + (corner - middle).normalized()).normalized())
		tool.add_vertex(corner)


## Two halves that bend along the vein.
static func _leaf(tool: SurfaceTool, chance: RandomNumberGenerator, at: Vector2) -> void:
	const DRY: Array[Color] = [Color(0.150, 0.070, 0.026, 0.0), Color(0.205, 0.105, 0.034, 0.0), Color(0.115, 0.062, 0.030, 0.0), Color(0.225, 0.150, 0.050, 0.0), Color(0.082, 0.050, 0.028, 0.0)]
	var color: Color = DRY[chance.randi() % DRY.size()]
	var long: float = chance.randf_range(0.030, 0.052)
	var wide: float = long * chance.randf_range(0.42, 0.62)
	var place: Transform3D = Transform3D(Basis(Vector3.UP, chance.randf() * TAU) * Basis(Vector3.RIGHT, chance.randf_range(-0.45, 0.45)) * Basis(Vector3.BACK, chance.randf_range(-0.35, 0.35)), Vector3(at.x, chance.randf_range(0.012, 0.03), at.y))
	var lift: float = wide * chance.randf_range(0.15, 0.7)
	var tail: Vector3 = Vector3(-long, 0, 0)
	var tip: Vector3 = Vector3(long, lift * 0.6, 0)
	for side: float in [1.0, -1.0]:
		var a: Vector3 = Vector3(-long * 0.25, lift, wide * side)
		var b: Vector3 = Vector3(long * 0.45, lift, wide * 0.72 * side)
		var normal: Vector3 = (place.basis * Vector3(0, wide, -lift * side)).normalized()
		for corner: Vector3 in ([tail, a, b, tail, b, tip] if side < 0.0 else [tail, b, a, tail, tip, b]):
			tool.set_color(color)
			tool.set_normal(normal)
			tool.add_vertex(place * corner)


## A crooked stick with three sides, and sometimes a fork.
static func _twig(tool: SurfaceTool, chance: RandomNumberGenerator, at: Vector2) -> void:
	var brown: float = chance.randf_range(0.040, 0.085)
	var color: Color = Color(brown * 1.25, brown, brown * 0.74, 0.25)
	var way: Vector2 = Vector2.from_angle(chance.randf() * TAU)
	var spots: PackedVector3Array = [Vector3(at.x, 0.012, at.y)]
	var part: float = chance.randf_range(0.10, 0.19)
	for i: int in 3:
		way = way.rotated(chance.randf_range(-0.4, 0.4))
		spots.append(spots[-1] + Vector3(way.x * part, chance.randf_range(-0.006, 0.022), way.y * part))
	var thick: float = chance.randf_range(0.007, 0.014)
	for i: int in 3:
		_stick(tool, color, spots[i], spots[i + 1], thick * (1.0 - i * 0.25), thick * (0.75 - i * 0.25) + 0.001)
	if chance.randf() < 0.7:
		var fork: Vector2 = way.rotated(chance.randf_range(0.5, 0.9) * (1.0 if chance.randf() < 0.5 else -1.0)) * part
		_stick(tool, color, spots[2], spots[2] + Vector3(fork.x, 0.015, fork.y), thick * 0.5, 0.001)


static func _stick(tool: SurfaceTool, color: Color, a: Vector3, b: Vector3, from: float, to: float) -> void:
	var along: Vector3 = (b - a).normalized()
	var side: Vector3 = along.cross(Vector3.UP).normalized()
	var up: Vector3 = side.cross(along)
	for k: int in 3:
		var one: Vector3 = side * cos(TAU * k / 3.0 + 0.5) + up * sin(TAU * k / 3.0 + 0.5)
		var two: Vector3 = side * cos(TAU * (k + 1) / 3.0 + 0.5) + up * sin(TAU * (k + 1) / 3.0 + 0.5)
		for corner: Array in [[a + one * from, one], [b + one * to, one], [b + two * to, two], [a + one * from, one], [b + two * to, two], [a + two * from, two]]:
			tool.set_color(color)
			tool.set_normal(corner[1])
			tool.add_vertex(corner[0])
