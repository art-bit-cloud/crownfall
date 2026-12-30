extends "res://tools/build_sketches.gd"
## Builds the Captive Sky: the hollow under the court, where the crown that fell keeps the sky locked behind iron wheels.
## Usage: godot --headless --path . -s res://tools/build_heaven.gd

const SKY: String = "res://assets/map/heaven/"
const SHADERS: String = "res://scenes/areas/shaders/"
const VIOLET: Color = Color(0.46, 0.30, 1.0)
## Metres of the glass, of the ground that can be walked, and where the ground outside starts to rise.
const GLASS: float = 20.6
const EDGE: float = 21.6
const HEART: Vector3 = Vector3(0.0, 5.3, 0.0)
const BONE: Color = Color(1.0, 0.0, 0.0, 0.0)
const IRON: Color = Color(1.0, 0.0, 0.0, 1.0)
const GOLD: Color = Color(1.0, 1.0, 0.0, 1.0)
const SIGN: Color = Color(1.0, 0.0, 1.0, 1.0)

## Degrees around the crown (0 = north, 90 = east) of what stands at the edge.
const GATE: float = 32.0
const PLACES: Dictionary[StringName, float] = {&"portal": GATE, &"merchant": 80.0, &"board": 116.0, &"forge": 262.0, &"mirror": 304.0}

## The heroes that the sky remembers, one drawing for each class: points, and the pairs that are joined.
const SIGNS: Array[Dictionary] = [
	{"dots": [Vector2(0, -2.4), Vector2(0, 0.7), Vector2(-0.9, 0.8), Vector2(0.9, 0.8), Vector2(0, 1.9)], "ways": [[0, 1], [1, 2], [1, 3], [1, 4]]},
	{"dots": [Vector2(-1, -0.8), Vector2(0.9, -1), Vector2(1.2, 0.4), Vector2(0.4, 1.3), Vector2(-1.1, 0.9)], "ways": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 0], [0, 2]]},
	{"dots": [Vector2(0, -2), Vector2(0.5, -0.5), Vector2(2, 0), Vector2(0.5, 0.5), Vector2(0, 2), Vector2(-0.5, 0.5), Vector2(-2, 0), Vector2(-0.5, -0.5)], "ways": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [6, 7], [7, 0]]},
	{"dots": [Vector2(0.6, 2.2), Vector2(0.2, 0), Vector2(-0.2, -1.8), Vector2(-1.3, -1.9), Vector2(-2.3, -1.1)], "ways": [[0, 1], [1, 2], [2, 3], [3, 4]]},
	{"dots": [Vector2(-0.9, -1.4), Vector2(0.9, -1.4), Vector2(1.1, 0.1), Vector2(0.5, 1.1), Vector2(-0.5, 1.1), Vector2(-1.1, 0.1), Vector2(0, -0.2)], "ways": [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 0], [6, 0], [6, 1]]},
	{"dots": [Vector2(-1.4, -1.8), Vector2(1.4, 1.8), Vector2(1.4, -1.8), Vector2(-1.4, 1.8), Vector2(0, 0)], "ways": [[0, 4], [4, 1], [2, 4], [4, 3]]},
	{"dots": [Vector2(0, -1.7), Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(-1.2, 1), Vector2(1.2, 1), Vector2(0, 1.7)], "ways": [[0, 1], [0, 2], [1, 3], [2, 4], [3, 4], [5, 3], [5, 4]]},
]

var _tool: SurfaceTool
var _iron: ShaderMaterial
var _clouds: Texture2D


func _build() -> void:
	_out = SKY
	_script = "res://scenes/areas/lobby_heaven.gd"
	DirAccess.make_dir_recursive_absolute(SKY)
	_make_clouds()
	_iron = _own("captive_iron")
	_keep(_iron, "iron.tres")
	_sheets = {
		"wall": _stone("rock_wall_08", 0.075, Vector3(0.34, 0.34, 0.40), 0.0, 1.6),
		"flag": _stone("rock_wall_08", 0.40, Vector3(0.50, 0.50, 0.57), 0.0, 0.8),
	}
	_open("heaven", Vector3(5.0, 0.0, 14.6))
	_root.set("pitch", -9.0)
	_air()
	_ground()
	_wheels()
	_cage()
	_chains()
	_gate()
	_shops()
	_bones()
	_edge()
	_root.set("views", [
		["above", Vector3(2.0, 30.0, 24.0), Vector3(0.0, 0.0, 0.0)],
		["low", Vector3(9.0, 1.3, 9.5), Vector3(-3.0, 2.6, -4.0)],
		["wide", Vector3(-14.0, 6.5, 13.0), Vector3(4.0, 2.4, -5.0)],
		["gate", Vector3(5.5, 2.2, -8.5), Vector3(11.5, 3.0, -18.0)],
	] as Array[Array])
	_close()


