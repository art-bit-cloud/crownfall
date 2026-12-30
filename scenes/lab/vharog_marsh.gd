class_name VharogMarsh
extends Node3D
## The marsh around the island of Vharog, that nobody reaches: it only has to look like a whole country.
## Three depths: islands and reeds near (to 60 m), drowned woods with the great toad (to 200 m) and hills in the haze (to 620 m).
## Everything here is a picture: no collision, and no shadow beyond the first trees.

const SHADERS: String = "res://scenes/lab/shaders/marsh_%s.gdshader"
const PIECES: String = "res://assets/models/swamp/%s.glb"
const MAPS: String = "res://assets/textures/map/%s.png"
const WATER_LEVEL: float = -0.24
const FLAT: float = 16.4
const REACH: float = 620.0
## The two broken walks of planks that leave the island: places on the floor.
const WALKS: Array[PackedVector2Array] = [
	[Vector2(-15.5, -20.5), Vector2(-25.0, -33.0), Vector2(-31.0, -52.0), Vector2(-46.0, -74.0), Vector2(-52.0, -104.0)],
	[Vector2(7.5, 22.0), Vector2(11.0, 38.0), Vector2(4.0, 58.0), Vector2(12.0, 84.0), Vector2(6.0, 112.0)],
]
const TOAD: Vector3 = Vector3(-50.0, -7.0, -122.0)
## The bell tower that sank: the mark of the other side, behind who enters.
const TOWER: Vector3 = Vector3(-26.0, -2.5, 118.0)
## Huts beside the walks, with a light in the window: place, turn away from the island, size.
const HUTS: Array[Array] = [
	[Vector2(-9.0, -62.0), 0.45, 1.35], [Vector2(-61.0, -68.0), -0.5, 1.5], [Vector2(-38.0, -92.0), 0.3, 1.5],
	[Vector2(20.0, 45.0), -0.4, 1.3], [Vector2(-7.0, 63.0), 0.5, 1.4], [Vector2(23.0, 92.0), -0.3, 1.5],
]
## How far along the first walk the arch of roots stands.
const ARCH_AT: float = 24.0

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _isles: FastNoiseLite = FastNoiseLite.new()
var _hills: FastNoiseLite = FastNoiseLite.new()
var _shore: FastNoiseLite = FastNoiseLite.new()


func _init() -> void:
	_dice.seed = 21
	_isles.seed = 4
	_isles.frequency = 0.021
	_isles.fractal_octaves = 3
	_hills.seed = 9
	_hills.frequency = 0.0040
	_hills.fractal_octaves = 2
	_shore.seed = 2
	_shore.frequency = 0.16
	_shore.fractal_octaves = 2


func _ready() -> void:
	_make_ground()
	_make_water()
	_make_plants()
	_make_woods()
	_make_landmark()
	_make_people()
	for walk: PackedVector2Array in WALKS:
		_make_walk(walk)
	_make_mist()
	_make_rays()
	_make_birds()


## The height of the ground. Flat where they fight; the edge of the island comes and goes.
func height(x: float, z: float) -> float:
	var far: float = Vector2(x, z).length()
	if far <= FLAT:
		return 0.0
	var edge: float = far + _shore.get_noise_2d(x, z) * 2.4 * smoothstep(FLAT, FLAT + 1.4, far)
	var island: float = lerpf(0.0, -1.5, smoothstep(FLAT, 23.5, edge))
	if far < 23.5:
		return island
	var isle: float = smoothstep(0.02, 0.34, _isles.get_noise_2d(x, z)) * 2.7 - 1.5
	isle += _shore.get_noise_2d(x * 0.7, z * 0.7) * 0.32
	var ground: float = lerpf(-1.5, isle, smoothstep(24.0, 34.0, far))
	var hill: float = smoothstep(210.0, 520.0, far)
	return ground + hill * (34.0 + _hills.get_noise_2d(x, z) * 80.0)


