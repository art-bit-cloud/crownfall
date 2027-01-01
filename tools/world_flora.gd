extends RefCounted
## The plants of the open world: their shapes and where each one grows. Used by tools/build_world.gd.
## A shape has two versions in one mesh: the fine one, and one with few and wide leaves that Godot takes by itself when it is far.

const PICTURE: String = "res://assets/textures/map/flora.png"
## The pictures of flora.png, a little inside of their edges, so that none takes a line of its neighbour.
const SPRUCE: Rect2 = Rect2(0.004, 0.006, 0.325, 0.488)
const PINE: Rect2 = Rect2(0.337, 0.006, 0.325, 0.40)
const FROND: Rect2 = Rect2(0.671, 0.006, 0.325, 0.488)
const TWIG: Rect2 = Rect2(0.004, 0.510, 0.325, 0.484)
const REED: Rect2 = Rect2(0.337, 0.510, 0.325, 0.484)
const SPRIG: Rect2 = Rect2(0.671, 0.510, 0.325, 0.484)
## In metres: with this the light version comes in at about 30 m, in a picture 1920 wide.
const LOD: float = 0.031
const BARK: Color = Color(0.40, 0.33, 0.27, 0.35)
const RUST: Color = Color(0.62, 0.38, 0.22, 0.05)
const BONE: Color = Color(0.62, 0.58, 0.52, 0.12)

enum Sort { SPRUCE, OLD_SPRUCE, FIR, PINE, BENT_PINE, YOUNG, ROCK_PINE, DEAD, BROKEN }
const NAMES: Array[String] = ["spruce", "old_spruce", "fir", "pine", "bent_pine", "young", "rock_pine", "dead", "broken"]
## The trunk of each one at the ground, in metres.
const TRUNKS: Array[float] = [0.30, 0.36, 0.20, 0.30, 0.29, 0.08, 0.24, 0.27, 0.36]


## One version of a shape: wood and leaves apart.
class Draft:
	var wood: Array = _empty()
	var leaves: Array = _empty()

	static func _empty() -> Array:
		return [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array(), PackedInt32Array()]

	static func _corner(into: Array, at: Vector3, normal: Vector3, color: Color, uv: Vector2) -> void:
		into[0].append(at)
		into[1].append(normal)
		into[2].append(color)
		into[3].append(uv)

	## A tube along a line. The alpha of the colour is how much moss it carries.
	func tube(line: PackedVector3Array, radii: PackedFloat32Array, sides: int, first: Color, last: Color, lumps: float = 0.0) -> void:
		var side: Vector3 = Vector3.ZERO
		var run: float = 0.0
		var from: int = wood[0].size()
		for k: int in line.size():
			var along: Vector3 = (line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]).normalized()
			if k == 0:
				side = along.cross(Vector3.FORWARD if absf(along.z) < 0.9 else Vector3.RIGHT).normalized()
			side = (side - along * side.dot(along)).normalized()
			var other: Vector3 = along.cross(side)
			run += line[k].distance_to(line[k - 1]) if k > 0 else 0.0
			var share: float = float(k) / (line.size() - 1)
			for i: int in sides + 1:
				var turn: float = TAU * (i % sides) / sides
				var way: Vector3 = side * cos(turn) + other * sin(turn)
				_corner(wood, line[k] + way * radii[k] * (1.0 + lumps * sin(turn * 3.0 + k * 0.9)), way, first.lerp(last, share), Vector2(float(i) / sides * maxf(1.0, roundf(TAU * radii[0] / 0.8)), run / 1.3))
		for k: int in line.size() - 1:
			for i: int in sides:
				var a: int = from + k * (sides + 1) + i
				var b: int = a + sides + 1
				wood[4].append_array(PackedInt32Array([a, a + 1, b + 1, a, b + 1, b]))

	## A bough: a card folded along its middle, that droops. heart: the middle of the crown, from which the light is taken.
	func bough(foot: Vector3, out: Vector3, long: float, wide: float, drop: float, picture: Rect2, color: Color, heart: Vector3, parts: int, fold: float = 0.35, roll: float = 0.0) -> void:
		var side: Vector3 = out.cross(Vector3.UP)
		side = (side.normalized() if side.length() > 0.05 else Vector3.RIGHT).rotated(out.normalized(), roll)
		var from: int = leaves[0].size()
		for k: int in parts + 1:
			var t: float = float(k) / parts
			var middle: Vector3 = foot + out * long * t + Vector3.DOWN * drop * long * t * t
			for c: int in [-1, 0, 1]:
				var at: Vector3 = middle + side * wide * c + Vector3.DOWN * wide * fold * absf(c)
				var normal: Vector3 = ((at - heart).normalized() + Vector3.UP * 0.55).normalized()
				# inside the crown it is dark
				_corner(leaves, at, normal, color * lerpf(0.52, 1.12, t), Vector2(picture.position.x + picture.size.x * (0.5 + c * 0.5), picture.end.y - picture.size.y * t))
		for k: int in parts:
			for c: int in 2:
				var a: int = from + k * 3 + c
				leaves[4].append_array(PackedInt32Array([a, a + 1, a + 4, a, a + 4, a + 3]))

	## Two or three upright cards that cross.
	func cross_cards(foot: Vector3, size: Vector2, count: int, picture: Rect2, color: Color, turn: float) -> void:
		for i: int in count:
			var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, turn + PI * i / count)
			var from: int = leaves[0].size()
			for corner: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
				_corner(leaves, foot + side * corner.x * size.x * 0.5 + Vector3.UP * corner.y * size.y, (Vector3.UP + side * corner.x * 0.5).normalized(), color * lerpf(0.55, 1.05, corner.y),
						Vector2(picture.position.x + picture.size.x * (corner.x * 0.5 + 0.5), picture.end.y - picture.size.y * corner.y))
			leaves[4].append_array(PackedInt32Array([from, from + 1, from + 2, from, from + 2, from + 3]))