# --- small tools ---

func _own(shader: String) -> ShaderMaterial:
	var sheet: ShaderMaterial = ShaderMaterial.new()
	sheet.shader = load(SHADERS + shader + ".gdshader")
	if sheet.shader.code.contains("sampler2D noise"):
		sheet.set_shader_parameter("noise", _clouds)
	return sheet


func _keep(thing: Resource, file: String) -> void:
	ResourceSaver.save(thing, SKY + file, ResourceSaver.FLAG_COMPRESS)
	thing.take_over_path(SKY + file)


## Soft clouds that repeat without a seam.
func _make_clouds() -> void:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 12
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.0085
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.52
	var picture: Image = noise.get_seamless_image(512, 512)
	picture.convert(Image.FORMAT_L8)
	picture.generate_mipmaps()
	_clouds = ImageTexture.create_from_image(picture)
	_keep(_clouds, "clouds.res")


func _start() -> void:
	_tool = SurfaceTool.new()
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


## Ends the drawing that _start() began and puts it in the scene.
func _done(title: String, parent: Node = null, sheet: Material = _iron, at: Vector3 = Vector3.ZERO, smooth: bool = false) -> MeshInstance3D:
	if smooth:
		_tool.index()
		_tool.generate_normals()
	else:
		_tool.index()
	var mesh: ArrayMesh = _tool.commit()
	mesh.surface_set_material(0, sheet)
	_keep(mesh, title.to_snake_case() + ".res")
	var piece: MeshInstance3D = _add(MeshInstance3D.new(), title, parent)
	piece.mesh = mesh
	piece.position = at
	return piece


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


## A flat hoop that lies on the ground, or part of one.
func _hoop(inner: float, outer: float, low: float, high: float, color: Color, sides: int = 160, from: float = 0.0, to: float = 1.0, form: Transform3D = Transform3D.IDENTITY) -> void:
	_tool.set_color(color)
	for i: int in sides:
		if (i + 0.5) / sides < from or (i + 0.5) / sides > to:
			continue
		var a: Vector3 = _at(360.0 * i / sides, 1.0)
		var b: Vector3 = _at(360.0 * (i + 1) / sides, 1.0)
		var out: Vector3 = form.basis * (a + b).normalized()
		var up: Vector3 = Vector3.UP
		_quad(form * (a * inner + up * high), form * (b * inner + up * high), form * (b * outer + up * high), form * (a * outer + up * high), form.basis * up)
		_quad(form * (a * inner + up * low), form * (b * inner + up * low), form * (b * outer + up * low), form * (a * outer + up * low), form.basis * -up)
		_quad(form * (a * outer + up * low), form * (b * outer + up * low), form * (b * outer + up * high), form * (a * outer + up * high), out)
		_quad(form * (a * inner + up * low), form * (b * inner + up * low), form * (b * inner + up * high), form * (a * inner + up * high), -out)


static func _at(around: float, away: float) -> Vector3:
	return Vector3(sin(deg_to_rad(around)), 0.0, -cos(deg_to_rad(around))) * away


## A round body along these points, with a width for each. Flat ends stay inside something else.
func _tube(points: Array[Vector3], widths: Array[float], sides: int, color: Color, flat_share: float = 1.0) -> void:
	_tool.set_color(color)
	var rings: Array = []
	var side: Vector3 = Vector3.RIGHT
	for i: int in points.size():
		var way: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		if i == 0 and absf(way.dot(side)) > 0.9:
			side = Vector3.BACK
		side = (side - way * way.dot(side)).normalized()
		var up: Vector3 = way.cross(side)
		var ring: Array[Vector3] = []
		for k: int in sides:
			var turn: float = TAU * k / sides
			ring.append(side * cos(turn) * flat_share + up * sin(turn))
		rings.append(ring)
	for i: int in points.size() - 1:
		for k: int in sides:
			var l: int = (k + 1) % sides
			var corners: Array = [[i, k], [i, l], [i + 1, l], [i, k], [i + 1, l], [i + 1, k]]
			for corner: Array in corners:
				var out: Vector3 = rings[corner[0]][corner[1]]
				_tool.set_normal(out.normalized())
				_tool.add_vertex(points[corner[0]] + out * widths[corner[0]])