static func paint(kind: String) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(SHADERS % kind)
	return material


## Rings that grow with the distance: small squares under the feet, large ones in the hills.
func _make_ground() -> void:
	const SIDES: int = 220
	var rings: PackedFloat32Array = [0.0, 5.0, 10.0, 14.0, FLAT]
	while rings[-1] < REACH:
		rings.append(rings[-1] + maxf(0.7, rings[-1] * 0.031))
	var points: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var index: PackedInt32Array = []
	for far: float in rings:
		var step: float = maxf(0.4, far * 0.015)
		for k: int in SIDES + 1:
			var angle: float = TAU * k / SIDES
			var x: float = sin(angle) * far
			var z: float = cos(angle) * far
			points.append(Vector3(x, height(x, z), z))
			normals.append(Vector3(height(x - step, z) - height(x + step, z), step * 2.0, height(x, z - step) - height(x, z + step)).normalized())
	for i: int in rings.size() - 1:
		for k: int in SIDES:
			var a: int = i * (SIDES + 1) + k
			var b: int = a + SIDES + 1
			index.append_array([a, a + 1, b, a + 1, b + 1, b])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: ShaderMaterial = paint("ground")
	for pair: Array in [["mud", "brown_mud_02"], ["moss", "mud_forest"], ["leaves", "forest_leaves_03"]]:
		for part: String in ["a", "b"]:
			material.set_shader_parameter("%s_%s" % [pair[0], part], load(MAPS % ("%s_%s" % [pair[1], part])))
	var spots: Array[Vector4] = []
	for spot: Vector3 in VharogSwamp.WET:
		spots.append(Vector4(spot.x, 0.0, spot.z, VharogSwamp.WET_RADIUS))
	material.set_shader_parameter(&"wet", spots)
	_show(mesh, material)


func _make_water() -> void:
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2.ONE * REACH * 1.6
	_show(sheet, paint("water")).position.y = WATER_LEVEL


func _show(mesh: Mesh, material: Material) -> MeshInstance3D:
	var drawn: MeshInstance3D = MeshInstance3D.new()
	drawn.mesh = mesh
	drawn.material_override = material
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)
	return drawn


# --- plants ------------------------------------------------------------------

## A tuft: blades that lean out, each with three joints. With heads, some end in the brown club of the reed.
func _tuft(blades: int, tall: float, wide: float, spread: float, heads: int) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in blades + heads:
		var angle: float = TAU * i * 0.618
		var out: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		var side: Vector3 = Vector3(out.z, 0.0, -out.x)
		var foot: Vector3 = out * _dice.randf() * spread * 0.4
		var is_head: bool = i >= blades
		var own: float = tall * (_dice.randf_range(0.95, 1.2) if is_head else _dice.randf_range(0.55, 1.05))
		var lean: float = _dice.randf_range(0.05, 0.12) if is_head else _dice.randf_range(0.20, 0.75)
		var last: Array[Vector3] = []
		for j: int in 4:
			var up: float = j / 3.0
			var middle: Vector3 = foot + out * lean * spread * up * up * 1.6 + Vector3.UP * own * (up - lean * 0.22 * up * up)
			var half: Vector3 = side * (wide * 0.22 if is_head else wide * (1.0 - up * 0.92)) * 0.5
			var row: Array[Vector3] = [middle - half, middle + half]
			if j > 0:
				_square(tool, last, row, out, (j - 1) / 3.0, up, Color.BLACK)
			last = row
		if is_head:
			# the club: narrow at both ends, seen from any side
			for cross: Vector3 in [side, out]:
				var top: Vector3 = (last[0] + last[1]) * 0.5 - Vector3.UP * 0.04
				var row: Array[Vector3] = []
				for joint: Vector2 in [Vector2(0.0, 0.10), Vector2(0.03, 0.42), Vector2(0.19, 0.38), Vector2(0.23, 0.06)]:
					var half: Vector3 = cross * wide * joint.y
					var next: Array[Vector3] = [top - half + Vector3.UP * joint.x, top + half + Vector3.UP * joint.x]
					if not row.is_empty():
						_square(tool, row, next, out, 0.9, 0.95, Color.RED)
					row = next
	return tool.commit()