## Both versions in one mesh.
static func _joined(fine: Draft, light: Draft, bark: Material, leaf: Material) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	for part: Array in [[fine.wood, light.wood, bark], [fine.leaves, light.leaves, leaf]]:
		if part[0][0].is_empty():
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		var count: int = part[0][0].size()
		var far: PackedInt32Array = []
		for i: int in part[1][4]:
			far.append(i + count)
		arrays[Mesh.ARRAY_VERTEX] = part[0][0] + part[1][0]
		arrays[Mesh.ARRAY_NORMAL] = part[0][1] + part[1][1]
		var tangents: PackedFloat32Array = []
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			var way: Vector3 = Vector3.UP.cross(normal)
			way = way.normalized() if way.length() > 0.05 else Vector3.RIGHT
			tangents.append_array(PackedFloat32Array([way.x, way.y, way.z, 1.0]))
		arrays[Mesh.ARRAY_TANGENT] = tangents
		arrays[Mesh.ARRAY_COLOR] = part[0][2] + part[1][2]
		arrays[Mesh.ARRAY_TEX_UV] = part[0][3] + part[1][3]
		arrays[Mesh.ARRAY_INDEX] = part[0][4]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {} if far.is_empty() else {LOD: far})
		mesh.surface_set_material(mesh.get_surface_count() - 1, part[2])
	return mesh


static func _wander(chance: RandomNumberGenerator, from: Vector3, way: Vector3, long: float, steps: int, bend: float, lift: float) -> PackedVector3Array:
	var line: PackedVector3Array = [from]
	var at: Vector3 = from
	var go: Vector3 = way.normalized()
	for k: int in steps:
		go = (go + Vector3(chance.randfn(0.0, bend), chance.randfn(0.0, bend) + lift, chance.randfn(0.0, bend))).normalized()
		at += go * long / steps
		line.append(at)
	return line


static func _thinner(first: float, last: float, count: int, foot: float = 1.0) -> PackedFloat32Array:
	var radii: PackedFloat32Array = []
	for k: int in count:
		radii.append(lerpf(first, last, float(k) / (count - 1)) * (foot if k == 0 else 1.0))
	return radii


static func _on(line: PackedVector3Array, share: float) -> Vector3:
	var at: float = clampf(share, 0.0, 1.0) * (line.size() - 1)
	return line[int(at)].lerp(line[mini(int(at) + 1, line.size() - 1)], at - int(at))