# --- the place ---

func _air() -> void:
	var world: WorldEnvironment = _add(WorldEnvironment.new(), "WorldEnvironment")
	var air: Environment = (load("res://scenes/areas/kingdom_environment.tres") as Environment).duplicate()
	air.fog_light_color = Color(0.050, 0.036, 0.105)
	air.fog_depth_begin = 26.0
	air.fog_depth_end = 95.0
	air.fog_density = 0.85
	air.ambient_light_color = Color(0.44, 0.40, 0.72)
	air.ambient_light_energy = 0.62
	air.volumetric_fog_density = 0.0065
	air.volumetric_fog_albedo = Color(0.66, 0.62, 0.86)
	_keep(air, "air.tres")
	world.environment = air
	var finish: Node3D = _add(Node3D.new(), "Finish")
	finish.set_script(load("res://scenes/areas/night_finish.gd"))
	# The night falls in through the hole that the crown made.
	var hole: Vector3 = Vector3(-0.42, 0.80, 0.42).normalized()
	var moon: DirectionalLight3D = _add(DirectionalLight3D.new(), "Moon")
	moon.basis = Basis.looking_at(-hole)
	moon.light_color = Color(0.66, 0.76, 1.0)
	moon.light_energy = 0.95
	moon.light_volumetric_fog_energy = 0.6
	moon.shadow_enabled = true
	moon.shadow_blur = 1.6
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	moon.directional_shadow_max_distance = 55.0
	var rock: ShaderMaterial = _own("captive_vault")
	rock.set_shader_parameter("hole", Vector3.UP)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 120.0
	ball.height = 240.0
	ball.material = rock
	var dome: MeshInstance3D = _add(MeshInstance3D.new(), "Vault")
	dome.mesh = ball
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The light of the stars comes from below: it draws the undersides, and the glass casts no shadow.
	for i: int in 6:
		_light(_at(60.0 * i + 20.0, 11.5) + Vector3.DOWN * 1.6, 11.0, 0.9, Color(0.40, 0.34, 1.0))


func _ground() -> void:
	_start()
	_tool.set_normal(Vector3.UP)
	const RINGS: Array[float] = [0.4, 5.0, 10.0, 15.0, 18.0, EDGE]
	for i: int in 64:
		for k: int in RINGS.size() - 1:
			var a: Vector3 = _at(360.0 * i / 64, 1.0)
			var b: Vector3 = _at(360.0 * (i + 1) / 64, 1.0)
			_tool.set_color(Color.WHITE)
			_quad(a * RINGS[k], b * RINGS[k], b * RINGS[k + 1], a * RINGS[k + 1], Vector3.UP)
	var sheet: ShaderMaterial = _own("captive_sky")
	sheet.set_shader_parameter("radius", GLASS)
	_keep(sheet, "sky.tres")
	_done("Glass", null, sheet).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# What is left of the floor of the court: broken flags around the glass, some of them already sinking in it.
	for row: int in 3:
		var away: float = GLASS - 0.55 + row * 1.25
		var count: int = roundi(TAU * away / 1.7)
		for i: int in count:
			if row == 0 and _chance.randf() < 0.38:
				continue
			var around: float = 360.0 * (i + 0.5 * (row % 2) + _chance.randf_range(-0.12, 0.12)) / count
			var lean: Basis = Basis(Vector3.UP, -deg_to_rad(around) + _chance.randf_range(-0.10, 0.10))
			if row == 0:
				lean = lean * Basis.from_euler(Vector3(_chance.randf_range(-0.05, 0.02), 0.0, _chance.randf_range(-0.03, 0.03)))
			var size: Vector3 = Vector3(TAU * away / count - 0.05, 0.5, _chance.randf_range(0.95, 1.22))
			_box("flag", Transform3D(lean, _at(around, away + _chance.randf_range(-0.15, 0.15)) + Vector3.DOWN * (0.25 - _chance.randf_range(0.015, 0.06))), size, _chance.randf_range(0.55, 1.05))
	# The rock of the hollow goes up around it, until the dark.
	_start()
	const SIDES: int = 120
	const ROWS: int = 20
	for i: int in SIDES:
		for k: int in ROWS - 1:
			var c: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)] as Array[Vector2i]:
				c.append(_rock(360.0 * (corner.x % SIDES) / SIDES, corner.y))
			_tool.set_color(Color.WHITE * _chance.randf_range(0.7, 1.0))
			for at: Vector3 in [c[0], c[2], c[1], c[0], c[3], c[2]] as Array[Vector3]:
				_tool.set_smooth_group(0)
				_tool.add_vertex(at)
	# the light of the night comes in by the hole, but the rock would hold it all
	_done("Hollow", null, _sheets["wall"], Vector3.ZERO, true).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_block(Vector3(0.0, -0.5, 0.0), Vector3(60.0, 1.0, 60.0), 0.0, _floor)