func _square(tool: SurfaceTool, low: Array[Vector3], high: Array[Vector3], normal: Vector3, from: float, to: float, color: Color) -> void:
	for corner: Array in [[low[0], from], [low[1], from], [high[0], to], [low[1], from], [high[1], to], [high[0], to]]:
		tool.set_color(color)
		tool.set_normal(normal)
		tool.set_uv(Vector2(0.5, corner[1]))
		tool.add_vertex(corner[0])


func _make_plants() -> void:
	var leaf: ShaderMaterial = paint("grass")
	var olive: Array[Color] = [Color(0.060, 0.085, 0.020), Color(0.105, 0.115, 0.030), Color(0.150, 0.125, 0.045), Color(0.045, 0.078, 0.032)]
	var grass: ArrayMesh = _tuft(9, 0.55, 0.045, 0.45, 0)
	var sedge: ArrayMesh = _tuft(12, 1.15, 0.055, 0.70, 0)
	var reed: ArrayMesh = _tuft(9, 1.55, 0.050, 0.60, 1)
	# Low grass creeps over the border of the fight, and stops before the middle.
	_sow(grass, leaf, olive, 5200, 11.5, 60.0, func(at: Vector2, h: float) -> bool: return h > -0.12 and at.length() + _shore.get_noise_2d(at.x, at.y) * 7.0 > 14.6, 55.0)
	_sow(sedge, leaf, olive, 3600, 16.0, 95.0, func(at: Vector2, h: float) -> bool: return h > -0.32 and _shore.get_noise_2d(at.x * 0.6, at.y * 0.6) > 0.04, 100.0)
	_sow(reed, leaf, olive, 4200, 16.8, 150.0, func(at: Vector2, h: float) -> bool: return h > -0.85 and h < 0.10 and _isles.get_noise_2d(at.x * 2.4 + 200.0, at.y * 2.4) > 0.10, 170.0)


## Sown in slices of the circle, so that what is behind the camera is not drawn.
func _sow(mesh: Mesh, material: Material, colors: Array[Color], tries: int, from: float, to: float, accepts: Callable, sight: float) -> void:
	const SLICES: int = 10
	var places: Array[Array] = []
	for i: int in SLICES:
		places.append([])
	for i: int in tries * 3:
		var angle: float = _dice.randf() * TAU
		# more of them near
		var far: float = lerpf(from, to, pow(_dice.randf(), 1.7))
		var at: Vector2 = Vector2(sin(angle), cos(angle)) * far
		var h: float = height(at.x, at.y)
		if accepts.call(at, h):
			var size: float = _dice.randf_range(0.7, 1.35) * (1.0 + far * 0.004)
			places[int(angle / TAU * SLICES) % SLICES].append(Transform3D(Basis(Vector3.UP, _dice.randf() * TAU).scaled(Vector3(size, size * _dice.randf_range(0.85, 1.2), size)), Vector3(at.x, h - 0.04, at.y)))
	for slice: Array in places:
		if slice.is_empty():
			continue
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = mesh
		many.instance_count = slice.size()
		for i: int in slice.size():
			many.set_instance_transform(i, slice[i])
			var color: Color = colors[_dice.randi() % colors.size()].lerp(colors[0], _dice.randf() * 0.5)
			many.set_instance_custom_data(i, color)
		var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
		drawn.multimesh = many
		drawn.material_override = material
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drawn.visibility_range_end = sight + to
		add_child(drawn)


# --- what stands far ---------------------------------------------------------

func _put(piece: String, where: Vector3, turn: float, size: Vector3, tilt: float = 0.0) -> Node3D:
	var thing: Node3D = (load(PIECES % piece) as PackedScene).instantiate()
	thing.transform = Transform3D((Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt)).scaled_local(size), where)
	for drawn: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drawn.lod_bias = 0.6
	add_child(thing)
	return thing