static func tree(kind: int, bark: Material, leaf: Material) -> ArrayMesh:
	var fine: Draft = Draft.new()
	var light: Draft = Draft.new()
	for draft: Draft in [fine, light]:
		var chance: RandomNumberGenerator = RandomNumberGenerator.new()
		chance.seed = 300 + kind
		var is_fine: bool = draft == fine
		match kind:
			Sort.SPRUCE:
				_spire(draft, chance, is_fine, 14.5, 4.1, 0.045, 172, 0.50, 0.0, Color(0.98, 1.0, 0.98))
			Sort.OLD_SPRUCE:
				_spire(draft, chance, is_fine, 18.5, 4.2, 0.24, 150, 0.68, 0.30, Color(0.86, 0.94, 0.98))
			Sort.FIR:
				_spire(draft, chance, is_fine, 12.5, 2.1, 0.035, 150, 0.34, 0.0, Color(0.92, 1.04, 1.12))
			Sort.YOUNG:
				_spire(draft, chance, is_fine, 3.6, 1.35, 0.03, 62, 0.20, 0.0, Color(1.22, 1.24, 0.95))
			Sort.PINE:
				_pine(draft, chance, is_fine, 17.0, 0.03, 0.60, 15, 3.3, 1.75)
			Sort.BENT_PINE:
				_pine(draft, chance, is_fine, 13.0, 0.20, 0.42, 14, 3.6, 1.75)
			Sort.ROCK_PINE:
				_pine(draft, chance, is_fine, 6.2, 0.42, 0.34, 10, 2.5, 1.45)
			Sort.DEAD:
				_dead(draft, chance, is_fine, 12.0, false)
			Sort.BROKEN:
				_dead(draft, chance, is_fine, 5.2, true)
	return _joined(fine, light, bark, leaf)


## Spruces and firs. The boughs turn around the trunk and are of all lengths: no floors, which make a tree look like a toy.
static func _spire(draft: Draft, chance: RandomNumberGenerator, is_fine: bool, tall: float, reach: float, bare: float, boughs: int, droop: float, gone: float, color: Color) -> void:
	var lean: Vector3 = Vector3(chance.randf_range(-0.03, 0.03), 1.0, chance.randf_range(-0.03, 0.03))
	var trunk: PackedVector3Array = [Vector3.DOWN * 0.5, lean * tall * 0.04, lean * tall * 0.35, lean * tall * 0.7, lean * tall]
	var thick: float = tall * 0.0185
	draft.tube(trunk if is_fine else PackedVector3Array([trunk[0], trunk[2], trunk[4]]), PackedFloat32Array([thick * 1.75, thick, thick * 0.74, thick * 0.42, 0.012] if is_fine else [thick * 1.2, thick * 0.74, 0.012]), 9 if is_fine else 4, BARK, Color(BARK, 0.0), 0.05 if is_fine else 0.0)
	var count: int = boughs if is_fine else int(boughs * 0.30)
	var holes: FastNoiseLite = FastNoiseLite.new()
	holes.seed = chance.randi() % 1000
	holes.frequency = 0.23
	for i: int in count:
		var t: float = bare + (0.985 - bare) * pow((i + 0.5) / count, 0.80)
		var turn: float = i * 2.39996 + chance.randf_range(-0.35, 0.35)
		var out: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
		var full: float = pow(1.0 - t, 0.72) * (1.0 - 0.35 * smoothstep(0.22, 0.0, t - bare) * float(bare > 0.1))
		var uneven: float = 1.0 + holes.get_noise_3d(out.x * 3.0, t * tall, out.z * 3.0) * 0.85
		var long: float = (reach * full * uneven + reach * 0.13) * chance.randf_range(0.78, 1.18)
		var wide: float = (long * 0.40 + reach * 0.05) * (1.0 if is_fine else 1.8)
		var foot: Vector3 = lean * tall * t
		var rise: float = lerpf(0.10, 0.75, smoothstep(0.55, 1.0, t))
		if gone > 0.0 and t < 0.55 and chance.randf() < gone:
			# old trees lose the lower ones: what is left is dry
			draft.bough(foot, (out + Vector3.UP * 0.1).normalized(), long * 0.7, long * 0.25, droop * 0.5, TWIG, Color(0.75, 0.72, 0.66), foot, 1)
			continue
		draft.bough(foot, (out + Vector3.UP * rise).normalized(), long, wide, droop * chance.randf_range(0.7, 1.25), SPRUCE, color * chance.randf_range(0.86, 1.12), lean * tall * (t - 0.10), 2 if is_fine and long > reach * 0.4 else 1, 0.55, chance.randf_range(-0.45, 0.45))
	draft.cross_cards(lean * tall * 0.93, Vector2(reach * 0.26, tall * 0.095), 2, SPRUCE, color, 0.4)