## The wall of the hollow, row by row: the slope first, then the rock leans in until the hole in the roof.
func _rock(around: float, row: int) -> Vector3:
	const SLOPE: Array[float] = [22.2, 23.5, 25.0, 27.0, 29.0, 31.5, 34.0, 37.0]
	if row < SLOPE.size():
		return _hill(around, SLOPE[row])
	const LEAN: Array[Vector2] = [Vector2(39.0, 17.0), Vector2(40.5, 20.5), Vector2(41.0, 24.5), Vector2(40.0, 28.5), Vector2(38.0, 32.0), Vector2(35.0, 35.0), Vector2(31.0, 37.5), Vector2(27.0, 39.0), Vector2(23.0, 40.0), Vector2(19.5, 41.0), Vector2(17.5, 43.0), Vector2(17.0, 47.0)]
	var at: Vector2 = LEAN[row - SLOPE.size()]
	var out: Vector3 = _at(around, 1.0)
	var rough: float = _noise.get_noise_3d(out.x * 34.0, at.y * 1.7, out.z * 34.0) * 5.5 + _noise.get_noise_3d(out.x * 120.0, at.y * 5.0, out.z * 120.0) * 2.0
	return out * (at.x + rough) + Vector3.UP * at.y


func _hill(around: float, away: float) -> Vector3:
	var at: Vector3 = _at(around, away)
	var rise: float = smoothstep(23.0, 40.0, away)
	var rough: float = _noise.get_noise_2d(at.x * 1.6, at.z * 1.6)
	var small: float = _noise.get_noise_2d(at.x * 6.0 + 50.0, at.z * 6.0)
	at.y = -0.06 + rise * 15.0 + smoothstep(22.5, 27.0, away) * (rough * 3.2 + small * 1.1 + 0.5) + maxf(away - 40.0, 0.0) * 1.6
	return at


## The wheels of the lock, sunk in the glass. Each one turns by itself.
func _wheels() -> void:
	var wheels: Node3D = _add(Node3D.new(), "Wheels")
	_wheel("WheelInner", wheels, 6.3, 0.95, 44, 11)
	_wheel("WheelMiddle", wheels, 10.6, 1.25, 84, 12)
	_wheel("WheelOuter", wheels, 15.4, 1.55, 132, 12)
	_draw_signs(wheels)


func _wheel(title: String, parent: Node3D, away: float, wide: float, bars: int, marks: int) -> void:
	_start()
	var inner: float = away - wide * 0.5
	var outer: float = away + wide * 0.5
	_hoop(outer - 0.13, outer, -0.05, 0.05, IRON)
	_hoop(inner, inner + 0.11, -0.05, 0.05, IRON)
	_hoop(outer - 0.20, outer - 0.16, -0.05, 0.022, GOLD)
	# a lattice of thin blades between the two rails, as in the instruments that measure the sky
	var middle: float = away + wide * 0.08
	_hoop(middle - 0.035, middle + 0.035, -0.05, 0.030, GOLD)
	for i: int in bars:
		var around: float = 360.0 * i / bars
		var apart: float = TAU * away / bars
		if _chance.randf() > 0.06:
			for side: float in [-1.0, 1.0]:
				var form: Transform3D = Transform3D(Basis(Vector3.UP, -deg_to_rad(around) + side * atan2(apart * 0.5, wide * 0.5)), _at(around, away))
				_bar(form, Vector3(0.045, 0.05, sqrt(pow(wide - 0.1, 2.0) + apart * apart) * 0.98), IRON)
		# the teeth, one long and two short
		var tooth: float = 0.30 if i % 3 == 0 else 0.15
		_bar(Transform3D(Basis(Vector3.UP, -deg_to_rad(around)), _at(around, outer + tooth * 0.5 - 0.02)), Vector3(0.13 if i % 3 == 0 else 0.08, 0.07, tooth), IRON)
	for i: int in marks:
		var around: float = 360.0 * (i + 0.5) / marks
		var form: Transform3D = Transform3D(Basis(Vector3.UP, -deg_to_rad(around) + PI * 0.25), _at(around, away))
		_bar(form, Vector3(wide * 0.44, 0.09, wide * 0.44), IRON)
		_bar(form, Vector3(wide * 0.36, 0.105, wide * 0.36), GOLD)
		_bar(form, Vector3(wide * 0.26, 0.115, wide * 0.26), IRON)
		_bar(form, Vector3(wide * 0.12, 0.125, wide * 0.12), SIGN)
	_done(title, parent).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Thin gold lines on the glass, between the wheels.