## Dead woods in groves, taller with the distance, with open lanes to the sun, to the toad and along the walks.
func _make_woods() -> void:
	var stood: Array[Vector2] = []
	var tries: int = 0
	while stood.size() < 64 and tries < 6000:
		tries += 1
		var angle: float = _dice.randf() * TAU
		var far: float = lerpf(33.0, 235.0, pow(_dice.randf(), 1.25))
		var at: Vector2 = Vector2(sin(angle), cos(angle)) * far
		if _isles.get_noise_2d(at.x, at.y) < 0.0 and far < 150.0:
			continue
		if _is_lane(at) or stood.any(func(other: Vector2) -> bool: return other.distance_to(at) < 7.0 + far * 0.045):
			continue
		stood.append(at)
		var size: float = _dice.randf_range(1.1, 1.9) + far * 0.009
		# One in three still has leaves.
		var has_leaves: bool = stood.size() % 3 == 0
		_put("willow" if has_leaves else "tree", Vector3(at.x, height(at.x, at.y) - 0.3 * size, at.y), _dice.randf() * TAU, Vector3(size, size * _dice.randf_range(0.95, 1.35), size), _dice.randf_range(-0.10, 0.10))
		if has_leaves:
			VharogSwamp.make_dull(get_child(-1), Color(0.60, 0.66, 0.52))
	for i: int in 16:
		var angle: float = TAU * i / 16.0 + _dice.randf_range(-0.12, 0.12)
		var far: float = _dice.randf_range(30.0, 85.0)
		var at: Vector2 = Vector2(sin(angle), cos(angle)) * far
		if not _is_lane(at):
			_put(["rocks", "log", "ruin_low", "ruin"][i % 4], Vector3(at.x, maxf(height(at.x, at.y), -0.8) - 0.1, at.y), _dice.randf() * TAU, Vector3.ONE * _dice.randf_range(1.1, 1.9), _dice.randf_range(-0.12, 0.12))


func _is_lane(at: Vector2) -> bool:
	var toad: Vector2 = Vector2(TOAD.x, TOAD.z)
	if absf(at.angle_to(toad)) < 0.17 and at.length() < toad.length() + 25.0:
		return true
	if absf(at.angle_to(Vector2(0.5, -0.866))) < 0.13:
		return true
	var tower: Vector2 = Vector2(TOWER.x, TOWER.z)
	if absf(at.angle_to(tower)) < 0.19 and at.length() < tower.length() + 20.0:
		return true
	if HUTS.any(func(hut: Array) -> bool: return at.distance_to(hut[0]) < 9.0 or (absf(at.angle_to(hut[0])) < 0.13 and at.length() < (hut[0] as Vector2).length())):
		return true
	for walk: PackedVector2Array in WALKS:
		for i: int in walk.size() - 1:
			if Geometry2D.get_closest_point_to_segment(at, walk[i], walk[i + 1]).distance_to(at) < 6.0:
				return true
	return false


## The mark of this country: a toad of stone as tall as a tower, half in the water, that looks at the island.
func _make_landmark() -> void:
	var turn: float = atan2(-TOAD.x, -TOAD.z)
	_put("idol", TOAD, turn, Vector3.ONE * 10.0, 0.05)
	VharogSwamp.make_stone(get_child(-1))
	for spot: Array in [[Vector3(-104.0, -1.5, -122.0), 0.6, 3.6], [Vector3(-30.0, -1.5, -150.0), -0.3, 3.2], [Vector3(-88.0, -1.0, -98.0), 1.1, 2.6], [Vector3(92.0, -2.0, 88.0), 2.2, 3.8], [Vector3(70.0, -2.0, 112.0), 2.7, 3.2]]:
		_put("ruin", spot[0], spot[1], Vector3.ONE * spot[2], _dice.randf_range(-0.10, 0.10))