## Pines: a tall trunk, red above, and tufts at the ends of a few strong limbs.
static func _pine(draft: Draft, chance: RandomNumberGenerator, is_fine: bool, tall: float, bend: float, bare: float, limbs: int, reach: float, tuft: float) -> void:
	var way: Vector3 = Vector3(bend, 1.0, bend * 0.4)
	var trunk: PackedVector3Array = [Vector3.DOWN * 0.5]
	for k: int in 7:
		var t: float = k / 6.0
		trunk.append(Vector3(way.x * tall * 0.55 * sin(t * 2.3) + sin(t * 9.0) * bend * 0.5, tall * t, way.z * tall * 0.5 * t + cos(t * 7.0) * bend * 0.4 - bend * 0.4))
	var thick: float = tall * 0.0155 + 0.05 + bend * 0.12
	var radii: PackedFloat32Array = [thick * 1.6, thick * 1.12, thick, thick * 0.88, thick * 0.72, thick * 0.54, thick * 0.36, 0.03]
	if is_fine:
		draft.tube(trunk, radii, 9, BARK, RUST, 0.05)
	else:
		draft.tube(PackedVector3Array([trunk[0], trunk[3], trunk[5], trunk[7]]), PackedFloat32Array([thick * 1.2, thick * 0.88, thick * 0.54, 0.03]), 4, BARK, RUST)
	var middle: Vector3 = _on(trunk, 0.72)
	for i: int in limbs:
		var t: float = lerpf(bare, 0.99, pow((i + 0.5) / limbs, 0.8))
		var foot: Vector3 = _on(trunk, (t * 6.0 + 1.0) / 7.0)
		var turn: float = i * 2.39996 + chance.randf_range(-0.5, 0.5)
		var out: Vector3 = Vector3(cos(turn), lerpf(0.12, 1.1, smoothstep(0.6, 1.0, t)), sin(turn)).normalized()
		var long: float = reach * chance.randf_range(0.55, 1.1) * lerpf(1.0, 0.35, smoothstep(0.7, 1.0, t))
		var line: PackedVector3Array = _wander(chance, foot, out, long, 3, 0.16, 0.10)
		if is_fine:
			draft.tube(line, _thinner(thick * 0.30, 0.02, 4), 4, RUST, RUST)
		var ends: Array[Vector3] = [line[3], line[2], line[1].lerp(line[2], 0.4)]
		for k: int in 3:
			var turns: Array[float] = [chance.randf() * TAU, chance.randf_range(0.8, 1.2)]
			if not is_fine and k > 0:
				continue
			for j: int in (3 if is_fine else 2):
				var go: Vector3 = (out * 0.5 + Vector3(cos(turns[0] + j * 2.1), 0.42, sin(turns[0] + j * 2.1))).normalized()
				var size: float = tuft * turns[1] * (1.0 if is_fine else 1.7)
				draft.bough(ends[k] - go * size * 0.30, go, size, size * 0.52, 0.10, PINE, Color(0.74, 0.80, 0.74) * chance.randf_range(0.84, 1.16), middle, 1, 0.22)


## What stands and is dead: with its top, or snapped by the wind.
static func _dead(draft: Draft, chance: RandomNumberGenerator, is_fine: bool, tall: float, is_broken: bool) -> void:
	var thick: float = 0.34 if is_broken else 0.25
	var trunk: PackedVector3Array = [Vector3.DOWN * 0.5]
	trunk.append_array(_wander(chance, Vector3.ZERO, Vector3(0.05, 1.0, 0.02), tall, 6, 0.075, 0.09))
	var last: float = thick * 0.72 if is_broken else 0.025
	var radii: PackedFloat32Array = [thick * 1.6]
	radii.append_array(_thinner(thick * 1.08, last, 7))
	if is_fine:
		draft.tube(trunk, radii, 10, Color(BONE, 0.45), BONE, 0.08)
	else:
		draft.tube(PackedVector3Array([trunk[0], trunk[3], trunk[7]]), PackedFloat32Array([radii[0] * 0.8, radii[3], last]), 5, Color(BONE, 0.45), BONE)
	if is_broken:
		# the splinters of the break, longer on one side
		var pale: Color = Color(0.86, 0.70, 0.48, 0.0)
		for i: int in (11 if is_fine else 5):
			var turn: float = TAU * i / (11.0 if is_fine else 5.0)
			var foot: Vector3 = trunk[7] + Vector3(cos(turn), 0.0, sin(turn)) * last * 0.62 + Vector3.DOWN * 0.25
			var long: float = 0.42 + 0.85 * pow(maxf(cos(turn - 0.8), 0.0), 2.0) + chance.randf() * 0.35
			draft.tube(PackedVector3Array([foot, foot + Vector3(cos(turn) * 0.03, long * 0.6, sin(turn) * 0.03), foot + Vector3(cos(turn) * 0.10, long, sin(turn) * 0.10)]), PackedFloat32Array([last * 0.42, last * 0.26, 0.004]), 4 if is_fine else 3, BONE, pale)
	var stubs: int = 9 if is_broken else 26
	for i: int in stubs:
		var t: float = lerpf(0.24, 0.93, (i + chance.randf()) / stubs)
		var foot: Vector3 = _on(trunk, (t * 6.0 + 1.0) / 7.0)
		var turn: float = i * 2.39996 + chance.randf_range(-0.4, 0.4)
		var out: Vector3 = Vector3(cos(turn), chance.randf_range(-0.12, 0.35), sin(turn)).normalized()
		var long: float = lerpf(2.3, 0.7, t) * chance.randf_range(0.35, 1.0)
		var line: PackedVector3Array = _wander(chance, foot, out, long, 3, 0.20, -0.03)
		var has_twig: bool = chance.randf() < 0.6
		if is_fine:
			draft.tube(line, _thinner(lerpf(0.065, 0.028, t), 0.010, 4), 4, BONE, BONE)
		elif i % 2 == 0:
			draft.tube(PackedVector3Array([foot, line[3]]), PackedFloat32Array([0.06, 0.02]), 3, BONE, BONE)
		if has_twig and (is_fine or i % 2 == 0):
			draft.bough(line[2], out, long * 0.8 + 0.4, 0.45, 0.25, TWIG, Color(0.92, 0.90, 0.84), foot, 1, 0.15)