func _draw_signs(parent: Node3D) -> void:
	_start()
	for i: int in SIGNS.size():
		var around: float = 360.0 * (i + 0.35) / SIGNS.size()
		var form: Transform3D = Transform3D(Basis(Vector3.UP, -deg_to_rad(around)).scaled_local(Vector3(0.78, 1.0, 0.62)), _at(around, 13.05))
		var dots: Array = SIGNS[i]["dots"]
		for way: Array in SIGNS[i]["ways"]:
			var a: Vector3 = form * Vector3(dots[way[0]].x, 0.004, dots[way[0]].y)
			var b: Vector3 = form * Vector3(dots[way[1]].x, 0.004, dots[way[1]].y)
			var along: Vector3 = (b - a).normalized()
			_bar(Transform3D(Basis(along.cross(Vector3.UP), Vector3.UP, along), (a + b) * 0.5), Vector3(0.035, 0.008, a.distance_to(b) - 0.34), Color(1.3, 1.0, 0.03, 1.0))
		for dot: Vector2 in dots:
			var at: Vector3 = form * Vector3(dot.x, 0.004, dot.y)
			for turn: float in [0.0, PI * 0.25]:
				_bar(Transform3D(Basis(Vector3.UP, turn), at), Vector3(0.19 - turn * 0.10, 0.012 + turn * 0.002, 0.020), Color(1.0, 0.8, 0.5, 1.0))
				_bar(Transform3D(Basis(Vector3.UP, turn), at), Vector3(0.020, 0.013 + turn * 0.002, 0.19 - turn * 0.10), Color(1.0, 0.8, 0.5, 1.0))
	_done("Signs", parent).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The crown that fell, and in it the cage of bent hoops around the star.
func _cage() -> void:
	_piece(OWN + "crown.res", Vector3(0.0, -0.35, 0.0), 20.0, Vector3(0.80, 0.74, 0.80))
	var form: CylinderShape3D = CylinderShape3D.new()
	form.radius = 4.15
	form.height = 6.0
	var shape: CollisionShape3D = _add(CollisionShape3D.new(), "Crown", _solids)
	shape.shape = form
	shape.position.y = 3.0
	_add(Node3D.new(), "Heart").position = HEART
	var cage: Node3D = _add(Node3D.new(), "Cage")
	cage.position = HEART
	for layer: int in 3:
		_start()
		for i: int in [3, 3, 2][layer] as int:
			var tilt: Basis = Basis.from_euler(Vector3(_chance.randf_range(0.35, 1.35), TAU * (i + _chance.randf() * 0.5) / 3.0, _chance.randf_range(-0.6, 0.6)))
			_bent_hoop(tilt, [2.65, 2.15, 1.60][layer] + i * 0.10, [0.17, 0.13, 0.09][layer], layer != 2 and i == 1)
		_done(["CageOuter", "CageMiddle", "CageInner"][layer], cage)
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(2.0, 2.0)
	card.material = _own("captive_star")
	var star: MeshInstance3D = _add(MeshInstance3D.new(), "Star")
	star.mesh = card
	star.position = HEART
	star.scale = Vector3.ONE * 5.2
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(HEART, 17.0, 3.4, Color(0.56, 0.42, 1.0), true)
	# the shadow of the cage would be a torn stain on the glass
	(_root.get_child(-1) as OmniLight3D).light_specular = 0.25


## Iron forged by hand and bent by the fall: the width and the radius change along it.
func _bent_hoop(tilt: Basis, away: float, wide: float, is_broken: bool) -> void:
	var points: Array[Vector3] = []
	var widths: Array[float] = []
	const PARTS: int = 84
	var shift: float = _chance.randf() * 50.0
	for i: int in PARTS + 1:
		var share: float = float(i) / PARTS
		if is_broken and share > 0.86:
			break
		var turn: float = TAU * share
		var way: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
		var bend: float = _noise.get_noise_2d(way.x * 7.0 + shift, way.z * 7.0) if not is_broken else _noise.get_noise_1d(share * 22.0 + shift)
		points.append(tilt * (way * away * (1.0 + bend * 0.16) + Vector3.UP * bend * 0.75))
		var thin: float = smoothstep(0.0, 0.10, share) * smoothstep(0.86, 0.72, share) if is_broken else 1.0
		widths.append(wide * (0.85 + 0.35 * absf(sin(turn * 3.0 + shift))) * maxf(thin, 0.06))
	_tube(points, widths, 7, Color(0.62, 0.62, 0.0, 1.0), 0.55)