## Somebody lives here: huts with a light, an arch of roots over the walk, and the tower whose bell nobody rings.
func _make_people() -> void:
	# The open side of the tower, where the bell is seen, looks at the island.
	_put("tower", TOWER, atan2(TOWER.z, -TOWER.x), Vector3.ONE * 1.8)
	var pane: CylinderMesh = CylinderMesh.new()
	pane.top_radius = 0.33
	pane.bottom_radius = 0.33
	pane.height = 0.02
	pane.radial_segments = 12
	pane.rings = 0
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(5.0, 2.7, 0.75)
	for hut: Array in HUTS:
		var at: Vector2 = hut[0]
		var home: Node3D = _put("hut", Vector3(at.x, height(at.x, at.y) - 0.15, at.y), atan2(-at.x, -at.y) + float(hut[1]), Vector3.ONE * float(hut[2]))
		# the two round windows of the model
		for window: Vector3 in [Vector3(0.50, 4.92, 0.42), Vector3(-0.25, 4.85, -1.46)]:
			var lit: MeshInstance3D = _show(pane, glow)
			lit.reparent(home, false)
			lit.transform = Transform3D(Basis(Vector3.UP, 0.30) * Basis(Vector3.RIGHT, PI * 0.5), window)
	var curve: Curve2D = _curve(WALKS[0])
	var under: Vector2 = curve.sample_baked(ARCH_AT)
	var way: Vector2 = curve.sample_baked(ARCH_AT + 1.0) - curve.sample_baked(ARCH_AT - 1.0)
	_put("arch", Vector3(under.x, height(under.x, under.y) - 0.3, under.y), atan2(-way.y, way.x), Vector3.ONE * 1.5)


func _curve(walk: PackedVector2Array) -> Curve2D:
	var curve: Curve2D = Curve2D.new()
	for i: int in walk.size():
		var way: Vector2 = (walk[mini(i + 1, walk.size() - 1)] - walk[maxi(i - 1, 0)]) * 0.2
		curve.add_point(walk[i], -way, way)
	return curve


## Planks over posts. The first metres fell into the water: that is why nobody leaves by there.
func _make_walk(walk: PackedVector2Array) -> void:
	var curve: Curve2D = _curve(walk)
	var planks: Array[Transform3D] = []
	var length: float = curve.get_baked_length()
	var at: float = 0.0
	var next_post: float = 0.0
	var post_number: int = 0
	while at < length:
		var here: Vector2 = curve.sample_baked(at)
		var ahead: Vector2 = (curve.sample_baked(at + 0.5) - curve.sample_baked(at - 0.5)).normalized()
		var turn: float = atan2(ahead.x, ahead.y)
		var broken: float = 1.0 - smoothstep(2.0, 9.0, at)
		if _dice.randf() > 0.05 + broken * 0.75:
			var loose: Basis = Basis(Vector3.UP, turn + _dice.randf_range(-0.07, 0.07)) * Basis(Vector3.BACK, _dice.randf_range(-0.05, 0.05) + broken * _dice.randf_range(-0.35, 0.35))
			planks.append(Transform3D(loose.scaled_local(Vector3(_dice.randf_range(1.75, 2.15), 0.07, 0.30)), Vector3(here.x, 0.42 - broken * 0.45 + _dice.randf_range(-0.02, 0.02), here.y)))
		if at >= next_post:
			next_post += 3.4
			post_number += 1
			for hand: float in [-1.0, 1.0]:
				var side: Vector2 = Vector2(ahead.y, -ahead.x) * hand * 1.02
				var tall: float = _dice.randf_range(2.2, 2.9)
				var lean: Basis = Basis(Vector3.UP, turn) * Basis(Vector3.BACK, _dice.randf_range(-0.09, 0.09))
				var is_lamp: bool = hand > 0.0 and post_number % 3 == 1
				if is_lamp:
					tall = 4.6
				planks.append(Transform3D(lean.scaled_local(Vector3(0.17, tall, 0.17)), Vector3(here.x + side.x, tall * 0.5 - 1.5, here.y + side.y)))
				if is_lamp:
					_lantern(Vector3(here.x + side.x, tall - 1.55, here.y + side.y), at < 30.0)
		at += 0.36
	var box: BoxMesh = BoxMesh.new()
	var wood: StandardMaterial3D = StandardMaterial3D.new()
	wood.albedo_texture = load(MAPS % "medieval_wood_a")
	wood.albedo_color = Color(0.40, 0.36, 0.28)
	wood.uv1_triplanar = true
	wood.uv1_world_triplanar = true
	wood.uv1_scale = Vector3.ONE * 0.6
	wood.roughness = 0.9
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = box
	many.instance_count = planks.size()
	for i: int in planks.size():
		many.set_instance_transform(i, planks[i])
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = many
	drawn.material_override = wood
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)