## A trunk that fell years ago, 7 m along X, with the plate of its roots at one end and moss all along.
static func log_mesh(bark: Material, leaf: Material) -> ArrayMesh:
	var fine: Draft = Draft.new()
	var light: Draft = Draft.new()
	for draft: Draft in [fine, light]:
		var chance: RandomNumberGenerator = RandomNumberGenerator.new()
		chance.seed = 401
		var is_fine: bool = draft == fine
		var line: PackedVector3Array = []
		for k: int in 8:
			line.append(Vector3(-3.2 + k * 0.95, 0.30 - 0.018 * k + sin(k * 1.3) * 0.03, sin(k * 0.7) * 0.10))
		var wet: Color = Color(0.40, 0.33, 0.27, 1.0)
		draft.tube(line if is_fine else PackedVector3Array([line[0], line[4], line[7]]), _thinner(0.40, 0.20, 8 if is_fine else 3), 11 if is_fine else 5, wet, wet, 0.07)
		var pale: Color = Color(0.70, 0.55, 0.38, 0.1)
		for i: int in (8 if is_fine else 3):
			var turn: float = TAU * i / 8.0
			var foot: Vector3 = line[7] + Vector3(-0.12, cos(turn) * 0.12, sin(turn) * 0.12)
			draft.tube(PackedVector3Array([foot, foot + Vector3(chance.randf_range(0.25, 0.75), cos(turn) * 0.06, sin(turn) * 0.06)]), PackedFloat32Array([0.085, 0.006]), 4, wet, pale)
		for i: int in (15 if is_fine else 7):
			var turn: float = i * 2.39996
			var out: Vector3 = Vector3(-0.35, cos(turn), sin(turn)).normalized()
			var root_line: PackedVector3Array = _wander(chance, line[0] + out * 0.12, out, chance.randf_range(0.7, 1.45), 4 if is_fine else 2, 0.22, 0.0)
			draft.tube(root_line, _thinner(0.13, 0.015, root_line.size()), 5 if is_fine else 3, Color(0.34, 0.27, 0.20, 0.5), Color(0.34, 0.27, 0.20, 0.2))
		for i: int in (5 if is_fine else 2):
			var out: Vector3 = Vector3(0.5, chance.randf_range(0.5, 1.0), (1.0 if i % 2 == 0 else -1.0) * chance.randf_range(0.2, 0.9)).normalized()
			draft.tube(_wander(chance, _on(line, 0.3 + i * 0.14), out, chance.randf_range(0.3, 0.9), 2, 0.1, 0.0), PackedFloat32Array([0.055, 0.04, 0.025]), 4, wet, BONE)
	return _joined(fine, light, bark, leaf)