## From the cage to the great ribs, over the heads.
func _chains() -> void:
	var forms: Array[Transform3D] = []
	const LINK: float = 0.40
	for rib: Vector3 in _anchors():
		var out: Vector3 = Vector3(rib.x, 0.0, rib.z).normalized()
		var from: Vector3 = HEART + out * 2.75 + Vector3.UP * 0.5
		var count: int = ceili(from.distance_to(rib) * 1.03 / LINK)
		for i: int in count:
			var here: Vector3 = _hang(from, rib, float(i) / count)
			var next: Vector3 = _hang(from, rib, float(i + 1) / count)
			var way: Vector3 = (next - here).normalized()
			var side: Vector3 = way.cross(Vector3.UP).normalized()
			forms.append(Transform3D(Basis(side, way.cross(side), way).rotated(way, PI * 0.5 * (i % 2) + 0.35), (here + next) * 0.5))
	_start()
	var points: Array[Vector3] = []
	var widths: Array[float] = []
	for i: int in 13:
		var turn: float = TAU * i / 12.0
		points.append(Vector3(sin(turn) * 0.145, 0.0, cos(turn) * 0.16 + signf(cos(turn)) * 0.09 * minf(absf(cos(turn)) * 3.0, 1.0)))
		widths.append(0.052)
	_tube(points, widths, 6, IRON)
	_tool.index()
	var link: ArrayMesh = _tool.commit()
	link.surface_set_material(0, _iron)
	_keep(link, "link.res")
	# without a window the engine does not keep the places of a MultiMesh: the scene has them, and LobbyHeaven hangs the links
	_root.set("links", forms)


static func _hang(from: Vector3, to: Vector3, share: float) -> Vector3:
	return from.lerp(to, share) + Vector3.DOWN * sin(PI * share) * 1.5


## The points of the ribs that hold the chains.
func _anchors() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for around: float in [8.0, 56.0, 98.0, 146.0, 196.0, 238.0, 284.0, 326.0] as Array[float]:
		points.append(_at(around, 23.2) + Vector3.UP * 9.2)
	return points


func _rib_bone(foot: Vector3, middle: Vector3, tip: Vector3, wide: float, sides: int = 9) -> void:
	var points: Array[Vector3] = []
	var widths: Array[float] = []
	var shift: float = _chance.randf() * 90.0
	for i: int in 23:
		var share: float = i / 22.0
		var at: Vector3 = foot.lerp(middle, share).lerp(middle.lerp(tip, share), share)
		points.append(at + Vector3(_noise.get_noise_1d(share * 30.0 + shift), 0.0, _noise.get_noise_1d(share * 30.0 + shift + 40.0)) * wide * 0.9)
		# knots along it, and a point at the end
		widths.append(wide * (1.0 - pow(share, 2.2)) * (0.86 + 0.26 * absf(_noise.get_noise_1d(share * 75.0 + shift + 9.0)) + 0.10 * sin(share * 34.0)) + 0.015)
	_tube(points, widths, sides, Color(_chance.randf_range(0.75, 1.1), 0.0, 0.0, 0.0), 0.72)