func _lantern(where: Vector3, gives_light: bool) -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.34
	ball.radial_segments = 8
	ball.rings = 4
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(4.2, 2.3, 0.85)
	_show(ball, glow).position = where
	if gives_light:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.position = where
		lamp.light_color = Color(1.0, 0.68, 0.32)
		lamp.light_energy = 2.2
		lamp.omni_range = 9.0
		add_child(lamp)


# --- the air -----------------------------------------------------------------

func _make_mist() -> void:
	var sheet: QuadMesh = QuadMesh.new()
	for row: Array in [[44.0, 9, 46.0, 5.0, 0.34], [82.0, 10, 84.0, 11.0, 0.50], [138.0, 11, 130.0, 20.0, 0.60], [205.0, 11, 190.0, 34.0, 0.72], [300.0, 10, 290.0, 56.0, 0.72]]:
		var material: ShaderMaterial = paint("mist")
		material.set_shader_parameter(&"thick", row[4])
		for i: int in int(row[1]):
			var angle: float = TAU * (i + _dice.randf() * 0.5) / int(row[1])
			var far: float = float(row[0]) * _dice.randf_range(0.92, 1.10)
			var drawn: MeshInstance3D = _show(sheet, material)
			drawn.transform = Transform3D(Basis.from_scale(Vector3(row[2], row[3], 1.0)), Vector3(sin(angle) * far, float(row[3]) * 0.30, cos(angle) * far))
			drawn.extra_cull_margin = float(row[2])


func _make_rays() -> void:
	var sun: Vector3 = Vector3(0.427, 0.515, -0.743)
	var sheet: QuadMesh = QuadMesh.new()
	var material: ShaderMaterial = paint("ray")
	for spot: Array in [[Vector3(17.0, 7.0, -30.0), 5.0], [Vector3(30.0, 7.0, -26.0), 7.0], [Vector3(5.0, 7.0, -36.0), 4.0], [Vector3(-9.0, 7.0, -30.0), 5.5], [Vector3(24.0, 7.0, -45.0), 9.0], [Vector3(-26.0, 8.0, -40.0), 8.0]]:
		var toward: Vector3 = (-(spot[0] as Vector3)).normalized()
		var side: Vector3 = sun.cross(toward).normalized()
		_show(sheet, material).transform = Transform3D(Basis(side * float(spot[1]), sun * 30.0, side.cross(sun)), spot[0])


func _make_birds() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for hand: float in [-1.0, 1.0]:
		for corner: Vector3 in [Vector3(0.0, 0.0, 0.32), Vector3(0.0, 0.0, -0.30), Vector3(1.15 * hand, 0.0, -0.22)]:
			tool.add_vertex(corner)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = tool.commit()
	many.instance_count = 22
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = many
	drawn.material_override = paint("bird")
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drawn.position = Vector3(-34.0, 38.0, -95.0)
	drawn.custom_aabb = AABB(Vector3(-70.0, -12.0, -70.0), Vector3(140.0, 24.0, 140.0))
	add_child(drawn)