## What the axe or the wind left.
static func stump(bark: Material, leaf: Material) -> ArrayMesh:
	var fine: Draft = Draft.new()
	var light: Draft = Draft.new()
	for draft: Draft in [fine, light]:
		var chance: RandomNumberGenerator = RandomNumberGenerator.new()
		chance.seed = 402
		var is_fine: bool = draft == fine
		var wet: Color = Color(0.40, 0.33, 0.27, 0.9)
		var pale: Color = Color(0.72, 0.58, 0.42, 0.35)
		draft.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0, 0.15, 0), Vector3(0.02, 0.55, 0), Vector3(0.02, 0.56, 0), Vector3(0.02, 0.50, 0)]), PackedFloat32Array([0.55, 0.40, 0.34, 0.28, 0.01]), 12 if is_fine else 6, wet, pale, 0.09)
		_roots(draft, chance, 6 if is_fine else 4, 0.34, 1.0, is_fine)
		for i: int in (9 if is_fine else 4):
			var foot: Vector3 = Vector3(0.25 * cos(i * 0.42), 0.36, 0.25 * sin(i * 0.42))
			draft.tube(PackedVector3Array([foot, foot + Vector3(0.0, 0.22 + 0.10 * sin(i * 0.4), 0.0), foot + Vector3(0.01, chance.randf_range(0.30, 0.46), 0.0)]), PackedFloat32Array([0.10, 0.08, 0.02]), 5, wet, pale)
	return _joined(fine, light, bark, leaf)


## Roots that hold the ground around a trunk of 0.3 m, half of them over it.
static func roots(bark: Material, leaf: Material) -> ArrayMesh:
	var fine: Draft = Draft.new()
	var light: Draft = Draft.new()
	for draft: Draft in [fine, light]:
		var chance: RandomNumberGenerator = RandomNumberGenerator.new()
		chance.seed = 403
		_roots(draft, chance, 8 if draft == fine else 5, 0.30, 2.3, draft == fine)
	return _joined(fine, light, bark, leaf)


static func _roots(draft: Draft, chance: RandomNumberGenerator, count: int, thick: float, far: float, is_fine: bool) -> void:
	for i: int in count:
		var turn: float = TAU * i / count + chance.randf_range(-0.3, 0.3)
		var out: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
		var side: Vector3 = Vector3(-out.z, 0.0, out.x) * chance.randf_range(-0.45, 0.45)
		var long: float = far * chance.randf_range(0.65, 1.25)
		var line: PackedVector3Array = [out * thick * 0.4 + Vector3.UP * 0.62, out * thick * 1.25 + Vector3.UP * 0.22, out * (thick + long * 0.45) + side * 0.35 + Vector3.UP * 0.07, out * (thick + long * 0.75) + side * 0.9 + Vector3.UP * 0.05, out * (thick + long) + side * 1.2 + Vector3.DOWN * 0.16]
		if not is_fine:
			line = PackedVector3Array([line[0], line[1], line[4]])
		draft.tube(line, _thinner(thick * 0.42, 0.025, line.size()), 6 if is_fine else 3, Color(BARK, 0.8), Color(BARK, 0.55), 0.08)


## Juniper: it lies on the stones instead of standing.
static func juniper(bark: Material, leaf: Material) -> ArrayMesh:
	var fine: Draft = Draft.new()
	var light: Draft = Draft.new()
	for draft: Draft in [fine, light]:
		var chance: RandomNumberGenerator = RandomNumberGenerator.new()
		chance.seed = 404
		var count: int = 22 if draft == fine else 8
		for i: int in count:
			var turn: float = i * 2.39996
			var out: Vector3 = Vector3(cos(turn), chance.randf_range(0.10, 0.85), sin(turn)).normalized()
			var long: float = chance.randf_range(0.6, 1.15)
			draft.bough(out * Vector3(0.12, 0.0, 0.12), out, long, long * (0.34 if draft == fine else 0.55), 0.25, SPRUCE, Color(1.05, 1.12, 1.10) * chance.randf_range(0.85, 1.15), Vector3.DOWN * 0.2, 1)
	return _joined(fine, light, bark, leaf)


## A fern: fronds that rise from one foot and fall to all sides.
static func fern(bark: Material, leaf: Material) -> ArrayMesh:
	return _fern(bark, leaf, 406, 11, 0.95)


## A younger one, more upright.
static func small_fern(bark: Material, leaf: Material) -> ArrayMesh:
	return _fern(bark, leaf, 407, 7, 0.62)


static func _fern(bark: Material, leaf: Material, number: int, fronds: int, long: float) -> ArrayMesh:
	var fine: Draft = Draft.new()
	var light: Draft = Draft.new()
	for draft: Draft in [fine, light]:
		var chance: RandomNumberGenerator = RandomNumberGenerator.new()
		chance.seed = number
		var count: int = fronds if draft == fine else ceili(fronds * 0.5)
		for i: int in count:
			var turn: float = TAU * i / count + chance.randf_range(-0.3, 0.3)
			var out: Vector3 = Vector3(cos(turn), chance.randf_range(0.75, 1.5), sin(turn)).normalized()
			var size: float = long * chance.randf_range(0.75, 1.2)
			draft.bough(Vector3(cos(turn), 0.0, sin(turn)) * 0.04, out, size, size * (0.30 if draft == fine else 0.42), 0.55, FROND, Color(1.0, 1.0, 0.92) * chance.randf_range(0.8, 1.2), Vector3.DOWN * 0.3, 3 if draft == fine else 1, 0.12, chance.randf_range(-0.25, 0.25))
	return _joined(fine, light, bark, leaf)