## Ribs of something that was as great as the hollow. The big ones hold the chains; thorns and smaller ones close what is between them.
func _bones() -> void:
	_start()
	for anchor: Vector3 in _anchors():
		var out: Vector3 = Vector3(anchor.x, 0.0, anchor.z).normalized()
		_rib_bone(out * 25.6 + Vector3.DOWN * 0.8, out * 30.5 + Vector3.UP * 10.0, out * 20.6 + Vector3.UP * 12.4, 0.85, 12)
		# an iron collar where the chain is tied
		_tube([anchor - out * 0.6 + Vector3.DOWN * 0.05, anchor + out * 1.6 + Vector3.UP * 0.1] as Array[Vector3], [0.16, 0.22] as Array[float], 8, IRON)
	for i: int in 74:
		var around: float = 360.0 * (i + _chance.randf_range(-0.4, 0.4)) / 74.0
		var is_open: bool = false
		for id: StringName in PLACES:
			is_open = is_open or absf(angle_difference(deg_to_rad(around), deg_to_rad(PLACES[id]))) < deg_to_rad(8.0)
		var away: float = _chance.randf_range(24.2, 28.5) if is_open else _chance.randf_range(22.5, 26.5)
		var tall: float = _chance.randf_range(1.6, 5.4) * (1.25 if is_open else 1.0)
		var side: float = _chance.randf_range(-1.4, 1.4)
		var out: Vector3 = _at(around, 1.0)
		var foot: Vector3 = _hill(around, away) + Vector3.DOWN * 0.5
		var across: Vector3 = out.cross(Vector3.UP) * side
		_rib_bone(foot, foot + out * tall * 0.35 + Vector3.UP * tall * 0.8 + across * 0.3, foot - out * tall * 0.30 + Vector3.UP * tall * 1.15 + across, 0.10 + tall * 0.055, 7)
	_done("Bones")
	# Dead trees whose roots went after the sky, and the giant that did not get out.
	var trees: Array[Array] = [[20.0, 28.0, 1.0], [50.0, 29.0, 1.15], [97.0, 28.0, 0.95], [133.0, 27.0, 1.1], [160.0, 29.0, 1.2], [186.0, 27.5, 0.95], [212.0, 29.0, 1.1], [243.0, 27.0, 1.0], [283.0, 28.0, 1.15], [322.0, 28.5, 1.2], [350.0, 29.0, 1.1], [5.0, 33.0, 1.3], [66.0, 34.0, 1.3], [300.0, 34.0, 1.3], [225.0, 34.0, 1.2]]
	for i: int in trees.size():
		var at: Vector3 = _hill(trees[i][0], trees[i][1])
		_piece(["dead_tree_a", "dead_tree_b", "dead_tree_c", "dead_tree_d"][i % 4], at + Vector3.DOWN * 1.5, i * 77.0, Vector3.ONE * trees[i][2])
	# the same rock as in the hunt, but of the color of the hollow
	var dark: Array[ShaderMaterial] = []
	for title: String in ["namaqualand_cliff_01", "rock_face_01"] as Array[String]:
		var sheet: ShaderMaterial = ((load(MESHES + title + ".res") as Mesh).surface_get_material(0) as ShaderMaterial).duplicate()
		sheet.set_shader_parameter("tint", Vector3(0.26, 0.26, 0.31))
		sheet.set_shader_parameter("moss", 0.0)
		_keep(sheet, title + ".tres")
		dark.append(sheet)
	for i: int in 26:
		var around: float = 360.0 * (i + _chance.randf_range(-0.3, 0.3)) / 26.0
		var at: Vector3 = _hill(around, _chance.randf_range(25.5, 30.0))
		var rock: MeshInstance3D = _piece(["namaqualand_cliff_01", "rock_face_01"][i % 2], at + Vector3.DOWN * 1.9, -around + _chance.randf_range(-20.0, 20.0), Vector3.ONE * _chance.randf_range(0.8, 1.35))
		rock.set_surface_override_material(0, dark[i % 2])
	_piece("colossus_hand", _at(338.0, 16.9) + Vector3.DOWN * 0.7, 200.0, Vector3.ONE * 1.35, Vector3(-14.0, 0.0, 8.0))
	_block(_at(338.0, 16.9) + Vector3.UP * 1.5, Vector3(2.2, 4.0, 1.9), 200.0)
	_piece("colossus_head", _hill(212.0, 23.6) + Vector3.DOWN * 1.5, -200.0, Vector3.ONE * 1.25, Vector3(-18.0, 0.0, 20.0))