## A round bush as high as the waist.
static func bush(bark: Material, leaf: Material) -> ArrayMesh:
	return _bush(bark, leaf, 408, 15, 1.0, 1.0)


## A low one that spreads.
static func low_bush(bark: Material, leaf: Material) -> ArrayMesh:
	return _bush(bark, leaf, 409, 17, 0.68, 1.5)


static func _bush(bark: Material, leaf: Material, number: int, sprigs: int, tall: float, spread: float) -> ArrayMesh:
	var fine: Draft = Draft.new()
	var light: Draft = Draft.new()
	for draft: Draft in [fine, light]:
		var chance: RandomNumberGenerator = RandomNumberGenerator.new()
		chance.seed = number
		var count: int = sprigs if draft == fine else ceili(sprigs * 0.4)
		for i: int in count:
			var turn: float = i * 2.39996
			var out: Vector3 = Vector3(cos(turn) * spread, chance.randf_range(0.5, 2.4), sin(turn) * spread).normalized()
			var size: float = tall * chance.randf_range(0.75, 1.15)
			var foot: Vector3 = Vector3(cos(turn), 0.0, sin(turn)) * spread * chance.randf_range(0.05, 0.38)
			draft.bough(foot, out, size, size * (0.42 if draft == fine else 0.65), 0.12, SPRIG, Color(1.0, 0.98, 0.92) * chance.randf_range(0.8, 1.15), Vector3.DOWN * 0.3, 1, 0.15, chance.randf_range(-0.8, 0.8))
	return _joined(fine, light, bark, leaf)


static func reeds(bark: Material, leaf: Material) -> ArrayMesh:
	var fine: Draft = Draft.new()
	var light: Draft = Draft.new()
	var chance: RandomNumberGenerator = RandomNumberGenerator.new()
	chance.seed = 405
	for i: int in 5:
		var at: Vector3 = Vector3(chance.randf_range(-0.5, 0.5), -0.06, chance.randf_range(-0.5, 0.5))
		fine.cross_cards(at, Vector2(1.0, 1.0) * chance.randf_range(0.9, 1.35), 2, REED, Color.WHITE * chance.randf_range(0.85, 1.15), chance.randf() * PI)
	light.cross_cards(Vector3.DOWN * 0.06, Vector2(1.9, 1.25), 3, REED, Color.WHITE, 0.3)
	return _joined(fine, light, bark, leaf)


## Where things grow. land: the builder, which knows the heights, the road and the water.
class Climate:
	const PLACES_ROAD: float = 2.6
	var land: Object
	var relief: RefCounted
	var _grove: FastNoiseLite = _noise(301, 0.0125, 2)
	var _wood: FastNoiseLite = _noise(303, 0.0165, 3)
	var _glade: FastNoiseLite = _noise(307, 0.030, 2)
	var _dying: FastNoiseLite = _noise(311, 0.016, 2)
	var _clump: FastNoiseLite = _noise(313, 0.085, 2)
	var _tone: FastNoiseLite = _noise(317, 0.024, 3)
	var _places: Array[Vector3] = []
	var _ways: Dictionary[Vector2i, PackedVector2Array] = {}

	func _init(p_land: Object, p_relief: RefCounted) -> void:
		land = p_land
		relief = p_relief
		_places = relief.places()
		for line: PackedVector2Array in relief.links:
			for p: Vector2 in line:
				var cell: Vector2i = Vector2i((p / 6.0).floor())
				if not _ways.has(cell):
					_ways[cell] = PackedVector2Array()
				_ways[cell].append(p)

	static func _noise(number: int, often: float, octaves: int) -> FastNoiseLite:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.seed = number
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = often
		noise.fractal_octaves = octaves
		return noise

	func road(p: Vector2) -> float:
		return land._near(land._road_at, p, 4).x

	func water(p: Vector2) -> float:
		return land._near(land._stream_at, p, 4).x

	## 1 in the open, 0 in the middle of a place where somebody fights, rests or lives.
	func open_at(p: Vector2) -> float:
		var share: float = 1.0
		for place: Vector3 in _places:
			var far: float = p.distance_to(Vector2(place.x, place.y))
			if far < place.z * 1.25:
				share = minf(share, smoothstep(0.62, 1.12, far / place.z + _clump.get_noise_2dv(p) * 0.22))
		return share

	## Metres to the ways that lead to each place, up to 6.
	func way(p: Vector2) -> float:
		var best: float = 6.0
		var cell: Vector2i = Vector2i((p / 6.0).floor())
		for z: int in range(-1, 2):
			for x: int in range(-1, 2):
				for q: Vector2 in _ways.get(cell + Vector2i(x, z), PackedVector2Array()):
					best = minf(best, q.distance_to(p))
		return best

	## How much lower a place is than what is around it.
	func hollow(p: Vector2) -> float:
		var around: float = 0.0
		for k: int in 8:
			around += land._high(p + Vector2.from_angle(TAU * k / 8.0) * 16.0) / 8.0
		return around - land._high(p)

	func damp(p: Vector2) -> float:
		var far: float = water(p)
		var near: float = 1.0 - smoothstep(7.0, 34.0, far + _tone.get_noise_2dv(p) * 16.0)
		return clampf(near + smoothstep(0.6, 3.5, hollow(p)) * 0.55, 0.0, 1.0)

	func rocky(p: Vector2) -> float:
		var steep: float = 1.0 - land._slope(p, 3.0).y
		return clampf(relief.rock_at(p) * smoothstep(0.03, 0.14, steep) + smoothstep(0.14, 0.30, steep), 0.0, 1.0)

	## Thick woods and open ground, one beside the other.
	func wood(p: Vector2) -> float:
		var share: float = smoothstep(-0.17, 0.06, _wood.get_noise_2dv(p) + 0.10 * smoothstep(640.0, 780.0, p.y) + 0.05)
		share *= smoothstep(0.42, 0.28, _glade.get_noise_2dv(p))
		share *= smoothstep(536.0, 600.0, p.y + _wood.get_noise_2dv(p * 0.7) * 50.0)
		# the high crests have few
		share *= lerpf(1.0, 0.35, smoothstep(38.0, 62.0, land._high(p)))
		return share

	func dying(p: Vector2) -> float:
		return smoothstep(0.26, 0.44, _dying.get_noise_2dv(p))

	func clump(p: Vector2, which: float) -> float:
		return _clump.get_noise_2dv(p + Vector2(which * 131.0, which * 57.0))

	## 0 dry and pale, 0.5 as the field, 1 dark and green.
	func lush(p: Vector2) -> float:
		var how: float = 0.47 + _tone.get_noise_2dv(p) * 1.25 + damp(p) * 0.45 + wood(p) * 0.36 - rocky(p) * 0.30 - smoothstep(20.0, 55.0, land._high(p)) * 0.15
		return lerpf(0.5, clampf(how, 0.0, 1.0), smoothstep(514.0, 566.0, p.y))

	## Which tree stands here. Each grove has its own kind, with some of the others in it.
	func kind(p: Vector2, wooded: float, chance: RandomNumberGenerator) -> int:
		var rock: float = rocky(p)
		var wet: float = damp(p)
		var high: float = smoothstep(18.0, 46.0, land._high(p))
		var grove: float = _grove.get_noise_2dv(p)
		var edge: float = 1.0 - smoothstep(0.35, 0.9, wooded)
		var gone: float = 0.035 + dying(p) * 0.42
		var wants: Array[float] = [
			smoothstep(-0.10, -0.32, grove) * 1.5 + 0.22 + wet * 0.5,
			(smoothstep(-0.05, -0.25, grove) * 0.8 + 0.10) * wooded + wet * 0.35,
			(smoothstep(0.22, 0.08, absf(grove)) * 0.9 + high * 1.3) + 0.08,
			(smoothstep(0.08, 0.30, grove) * 1.9 + 0.12) * (1.0 - wet * 0.8),
			(smoothstep(0.08, 0.30, grove) * 0.4 + 0.10 + rock * 0.35 + edge * 0.2) * (1.0 - wet * 0.8),
			0.10 + edge * 0.75,
			rock * 1.9 + high * rock,
			gone * 1.1,
			gone * 0.55]
		if rock > 0.55:
			wants[0] *= 0.25
			wants[1] = 0.0
			wants[3] *= 0.45
		var sum: float = 0.0
		for want: float in wants:
			sum += maxf(want, 0.0)
		var at: float = chance.randf() * sum
		for i: int in wants.size():
			at -= maxf(wants[i], 0.0)
			if at <= 0.0:
				return i
		return 0