## A great hoop of iron, upright in the claws of two ribs. The hunt is on the other side.
func _gate() -> void:
	var gate: Node3D = _add(Node3D.new(), "Gate")
	gate.position = _at(GATE, 20.2)
	gate.rotation_degrees.y = -GATE
	var up: Transform3D = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 3.15, 0.0))
	_start()
	_hoop(2.72, 3.10, -0.24, 0.24, IRON, 72, 0.0, 1.0, up)
	_hoop(2.80, 2.92, -0.28, 0.28, GOLD, 72, 0.0, 1.0, up)
	for i: int in 24:
		var turn: Basis = Basis(Vector3.BACK, TAU * i / 24.0)
		_bar(Transform3D(turn, up.origin + turn * Vector3.UP * 3.16), Vector3(0.34 if i % 6 else 0.62, 0.24 if i % 6 else 0.70, 0.34), IRON)
	for side: float in [-1.0, 1.0]:
		_rib_bone(Vector3(side * 3.0, -0.6, 0.35), Vector3(side * 5.4, 4.6, 0.3), Vector3(side * 1.0, 7.4, -0.1), 0.52, 11)
		_rib_bone(Vector3(side * 2.1, -0.5, -0.5), Vector3(side * 4.9, 2.0, -0.6), Vector3(side * 2.5, 4.6, -0.35), 0.30, 9)
	_done("GateFrame", gate)
	_start()
	_hoop(2.44, 2.62, -0.07, 0.07, IRON, 72, 0.0, 1.0, Transform3D(up.basis, Vector3.ZERO))
	for i: int in 16:
		var turn: Basis = Basis(Vector3.BACK, TAU * i / 16.0)
		_bar(Transform3D(turn, turn * Vector3.UP * 2.42), Vector3(0.10, 0.34 if i % 4 else 0.62, 0.10), GOLD if i % 4 else SIGN)
	_done("GateWheel", gate, _iron, up.origin)
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(5.4, 5.4)
	card.material = _own("captive_gate")
	var veil: MeshInstance3D = _add(MeshInstance3D.new(), "Veil", gate)
	veil.mesh = card
	veil.position = up.origin
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(_at(GATE, 18.6) + Vector3.UP * 3.0, 11.0, 3.0, Color(0.52, 0.66, 1.0))
	_block(_at(GATE, 20.4) + Vector3.UP * 2.0, Vector3(7.0, 4.0, 1.0), -GATE)
	for side: float in [-1.0, 1.0]:
		_brazier(_at(GATE + side * 14.5, 19.2), 1.15, 3.0)


func _shops() -> void:
	var stands: Dictionary[StringName, Vector3] = {}
	var turns: Dictionary[StringName, float] = {}
	for id: StringName in PLACES:
		# the smith and his anvil stand in front of the forge (LobbyFolk), and the hero in front of them
		stands[id] = _at(PLACES[id], 17.6 if id == &"portal" else 16.5 if id == &"forge" else 17.4)
		turns[id] = -PLACES[id]
	_root.set("stands", stands)
	_root.set("turns", turns)
	for id: StringName in [&"merchant", &"forge", &"board"] as Array[StringName]:
		var around: float = PLACES[id]
		if id != &"forge":
			_piece(OWN + "%s.res" % id, _at(around, 20.3), -around)
		_block(_at(around, 20.4) + Vector3.UP * 1.5, Vector3(5.0 if id != &"board" else 4.0, 3.0, 1.8), -around)
		_light(_at(around, 18.2) + Vector3.UP * 3.2, 8.5, 1.7, Color(1.0, 0.66, 0.38))
	_brazier(_at(PLACES[&"merchant"] - 12.0, 19.6), 1.2)
	_brazier(_at(PLACES[&"board"] - 14.0, 19.7), 1.1)
	_brazier(_at(PLACES[&"forge"] - 13.5, 19.6), 1.2)
	_brazier(_at(PLACES[&"mirror"] - 15.0, 19.7), 1.1)
	_brazier(_at(PLACES[&"mirror"] + 15.0, 19.6), 1.1)
	_brazier(_at(146.0, 19.6), 1.25)
	_brazier(_at(196.0, 19.6), 1.25)
	_brazier(_at(224.0, 19.7), 1.1)
	for spot: Array in [[92.0, 19.8, "old_barrel"], [93.5, 20.6, "old_crates"], [250.0, 20.5, "broken_crate"], [352.0, 20.2, "broken_knight"], [208.0, 20.3, "broken_knight"], [168.0, 20.4, "graves_chained"], [172.0, 20.6, "graves_slab"], [274.5, 20.0, "old_crates"]]:
		_piece(spot[2], _at(spot[0], spot[1]), -float(spot[0]) + _chance.randf_range(-30.0, 30.0), Vector3.ONE * (0.75 if spot[2] == "broken_knight" else 1.0))
		_block(_at(spot[0], spot[1]) + Vector3.UP * 0.7, Vector3(1.1, 1.4, 1.1), -float(spot[0]))


## Nobody walks past it, and the camera stays inside too.
func _edge() -> void:
	const SIDES: int = 40
	for i: int in SIDES:
		var around: float = 360.0 / SIDES * i
		_block(_at(around, EDGE + 0.5) + Vector3.UP * 7.0, Vector3(TAU * EDGE / SIDES + 0.6, 18.0, 1.0), -around)
