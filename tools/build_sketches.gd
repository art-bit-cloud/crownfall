extends SceneTree
## Builds the two sketches of the new square, only with pieces that the game already has and provisional stone.
## Usage: godot --headless --path . -s res://tools/build_sketches.gd

const MESHES: String = "res://assets/map/meshes/"
const OWN: String = "res://assets/map/lobby/"
const FIRE_LIGHT: Color = Color(1.0, 0.56, 0.25)
const COLUMN: float = 0.5

## Where the meshes of this drawing go.
var _out: String = "res://assets/map/sketch/"
var _script: String = "res://scenes/areas/lobby_sketch.gd"
var _root: Node3D
var _title: String
var _pieces: Node3D
var _solids: StaticBody3D
var _floor: StaticBody3D
var _noise: FastNoiseLite = FastNoiseLite.new()
var _chance: RandomNumberGenerator = RandomNumberGenerator.new()
## Half of the width kept flat for the carpet around x = 0, and the flags already laid: {area, form, high}.
var _lane: float = 0.0
## Middle of the lane at this z, when it is not a straight one at x = 0.
var _bend: Callable = Callable()
var _laid: Array[Dictionary] = []
var _tools: Dictionary[String, SurfaceTool] = {}
var _sheets: Dictionary[String, Material] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	_noise.seed = 7
	_noise.frequency = 0.09
	_sheets = {
		"wall": _stone("rock_wall_08", 0.30, Vector3(0.62, 0.63, 0.67), 0.35, 0.8),
		"trim": _stone("rock_wall_08", 0.55, Vector3(0.80, 0.79, 0.80), 0.20, 0.45),
		"flag": _stone("brown_mud_02", 0.34, Vector3(0.62, 0.64, 0.70), 0.30, 0.7),
	}
	_build()
	quit()


func _build() -> void:
	_cathedral()
	_courtyard()


# --- what both share ---

func _stone(picture: String, scale: float, tint: Vector3, moss: float, relief: float) -> ShaderMaterial:
	var sheet: ShaderMaterial = ShaderMaterial.new()
	sheet.shader = load("res://scenes/areas/shaders/sketch_stone.gdshader")
	for pair: Array in [["map_a", load("res://assets/textures/map/%s_a.png" % picture)], ["map_b", load("res://assets/textures/map/%s_b.png" % picture)],
			["scale", scale], ["tint", tint], ["moss", moss], ["relief", relief], ["saturation", 0.3]]:
		sheet.set_shader_parameter(pair[0], pair[1])
	return sheet


func _open(title: String, born: Vector3) -> void:
	_title = title
	_chance.seed = 41
	_lane = 0.0
	_bend = Callable()
	_laid.clear()
	_root = Node3D.new()
	_root.name = "Lobby"
	_root.set_script(load(_script))
	_root.set("born", born)
	_pieces = _add(Node3D.new(), "Pieces")
	_solids = _add(StaticBody3D.new(), "Solids")
	_solids.collision_layer = 1 | 64
	_solids.collision_mask = 0
	_floor = _add(StaticBody3D.new(), "Floor")
	_floor.collision_layer = 1 | 64
	_floor.collision_mask = 0
	_tools.clear()
	for key: String in _sheets:
		_tools[key] = SurfaceTool.new()
		_tools[key].begin(Mesh.PRIMITIVE_TRIANGLES)


func _close() -> void:
	for key: String in _tools:
		var mesh: ArrayMesh = _tools[key].commit()
		if mesh.get_surface_count() == 0:
			continue
		mesh.surface_set_material(0, _sheets[key])
		var path: String = _out + "%s_%s.res" % [_title, key]
		ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		mesh.take_over_path(path)
		(_add(MeshInstance3D.new(), key.capitalize()) as MeshInstance3D).mesh = mesh
	var scene: PackedScene = PackedScene.new()
	scene.pack(_root)
	print(_title, " ", error_string(ResourceSaver.save(scene, "res://scenes/areas/lobby_%s.tscn" % _title)))
	_root.free()


func _add(node: Node, title: String, parent: Node = null) -> Node:
	node.name = title
	(parent if parent != null else _root).add_child(node, true)
	node.owner = _root
	return node


func _sky(to_moon: Vector3, haze: Color, near: float, far: float, power: float) -> void:
	var world: WorldEnvironment = _add(WorldEnvironment.new(), "WorldEnvironment")
	var air: Environment = (load("res://scenes/areas/kingdom_environment.tres") as Environment).duplicate()
	air.fog_light_color = haze
	air.fog_depth_begin = near
	air.fog_depth_end = far
	air.fog_density = 0.9
	air.ambient_light_color = Color(0.42, 0.47, 0.62)
	air.ambient_light_energy = 0.95
	air.volumetric_fog_density = 0.0075
	ResourceSaver.save(air, _out + _title + "_air.tres")
	air.take_over_path(_out + _title + "_air.tres")
	world.environment = air
	var finish: Node3D = _add(Node3D.new(), "Finish")
	finish.set_script(load("res://scenes/areas/night_finish.gd"))
	var moon: DirectionalLight3D = _add(DirectionalLight3D.new(), "Moon")
	moon.basis = Basis.looking_at(-to_moon.normalized())
	moon.light_color = Color(0.66, 0.77, 1.0)
	moon.light_energy = power
	moon.light_volumetric_fog_energy = 0.7
	moon.shadow_enabled = true
	moon.shadow_blur = 1.4
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon.directional_shadow_max_distance = 90.0
	var sky: ShaderMaterial = ShaderMaterial.new()
	sky.shader = load("res://scenes/areas/shaders/sky.gdshader")
	sky.set_shader_parameter("panorama", load("res://assets/textures/map/sky.png"))
	sky.set_shader_parameter("moon", load("res://assets/textures/map/moon.png"))
	sky.set_shader_parameter("moon_direction", to_moon.normalized())
	sky.set_shader_parameter("moon_radius", 0.105)
	sky.set_shader_parameter("turn", 0.79)
	sky.set_shader_parameter("brightness", 0.85)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 420.0
	ball.height = 840.0
	ball.material = sky
	var dome: MeshInstance3D = _add(MeshInstance3D.new(), "Sky")
	dome.mesh = ball
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.extra_cull_margin = 500.0
	# The wild ground outside.
	var plain: PlaneMesh = PlaneMesh.new()
	plain.size = Vector2(300.0, 300.0)
	plain.material = load("res://assets/map/materials/ground_far.tres")
	var land: MeshInstance3D = _add(MeshInstance3D.new(), "Land")
	land.mesh = plain
	land.position.y = -0.6


func _light(at: Vector3, reach: float, power: float, color: Color = FIRE_LIGHT, shadow: bool = false) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.position = at
	light.omni_range = reach
	light.light_energy = power
	light.light_color = color
	light.omni_attenuation = 1.1
	light.light_volumetric_fog_energy = 1.3
	light.shadow_enabled = shadow
	light.shadow_blur = 2.0
	_add(light, "Fire")


func _piece(path: String, at: Vector3, turn: float = 0.0, size: Vector3 = Vector3.ONE, tilt: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = load(path if path.begins_with("res://") else MESHES + path + ".res")
	piece.position = at
	piece.basis = Basis(Vector3.UP, deg_to_rad(turn)) * Basis.from_euler(tilt * PI / 180.0) * Basis.from_scale(size)
	return _add(piece, path.get_file().get_basename(), _pieces)


func _block(at: Vector3, size: Vector3, turn: float = 0.0, body: StaticBody3D = null, tilt: float = 0.0) -> void:
	var form: BoxShape3D = BoxShape3D.new()
	form.size = size
	var shape: CollisionShape3D = _add(CollisionShape3D.new(), "Block", body if body != null else _solids)
	shape.shape = form
	shape.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)) * Basis(Vector3.RIGHT, tilt), at)


func _brazier(at: Vector3, size: float = 1.3, power: float = 3.0) -> void:
	_piece("brazier", at, 0.0, Vector3.ONE * size).add_to_group(&"fires", true)
	# far away the flame would lose its shape
	_piece("brazier1", at, 0.0, Vector3.ONE * size).lod_bias = 128.0
	_light(at + Vector3.UP * 2.6, 11.0, power)
	_block(at + Vector3.UP, Vector3(1.4, 2.0, 1.4))


## A box in one of the stones, with a tone of its own.
func _box(key: String, form: Transform3D, size: Vector3, tone: float = 1.0) -> void:
	var tool: SurfaceTool = _tools[key]
	tool.set_color(Color(tone, tone, tone))
	var half: Vector3 = size * 0.5
	for axis: int in 3:
		for sign: float in [-1.0, 1.0]:
			var out: Vector3 = Vector3.ZERO
			out[axis] = sign
			var u: Vector3 = Vector3.ZERO
			u[(axis + 1) % 3] = half[(axis + 1) % 3]
			var v: Vector3 = Vector3.ZERO
			v[(axis + 2) % 3] = half[(axis + 2) % 3] * sign
			var middle: Vector3 = out * half[axis]
			tool.set_normal((form.basis * out).normalized())
			for corner: Vector3 in [middle - u - v, middle + u + v, middle + u - v, middle - u - v, middle - u + v, middle + u + v] as Array[Vector3]:
				tool.add_vertex(form * corner)


func _at_box(key: String, at: Vector3, size: Vector3, tone: float = 1.0, turn: float = 0.0) -> void:
	_box(key, Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at), size, tone)


func _prism(key: String, at: Vector3, radius: float, height: float, sides: int = 8, tone: float = 1.0, top_radius: float = -1.0) -> void:
	var tool: SurfaceTool = _tools[key]
	tool.set_color(Color(tone, tone, tone))
	var upper: float = radius if top_radius < 0.0 else top_radius
	for i: int in sides:
		var a: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 0.5) / sides)
		var b: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1.5) / sides)
		var lift: Vector3 = Vector3.UP * height
		tool.set_normal((a + b).normalized())
		for corner: Vector3 in [a * radius, b * upper + lift, b * radius, a * radius, a * upper + lift, b * upper + lift] as Array[Vector3]:
			tool.add_vertex(at + corner)
		tool.set_normal(Vector3.UP)
		for corner: Vector3 in [lift, b * upper + lift, a * upper + lift] as Array[Vector3]:
			tool.add_vertex(at + corner)


## A pier of the kind that carries vaults: a heart with thin shafts around, a foot and a head.
func _pier(at: Vector3, height: float, size: float = 1.0, body: bool = true) -> void:
	for step: int in 3:
		_at_box("trim", at + Vector3.UP * (0.18 + step * 0.32), Vector3(2.5 - step * 0.35, 0.36, 2.5 - step * 0.35) * Vector3(size, 1.0, size), 0.75 + 0.08 * step)
	_prism("trim", at, 0.72 * size, height, 8, 0.72)
	for i: int in 8:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0)
		_prism("trim", at + way * 0.74 * size, (0.26 if i % 2 == 0 else 0.17) * size, height, 6, 0.95)
	for ring: float in [height * 0.45, height - 0.5]:
		_prism("trim", at + Vector3.UP * ring, 1.08 * size, 0.4, 8, 0.9, 1.22 * size)
	if body:
		_block(at + Vector3.UP * 5.0, Vector3(1.9 * size, 10.0, 1.9 * size))


## Height of a pointed arch at this distance from its middle.
func _point(away: float, half: float, spring: float, apex: float) -> float:
	var rise: float = apex - spring
	var radius: float = (half * half + rise * rise) / (2.0 * half)
	return spring + sqrt(maxf(radius * radius - pow(absf(away) + radius - half, 2.0), 0.0))


## The rib along a pointed arch. from and to: 0 is the left foot, 1 the right one; less than that is a broken arch.
func _rib(middle: Vector3, turn: float, half: float, spring: float, apex: float, thick: float, deep: float, from: float = 0.0, to: float = 1.0) -> void:
	var form: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), middle)
	const PARTS: int = 26
	for i: int in PARTS:
		var share: float = (i + 0.5) / PARTS
		if share < from or share > to:
			continue
		var ends: Array[Vector2] = []
		for k: int in 2:
			# more points near the feet, where the arch goes up
			var away: float = -cos(PI * (i + k) / PARTS) * half
			ends.append(Vector2(away, _point(away, half, spring, apex)))
		var way: Vector2 = ends[1] - ends[0]
		var here: Vector2 = (ends[0] + ends[1]) * 0.5
		var lean: Basis = Basis(Vector3.BACK, way.angle())
		var is_end: bool = (from > 0.0 and share - from < 0.05) or (to < 1.0 and to - share < 0.05)
		_box("trim", form * Transform3D(lean, Vector3(here.x, here.y, 0.0)), Vector3(way.length() + thick * 0.25, thick * (0.7 if is_end else 1.0), deep), 0.72 + 0.2 * _chance.randf())


## A wall from a to b (x, z), with pointed openings: {at, half, sill, spring, apex}. The top is broken by ragged metres.
func _wall(a: Vector2, b: Vector2, base: float, top: float, thick: float, openings: Array[Dictionary] = [], ragged: float = 2.0, framed: bool = true) -> void:
	var way: Vector2 = b - a
	var turn: float = -rad_to_deg(way.angle())
	var form: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(a.x, 0.0, a.y))
	var count: int = roundi(way.length() / COLUMN)
	var wide: float = way.length() / count
	var blocked_from: int = -1
	for i: int in count + 1:
		var is_blocked: bool = false
		if i < count:
			var along: float = (i + 0.5) * wide
			var world: Vector3 = form * Vector3(along, 0.0, 0.0)
			var rough: float = _noise.get_noise_2d((world.x + world.z) * 2.6, base + a.x) + 0.22 * _noise.get_noise_2d(floorf(along / 1.5) * 31.0, a.y)
			var here: float = top + clampf(rough * 1.8 - 0.35, -1.0, 0.35) * ragged
			var parts: Array[Vector2] = [Vector2(base, here)]
			for gap: Dictionary in openings:
				var off: float = along - gap["at"]
				if absf(off) >= gap["half"]:
					continue
				var hole: Vector2 = Vector2(gap["sill"], _point(off, gap["half"], gap["spring"], gap["apex"]))
				var left: Array[Vector2] = []
				for part: Vector2 in parts:
					if hole.y <= part.x or hole.x >= part.y:
						left.append(part)
						continue
					if hole.x > part.x:
						left.append(Vector2(part.x, hole.x))
					if hole.y < part.y:
						left.append(Vector2(hole.y, part.y))
				parts = left
			for part: Vector2 in parts:
				_box("wall", form * Transform3D(Basis.IDENTITY, Vector3(along, (part.x + part.y) * 0.5, 0.0)), Vector3(wide, part.y - part.x, thick), 0.9)
				is_blocked = is_blocked or part.x < base + 1.2 and part.y > base + 0.9
		if is_blocked and blocked_from < 0:
			blocked_from = i
		elif not is_blocked and blocked_from >= 0:
			var middle: Vector3 = form * Vector3((blocked_from + i) * 0.5 * wide, base + 5.0, 0.0)
			_block(middle, Vector3((i - blocked_from) * wide, 10.0, thick), turn)
			blocked_from = -1
	if not framed:
		return
	for gap: Dictionary in openings:
		if gap["apex"] > top:
			continue
		_rib(form * Vector3(gap["at"], 0.0, 0.0), turn, gap["half"], gap["spring"], gap["apex"], 0.42, thick + 0.35)
		if gap["sill"] > base + 1.0:
			_box("trim", form * Transform3D(Basis.IDENTITY, Vector3(gap["at"], gap["sill"], 0.0)), Vector3(gap["half"] * 2.0 + 0.5, 0.35, thick + 0.4), 0.9)
			for bar: int in maxi(int(gap["half"]) - 1, 1):
				var off: float = (bar + 1.0) / (maxi(int(gap["half"]) - 1, 1) + 1.0) * 2.0 - 1.0
				var tall: float = _point(off * gap["half"], gap["half"], gap["spring"], gap["apex"]) - gap["sill"]
				if _chance.randf() < 0.3:
					tall *= 0.45
				_box("trim", form * Transform3D(Basis.IDENTITY, Vector3(gap["at"] + off * gap["half"], gap["sill"] + tall * 0.5, 0.0)), Vector3(0.2, tall, 0.28), 0.8)


## Big flagstones, each with its own tone, height and lean; some are gone. Under them there is earth and a flat place to walk.
func _flags(area: Rect2, level: float, crater: Vector3 = Vector3.ZERO, size: float = 1.7, lost: float = 0.05) -> void:
	_at_box("flag", Vector3(area.get_center().x, level - 0.42, area.get_center().y), Vector3(area.size.x, 0.5, area.size.y), 0.28) if crater.z <= 0.0 else _under(area, level, crater)
	_block(Vector3(area.get_center().x, level - 0.5, area.get_center().y), Vector3(area.size.x, 1.0, area.size.y), 0.0, _floor)
	var z: float = area.position.y
	while z < area.end.y - 0.05:
		var deep: float = minf(size * _chance.randf_range(0.8, 1.15), area.end.y - z)
		if area.end.y - z - deep < 0.5:
			deep = area.end.y - z
		var x: float = area.position.x
		while x < area.end.x - 0.05:
			var wide: float = minf(size * _chance.randf_range(0.7, 1.7), area.end.x - x)
			if area.end.x - x - wide < 0.5:
				wide = area.end.x - x
			var middle: Vector2 = Vector2(x + wide * 0.5, z + deep * 0.5)
			var away: float = middle.distance_to(Vector2(crater.x, crater.y)) - crater.z if crater.z > 0.0 else 99.0
			var is_lane: bool = _lane > 0.0 and x < maxf(_middle(z), _middle(z + deep)) + _lane and x + wide > minf(_middle(z), _middle(z + deep)) - _lane
			var is_there: bool = _chance.randf() > lost
			if away > 0.0 and (is_there or is_lane):
				# the fall lifted what was near it
				var lift: float = 0.35 * smoothstep(3.0, 0.0, away) * _chance.randf()
				var lean: Basis = Basis.from_euler(Vector3(_chance.randf_range(-1, 1), 0.0, _chance.randf_range(-1, 1)) * (0.008 + 0.16 * smoothstep(3.0, 0.0, away)))
				var tone: float = _chance.randf_range(0.5, 1.0) * lerpf(0.4, 1.0, smoothstep(0.0, 5.0, away))
				var high: float = lift + _chance.randf_range(-0.03, 0.02)
				if is_lane:
					# The carpet goes over it, and the feet over the carpet: this one stays a little lower.
					high = _chance.randf_range(-0.045, -0.028)
					lean = Basis.from_euler(Vector3(_chance.randf_range(-1, 1), 0.0, _chance.randf_range(-1, 1)) * 0.005)
				var form: Transform3D = Transform3D(lean, Vector3(middle.x, level - 0.15 + high, middle.y))
				_box("flag", form, Vector3(wide - 0.05, 0.3, deep - 0.05), tone)
				if is_lane:
					_laid.append({"area": Rect2(x, z, wide, deep), "form": form, "level": level})
			x += wide
		z += deep


## The earth under the flags, open where the crater is.
func _under(area: Rect2, level: float, crater: Vector3) -> void:
	const CELL: float = 1.0
	for j: int in int(area.size.y / CELL):
		for i: int in int(area.size.x / CELL):
			var at: Vector2 = area.position + Vector2(i + 0.5, j + 0.5) * CELL
			if at.distance_to(Vector2(crater.x, crater.y)) > crater.z - 1.6:
				_at_box("flag", Vector3(at.x, level - 0.42, at.y), Vector3(CELL, 0.5, CELL), 0.28)


## Steps that go up to the north from z = start, with a ramp to walk on.
func _steps(middle: float, start: float, base: float, wide: float, count: int, rise: float = 0.3, run: float = 0.5, turn: float = 0.0, pivot: Vector3 = Vector3.ZERO) -> void:
	var form: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), pivot)
	for i: int in count:
		var x: float = -wide * 0.5
		while x < wide * 0.5 - 0.05:
			var part: float = minf(_chance.randf_range(1.2, 2.6), wide * 0.5 - x)
			var top: float = base + rise * (i + 1) + _chance.randf_range(-0.02, 0.01)
			var deep: float = run * (count - i) if x < -wide * 0.5 + 0.01 or x + part > wide * 0.5 - 0.05 else run * 1.6
			_box("flag", form * Transform3D(Basis.IDENTITY, Vector3(middle + x + part * 0.5, top - rise * 0.5 - (0.6 if deep > run * 1.7 else 0.0), start - run * i - deep * 0.5)), Vector3(part - 0.03, rise + (1.2 if deep > run * 1.7 else 0.0), deep), _chance.randf_range(0.55, 1.0))
			x += part
	var long: float = Vector2(run * count, rise * count).length()
	var slope: float = atan2(rise * count, run * count)
	var shape_at: Vector3 = Vector3(middle, base + rise * count * 0.5, start - run * count * 0.5) + Vector3(0.0, -0.5 * cos(slope), 0.5 * -sin(slope)) * 1.0
	_block(form * shape_at, Vector3(wide, 1.0, long + 0.3), turn, _floor, slope)


func _middle(z: float) -> float:
	return _bend.call(z) if _bend.is_valid() else 0.0


## The top of the flags at this place of the lane.
func _stone_at(at: Vector2, level: float) -> float:
	for flag: Dictionary in _laid:
		if flag["level"] == level and (flag["area"] as Rect2).has_point(at):
			var form: Transform3D = flag["form"]
			var up: Vector3 = form.basis.y
			var top: Vector3 = form * Vector3(0.0, 0.15, 0.0)
			return top.y - ((at.x - top.x) * up.x + (at.y - top.z) * up.z) / up.y
	return level - 0.035


## The carpet, from the door to the altar, laid on the flags and on the steps. crater: x, z and radius of what burnt it.
func _carpet(from: float, to: float, stairs: Dictionary, crater: Vector3) -> void:
	var rows: Array[Vector3] = []
	_flat_rows(rows, from, stairs["start"] + 0.06, 0.0)
	_step_rows(rows, stairs["start"], 0.0, stairs["count"], stairs["rise"], stairs["run"])
	_flat_rows(rows, stairs["start"] - stairs["run"] * stairs["count"] - 0.08, to, stairs["rise"] * stairs["count"])
	_cloth(rows, crater, [[Vector2(-1.9, 18.1), Vector2(0.5, 17.0), 0.20], [Vector2(1.9, 27.6), Vector2(0.9, 27.9), 0.16], [Vector2(-1.8, 34.9), Vector2(-1.0, 35.1), 0.13]],
		[37.2, 31.7, 24.4, 21.1, 14.6, -7.6, -18.1], [[Vector2(1.1, crater.y + 5.2), Vector2(0.5, -1.0)], [Vector2(1.1, crater.y - 5.1), Vector2(0.55, 1.0)]])


## Rows of the cloth are z, height, and 1 on steps (there the height is given; elsewhere it is the level of the flags to ask).
func _flat_rows(rows: Array[Vector3], from: float, to: float, level: float) -> void:
	var z: float = from
	while z > to:
		rows.append(Vector3(z, level, 0.0))
		z -= 0.1


## Steps that go up to the north from z = start, or that come down to z = start when down.
func _step_rows(rows: Array[Vector3], start: float, base: float, count: int, rise: float, run: float, down: bool = false) -> void:
	for k: int in count:
		var i: int = count - 1 - k if down else k
		var front: float = start + run * i * (1.0 if down else -1.0)
		var low: float = base + rise * i + 0.012
		var high: float = low + rise
		var points: Array[Vector2] = [Vector2(0.035, low + 0.01), Vector2(0.030, low + 0.10), Vector2(0.030, low + 0.20), Vector2(0.024, high - 0.02), Vector2(0.0, high), Vector2(-0.1, high), Vector2(-0.2, high), Vector2(-0.3, high), Vector2(-0.4, high)]
		if down:
			points.reverse()
		for point: Vector2 in points:
			rows.append(Vector3(front + point.x * (-1.0 if down else 1.0), point.y, 1.0))


## tears: from the rim to the point where each one ends, and its width. creases: z of each. folds: a point and the way out, for tips that turned over.
func _cloth(rows: Array[Vector3], crater: Vector3, tears: Array[Array], creases: Array[float], folds: Array[Array]) -> void:
	const HALF: float = 1.5
	const COLUMNS: int = 32
	const THICK: float = 0.025
	const SHEETS: int = 4
	var from: float = rows[0].x
	var to: float = rows[-1].x
	var points: PackedVector3Array = []
	var marks: PackedVector2Array = []
	var colors: PackedColorArray = []
	var length: float = 0.0
	for j: int in rows.size():
		var row: Vector3 = rows[j]
		if j > 0:
			length += Vector2(row.x - rows[j - 1].x, row.y - rows[j - 1].y).length()
		for i: int in COLUMNS + 1:
			var x: float = lerpf(-HALF, HALF, float(i) / COLUMNS)
			# laid by hand long ago: it is not quite straight
			var way: Vector2 = Vector2(1.0, (_middle(row.x - 0.2) - _middle(row.x + 0.2)) / 0.4).normalized() if row.z != 1.0 else Vector2.RIGHT
			var at: Vector2 = Vector2(_middle(row.x) + 0.07 * sin(row.x * 0.31) + 0.03 * sin(row.x * 0.83 + 1.0), row.x) + way * x
			var base: float = row.y
			if row.z != 1.0:
				# over the highest stone that it touches here, so that no edge comes through
				base = -INF
				for off: Vector2 in [Vector2.ZERO, Vector2(0.09, 0.0), Vector2(-0.09, 0.0), Vector2(0.0, 0.09), Vector2(0.0, -0.09), Vector2(0.06, 0.06), Vector2(-0.06, -0.06)] as Array[Vector2]:
					base = maxf(base, _stone_at(at + off, row.y))
			var rim: float = smoothstep(0.75, 1.0, absf(x) / HALF)
			var loose: float = 1.0 if row.z != 1.0 else 0.25
			var wave: float = maxf(_noise.get_noise_2d(at.x * 9.0, at.y * 7.0), 0.0) * 0.030 + rim * maxf(sin(at.y * 2.3 + 3.0 * _noise.get_noise_1d(at.y * 4.0)), 0.0) * 0.022
			# some long creases across it
			for crease: float in creases:
				wave += 0.020 * exp(-pow((at.y - crease - at.x * 0.25 - 0.15 * sin(at.x * 2.0 + crease)) / 0.07, 2.0)) * (0.5 + 0.5 * sin(at.x * 1.4 + crease))
			var fringe: float = minf(from - row.x, row.x - to)
			var burn: float = at.distance_to(Vector2(crater.x, crater.y)) - crater.z
			var cut: float = 9.0
			for tear: Array in tears:
				var near: Vector2 = Geometry2D.get_closest_point_to_segment(at, tear[0], tear[1])
				var share: float = near.distance_to(tear[1]) / (tear[0] as Vector2).distance_to(tear[1])
				cut = minf(cut, at.distance_to(near) - (tear[2] as float) * share)
			cut = minf(cut, burn)
			# what was cut or burnt curls up a little
			wave += 0.028 * exp(-pow(maxf(cut, 0.0) / 0.16, 2.0)) * (0.4 + 0.6 * absf(sin(at.x * 3.1 + at.y * 2.0)))
			points.append(Vector3(at.x, base + THICK + wave * loose, at.y))
			marks.append(Vector2(float(i) / COLUMNS, -length / 4.5))
			var is_fringe: bool = fringe < cut
			colors.append(Color(clampf(0.5 + minf(cut, fringe) * 0.5, 0.0, 1.0), smoothstep(2.6, 0.0, burn), 1.0 if is_fringe else 0.0))
	# Loose tips that turned over: every point beyond the line goes to the other side of it.
	for fold: Array in folds:
		var out: Vector2 = (fold[1] as Vector2).normalized()
		for k: int in points.size():
			var way: Vector2 = Vector2(points[k].x, points[k].z) - fold[0]
			var beyond: float = way.dot(out)
			# each one ends in the burnt gap, where there is no cloth left
			if beyond <= 0.0 or (points[k].z - crater.y) * out.y > 0.0:
				continue
			var back: float = minf(beyond, PI * 0.022)
			var arc: float = back / 0.022
			var reach: float = sin(arc) * 0.022 - maxf(beyond - PI * 0.022, 0.0)
			points[k] += Vector3(out.x, 0.0, out.y) * (reach - beyond) + Vector3.UP * ((1.0 - cos(arc)) * 0.022)
	var wide: int = COLUMNS + 1
	var normals: PackedVector3Array = []
	for j: int in rows.size():
		for i: int in wide:
			var across: Vector3 = points[j * wide + mini(i + 1, COLUMNS)] - points[j * wide + maxi(i - 1, 0)]
			var along: Vector3 = points[mini(j + 1, rows.size() - 1) * wide + i] - points[maxi(j - 1, 0) * wide + i]
			normals.append(across.cross(along).normalized() if across.cross(along).length() > 0.000001 else Vector3.UP)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sheet: int in SHEETS:
		for k: int in points.size():
			var color: Color = colors[k]
			color.a = 1.0 - float(sheet) / (SHEETS - 1)
			tool.set_color(color)
			tool.set_uv(marks[k])
			tool.set_normal(normals[k])
			tool.add_vertex(points[k] - normals[k] * THICK * 0.92 * sheet / (SHEETS - 1))
	for sheet: int in SHEETS:
		for j: int in rows.size() - 1:
			for i: int in COLUMNS:
				var k: int = sheet * points.size() + j * wide + i
				if maxf(maxf(colors[j * wide + i].r, colors[j * wide + i + 1].r), maxf(colors[(j + 1) * wide + i].r, colors[(j + 1) * wide + i + 1].r)) < 0.36:
					continue
				for index: int in [k, k + wide, k + 1, k + 1, k + wide, k + wide + 1]:
					tool.add_index(index)
	tool.generate_tangents()
	var mesh: ArrayMesh = tool.commit()
	var sheet_of: ShaderMaterial = ShaderMaterial.new()
	sheet_of.shader = load("res://scenes/areas/shaders/carpet.gdshader")
	sheet_of.set_shader_parameter("map_a", load("res://assets/textures/map/carpet_a.png"))
	sheet_of.set_shader_parameter("map_b", load("res://assets/textures/map/carpet_b.png"))
	mesh.surface_set_material(0, sheet_of)
	var path: String = _out + _title + "_carpet.res"
	ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	mesh.take_over_path(path)
	(_add(MeshInstance3D.new(), "Carpet") as MeshInstance3D).mesh = mesh
	print(_title, ": the carpet has %d triangles and is %.1f m long" % [mesh.surface_get_array_index_len(0) / 3, length])


func _crown(at: Vector3, size: Vector3, tilt: Vector3, crater: float) -> void:
	var crown: MeshInstance3D = _add(MeshInstance3D.new(), "Crown")
	crown.mesh = load(OWN + "crown.res")
	crown.position = at
	crown.basis = Basis.from_euler(tilt * PI / 180.0) * Basis.from_scale(size)
	var top: float = -INF
	for corner: Vector3 in crown.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		top = maxf(top, (crown.transform * corner).y)
	print(_title, ": the crown goes up to %.1f m" % top)
	var ring: CylinderShape3D = CylinderShape3D.new()
	ring.radius = 5.0 * size.x + 0.3
	ring.height = 12.0
	var shape: CollisionShape3D = _add(CollisionShape3D.new(), "Crown", _solids)
	shape.shape = ring
	shape.position = Vector3(at.x, 5.0, at.z)
	# The hole, with a lip of thrown earth.
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS: int = 14
	const SIDES: int = 56
	for j: int in RINGS + 1:
		for i: int in SIDES + 1:
			var away: float = (crater + 1.4) * j / RINGS
			var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * (i % SIDES) / SIDES)
			var rough: float = _noise.get_noise_2d(way.x * away * 5.0, way.z * away * 5.0)
			var high: float = -1.7 + 1.55 * smoothstep(crater * 0.5, crater, away) + 0.5 * exp(-pow((away - crater * 0.94) / 0.9, 2.0)) * (0.7 + rough) + rough * 0.22 - 0.9 * smoothstep(crater + 0.4, crater + 1.4, away)
			tool.add_vertex(way * away + Vector3.UP * high)
	for j: int in RINGS:
		for i: int in SIDES:
			var k: int = j * (SIDES + 1) + i
			for index: int in [k, k + SIDES + 1, k + SIDES + 2, k, k + SIDES + 2, k + 1]:
				tool.add_index(index)
	tool.generate_normals()
	var hole: ArrayMesh = tool.commit()
	var sheet: ShaderMaterial = ShaderMaterial.new()
	sheet.shader = load("res://scenes/areas/shaders/embers.gdshader")
	sheet.set_shader_parameter("radius", crater)
	hole.surface_set_material(0, sheet)
	var bed: MeshInstance3D = _add(MeshInstance3D.new(), "Crater")
	bed.mesh = hole
	bed.position = Vector3(at.x, 0.0, at.z)
	(_add(Node3D.new(), "Heart") as Node3D).position = Vector3(at.x, 0.2, at.z)
	_root.set("crown_radius", 3.0 * size.x)
	_light(Vector3(at.x, 4.5, at.z), 34.0, 9.0, FIRE_LIGHT, true)
	_light(Vector3(at.x, 1.2, at.z), 13.0, 7.0)
	# What it threw around.
	for i: int in 46:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, _chance.randf() * TAU) * _chance.randf_range(crater - 0.6, crater + 1.6)
		_piece(["rock_moss_set_02_a", "rock_moss_set_02_c", "rubble", "rock_moss_set_02_e"][i % 4], Vector3(at.x + way.x, 0.0, at.z + way.z), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(0.35, 1.05))


func _portal(at: Vector3, size: float) -> void:
	var portal: MeshInstance3D = _piece(OWN + "portal.res", at, 0.0, Vector3.ONE * size)
	for side: float in [-3.6, 3.6]:
		_block(at + Vector3(side * size, 4.0, 0.0), Vector3(2.0 * size, 8.0, 3.6 * size))
	_block(at + Vector3.UP * 0.6, Vector3(5.2 * size, 1.2, 2.2 * size))
	var veil: MeshInstance3D = _add(MeshInstance3D.new(), "Veil", portal)
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(6.6, 6.6)
	var glow: ShaderMaterial = ShaderMaterial.new()
	glow.shader = load("res://scenes/areas/shaders/portal.gdshader")
	sheet.material = glow
	veil.mesh = sheet
	veil.position = Vector3(0.0, 4.75, 0.0)
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light(at + Vector3(0.0, 4.6 * size, 3.0), 20.0, 5.0, Color(0.42, 0.60, 1.0))


## One of the places of the square. at: the middle of the piece on the ground; the hero stands ahead of it.
func _place(id: StringName, at: Vector3, turn: float) -> void:
	var out: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(turn))
	var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(turn))
	var ahead: Dictionary[StringName, float] = {&"merchant": 2.5, &"forge": 3.1, &"board": 1.6, &"mirror": 1.9, &"portal": 3.6}
	(_root.get("stands") as Dictionary)[id] = at + out * ahead[id]
	(_root.get("turns") as Dictionary)[id] = turn
	if id == &"mirror":
		_light(at + out * 2.2 + Vector3.UP * 3.4, 7.0, 1.8, Color(0.55, 0.70, 1.0))
		return
	if id == &"portal":
		return
	_piece(OWN + "%s.res" % id, at, turn)
	var size: Vector3 = {&"merchant": Vector3(5.0, 3.0, 2.2), &"forge": Vector3(5.4, 4.0, 3.4), &"board": Vector3(4.0, 3.5, 0.7)}[id]
	_block(at + Vector3.UP * size.y * 0.5, size, turn)
	match id:
		&"merchant":
			_light(at + out * 1.4 + Vector3.UP * 3.0, 9.0, 3.6)
			for i: int in 3:
				_piece(["wooden_crate_01", "wine_barrel_01", "wooden_crate_02"][i], at + side * (3.0 + 0.2 * i) + out * (i * 1.0 - 1.0), i * 40.0, Vector3.ONE * 1.1)
		&"forge":
			_light(at + out * 2.2 + Vector3.UP * 1.9, 11.0, 5.5)
		&"board":
			_light(at + out * 1.8 + Vector3.UP * 3.2, 8.0, 3.0)
	for way: float in [-1.0, 1.0]:
		_piece("candles", at + side * way * (size.x * 0.5 + 0.35) + out * 1.0, 0.0, Vector3.ONE * 1.2)


func _outside(count: int, near: float, far: float, middle: float, level: float = -0.6) -> void:
	for i: int in count:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / count) * _chance.randf_range(near, far)
		_piece(["conifer_a", "rock_face_01", "dead_tree_a", "conifer_c", "namaqualand_cliff_01"][i % 5], Vector3(way.x, level, way.z + middle), _chance.randf() * 360.0, Vector3.ONE * _chance.randf_range(1.2, 1.9))


## Stones of the vault on the ground.
func _fallen(at: Vector3, spread: float, count: int) -> void:
	for i: int in count:
		var here: Vector3 = at + Vector3(_chance.randf_range(-spread, spread), 0.0, _chance.randf_range(-spread, spread))
		var size: Vector3 = Vector3(_chance.randf_range(0.5, 1.5), _chance.randf_range(0.4, 0.9), _chance.randf_range(0.5, 1.0))
		_box("trim", Transform3D(Basis.from_euler(Vector3(_chance.randf_range(-0.5, 0.5), _chance.randf() * TAU, _chance.randf_range(-0.5, 0.5))), here + Vector3.UP * size.y * 0.3), size, _chance.randf_range(0.55, 0.95))


# --- A: the cathedral without a roof ---

func _cathedral() -> void:
	_open("cathedral", Vector3(0.0, 0.0, 30.5))
	_sky(Vector3(0.50, 0.50, -0.70), Color(0.020, 0.026, 0.046), 30.0, 210.0, 1.7)
	_lane = 1.95
	var crater: Vector3 = Vector3(-10.8, 2.0, 9.2)
	_flags(Rect2(-9.0, 10.0, 18.0, 32.0), 0.0)
	_flags(Rect2(-24.0, -10.0, 48.0, 20.0), 0.0, crater, 1.9)
	_flags(Rect2(-24.0, 10.0, 15.0, 8.0), 0.0, crater, 1.9)
	_flags(Rect2(-9.0, -13.0, 18.0, 3.0), 0.0)
	# Nave: piers, tall arches to the chapels, windows over them.
	for side: float in [-1.0, 1.0]:
		for z: float in [41.4, 34.0, 26.0, 18.0, 10.0, -10.0, -19.0, -28.0]:
			# The crown took the pier that stood where it came down, with its vault.
			if side < 0.0 and z == 10.0:
				continue
			_pier(Vector3(side * 9.0, 0.0, z), 11.0 if absf(z) > 10.5 else 15.0, 1.0 if absf(z) > 10.5 else 1.35)
		var bays: Array[Dictionary] = []
		for at: float in [4.0, 12.0, 20.0]:
			bays.append({"at": at, "half": 3.1, "sill": -1.0, "spring": 5.0, "apex": 10.0})
			bays.append({"at": at, "half": 2.3, "sill": 11.6, "spring": 12.8, "apex": 16.3})
		_wall(Vector2(side * 9.0, 34.0), Vector2(side * 9.0, 10.0 if side > 0.0 else 18.0), 0.0, 17.5, 1.1, bays.slice(0, 6 if side > 0.0 else 4), 3.0)
		_wall(Vector2(side * 9.0, -10.0), Vector2(side * 9.0, -29.0), 0.0, 17.0, 1.2, [{"at": 4.6, "half": 2.6, "sill": 6.5, "spring": 10.5, "apex": 14.5}, {"at": 13.6, "half": 2.6, "sill": 6.5, "spring": 10.5, "apex": 14.5}], 3.5)
		_wall(Vector2(side * 9.0, 42.0), Vector2(side * 9.0, 34.0), 0.0, 17.5, 1.1, [{"at": 4.0, "half": 2.0, "sill": 7.0, "spring": 10.0, "apex": 14.0}], 3.0)
		# Chapels, one step over the nave.
		_flags(Rect2(-18.0 if side < 0.0 else 9.0, 10.0 if side > 0.0 else 18.0, 9.0, 24.0 if side > 0.0 else 16.0), 0.4, Vector3.ZERO, 1.3)
		_block(Vector3(side * 9.5, 0.1, 22.0 if side > 0.0 else 26.0), Vector3(1.7, 0.6, 24.0 if side > 0.0 else 16.0), 0.0, _floor, 0.0)
		for z: float in [34.0, 26.0, 18.0, 10.0]:
			if side < 0.0 and z == 10.0:
				continue
			_wall(Vector2(side * 9.8, z), Vector2(side * 18.0, z), 0.0, 10.0, 0.9, [], 2.5)
		_wall(Vector2(side * 18.0, 34.0), Vector2(side * 18.0, 10.0 if side > 0.0 else 18.0), 0.0, 12.0, 1.0, [{"at": 4.0, "half": 1.8, "sill": 6.2, "spring": 8.0, "apex": 10.4}, {"at": 12.0, "half": 1.8, "sill": 6.2, "spring": 8.0, "apex": 10.4}, {"at": 20.0, "half": 1.8, "sill": 6.2, "spring": 8.0, "apex": 10.4}], 2.5)
		_wall(Vector2(side * 9.8, -10.0), Vector2(side * 24.0, -10.0), 0.0, 14.0, 1.2, [{"at": 7.5, "half": 2.8, "sill": 4.5, "spring": 8.0, "apex": 12.0}], 4.0)
		_wall(Vector2(side * 18.0, 10.0 if side > 0.0 else 18.0), Vector2(side * 24.0, 10.0 if side > 0.0 else 18.0), 0.0, 13.0, 1.2, [], 4.0)
		if side < 0.0:
			_wall(Vector2(-24.0, 18.0), Vector2(-24.0, 10.0), 0.0, 13.0, 1.4, [], 4.0)
		_wall(Vector2(side * 24.0, 10.0), Vector2(side * 24.0, -10.0), 0.0, 15.0, 1.4, [{"at": 10.0, "half": 5.2, "sill": 3.4, "spring": 7.5, "apex": 13.8}], 4.0)
		for z: float in [26.0, 18.0]:
			_piece("banner", Vector3(side * 7.6, 9.9, z), -90.0 * side, Vector3(1.0, 1.7, 1.0))
	# What is left of the vaults over the nave.
	_rib(Vector3(0.0, 0.0, 34.0), 0.0, 9.0, 8.0, 19.5, 0.8, 1.1)
	_rib(Vector3(0.0, 0.0, 26.0), 0.0, 9.0, 8.0, 19.5, 0.8, 1.1, 0.0, 0.34)
	_rib(Vector3(0.0, 0.0, 26.0), 0.0, 9.0, 8.0, 19.5, 0.8, 1.1, 0.72, 1.0)
	_rib(Vector3(0.0, 0.0, 18.0), 0.0, 9.0, 8.0, 19.5, 0.8, 1.1, 0.0, 0.22)
	_rib(Vector3(0.0, 0.0, 18.0), 0.0, 9.0, 8.0, 19.5, 0.8, 1.1, 0.5, 1.0)
	_rib(Vector3(0.0, 0.0, 10.0), 0.0, 9.0, 11.0, 23.0, 1.1, 1.6, 0.62, 1.0)
	_rib(Vector3(0.0, 0.0, -10.0), 0.0, 9.0, 11.0, 22.0, 1.1, 1.6)
	_rib(Vector3(0.0, 0.0, -19.0), 0.0, 9.0, 8.0, 19.5, 0.8, 1.1, 0.0, 0.42)
	_rib(Vector3(0.0, 0.0, -19.0), 0.0, 9.0, 8.0, 19.5, 0.8, 1.1, 0.8, 1.0)
	_rib(Vector3(9.0, 0.0, 0.0), 90.0, 10.0, 11.0, 22.0, 1.1, 1.6, 0.0, 0.4)
	_rib(Vector3(9.0, 0.0, 0.0), 90.0, 10.0, 11.0, 22.0, 1.1, 1.6, 0.8, 1.0)
	# The door behind who arrives.
	_wall(Vector2(-9.0, 42.0), Vector2(9.0, 42.0), 0.0, 18.0, 1.4, [{"at": 9.0, "half": 4.4, "sill": 10.0, "spring": 12.5, "apex": 16.6}], 2.5)
	_piece("gate_frame", Vector3(0.0, 0.0, 41.0), 180.0)
	for side: float in [-1.0, 1.0]:
		_piece("gate_door", Vector3(side * 1.1, 0.0, 41.0), 180.0)
	# The altar: the portal over three metres of steps, and the broken window behind it.
	_steps(0.0, -11.5, 0.0, 16.4, 10)
	_flags(Rect2(-9.0, -29.0, 18.0, 12.5), 3.0, Vector3.ZERO, 1.5, 0.02)
	_wall(Vector2(-9.0, -29.0), Vector2(9.0, -29.0), 0.0, 21.0, 1.4, [{"at": 9.0, "half": 6.4, "sill": 6.0, "spring": 12.0, "apex": 19.0}], 4.0)
	_portal(Vector3(0.0, 3.0, -23.5), 1.15)
	for side: float in [-1.0, 1.0]:
		_brazier(Vector3(side * 6.9, 3.0, -18.4), 1.4, 2.6)
		_piece("statue", Vector3(side * 7.2, 3.0, -23.0), -20.0 * side, Vector3.ONE * 1.35)
		_brazier(Vector3(side * 6.9, 0.0, 26.0 if side > 0.0 else 34.0), 1.2, 4.0)
	_brazier(Vector3(7.0, 0.0, 10.6), 1.4, 3.0)
	# An old carpet leads the way. The crown burnt it in two.
	_carpet(40.2, -19.7, {"start": -11.5, "count": 10, "rise": 0.3, "run": 0.5}, Vector3(-10.8, 2.0, 12.9))
	_crown(Vector3(-10.8, -1.3, 2.0), Vector3(1.75, 2.1, 1.75), Vector3(9.0, 20.0, -9.0), 9.2)
	_place(&"mirror", Vector3(-15.9, 0.4, 22.0), 90.0)
	_place(&"forge", Vector3(-15.6, 0.4, 30.0), 90.0)
	_place(&"board", Vector3(16.6, 0.4, 22.0), -90.0)
	_place(&"merchant", Vector3(15.9, 0.4, 14.0), -90.0)
	_place(&"portal", Vector3(0.0, 3.0, -23.5), 0.0)
	# The arm on the right is where the roof came down.
	_piece("colossus_head", Vector3(19.0, -0.3, -4.6), -60.0, Vector3.ONE * 1.7, Vector3(-14.0, 0.0, 16.0))
	_block(Vector3(19.0, 2.0, -4.6), Vector3(4.2, 5.0, 4.2))
	_fallen(Vector3(18.5, 0.0, -4.0), 4.2, 26)
	_fallen(Vector3(20.5, 0.0, 6.0), 2.6, 16)
	_fallen(Vector3(-21.0, 0.0, 15.0), 2.0, 14)
	_fallen(Vector3(-8.6, 0.0, 14.5), 1.5, 9)
	_fallen(Vector3(7.0, 0.0, -9.0), 1.4, 8)
	_piece("dead_tree_c", Vector3(20.5, 0.0, 6.5), 40.0, Vector3.ONE * 0.9)
	_piece("throne", Vector3(-21.5, 0.0, -8.0), 40.0, Vector3.ONE * 0.5, Vector3(0.0, 0.0, 12.0))
	_piece("castle", Vector3(22.0, -8.0, -125.0), 0.0, Vector3.ONE * 1.5)
	_outside(40, 46.0, 74.0, 0.0)
	_block(Vector3(0.0, 6.0, -29.0), Vector3(50.0, 24.0, 1.0))
	_root.set("views", [["general", Vector3(5.0, 12.5, 31.0), Vector3(-4.0, 3.0, -4.0)], ["above", Vector3(0.0, 62.0, 30.0), Vector3(0.0, 0.0, 2.0)],
		["shops", Vector3(-6.0, 3.0, 26.0), Vector3(12.0, 2.6, 15.0)], ["shops_b", Vector3(7.0, 3.0, 20.0), Vector3(-14.0, 2.6, 27.5)], ["carpet_edge", Vector3(-2.5, 0.75, 19.4), Vector3(-0.7, 0.0, 17.5)], ["carpet_close", Vector3(-1.9, 0.5, 23.6), Vector3(-1.05, 0.0, 22.7)], ["carpet_crown", Vector3(0.0, 2.3, 25.2), Vector3(0.0, 0.0, 22.4)], ["carpet_burnt", Vector3(2.6, 1.7, 11.2), Vector3(-0.6, 0.0, 7.4)], ["carpet_ember", Vector3(-0.2, 0.75, 9.7), Vector3(0.7, 0.0, 7.9)], ["carpet_steps", Vector3(3.4, 2.4, -7.5), Vector3(-0.4, 1.6, -15.0)], ["back", Vector3(3.0, 6.6, -17.0), Vector3(-4.0, 4.0, 10.0)]] as Array[Array])
	_close()


# --- B: the court in steps at the foot of the castle ---

func _courtyard() -> void:
	_open("courtyard", Vector3(3.0, 3.0, 26.0))
	_sky(Vector3(-0.62, 0.55, 0.30), Color(0.020, 0.025, 0.042), 40.0, 230.0, 1.5)
	var crater: Vector3 = Vector3(-8.0, 0.0, 9.2)
	# The way in: a landing three metres over the court.
	_flags(Rect2(-10.0, 21.0, 26.0, 14.0), 3.0)
	_steps(1.0, 16.0, 0.0, 21.0, 10)
	# On both sides of the steps the court goes on to the foot of the landing.
	_flags(Rect2(-10.0, 16.0, 26.0, 5.0), 0.0)
	_at_box("wall", Vector3(3.0, 1.3, 21.1), Vector3(26.0, 2.6, 0.3), 0.9)
	_wall(Vector2(11.5, 20.6), Vector2(16.0, 20.6), 0.0, 4.0, 0.9, [], 0.2)
	for x: float in [-9.0, 12.6]:
		_piece("statue", Vector3(x, 0.0, 14.8), 180.0, Vector3.ONE * 1.1)
		_block(Vector3(x, 2.5, 14.6), Vector3(1.5, 5.0, 1.5))
	_wall(Vector2(-10.0, 35.0), Vector2(16.0, 35.0), 0.0, 17.0, 1.6, [{"at": 13.0, "half": 3.4, "sill": 12.0, "spring": 13.0, "apex": 15.5}], 2.0)
	_piece("gate_frame", Vector3(3.0, 3.0, 34.0), 180.0)
	for side: float in [-1.0, 1.0]:
		_piece("gate_door", Vector3(3.0 + side * 1.1, 3.0, 34.0), 180.0)
		_brazier(Vector3(3.0 + side * 7.6, 3.0, 23.0), 1.3, 4.2)
	_wall(Vector2(-10.0, 35.0), Vector2(-10.0, 16.0), 0.0, 13.0, 1.4, [], 2.5)
	_wall(Vector2(16.0, 35.0), Vector2(16.0, 16.0), 0.0, 13.0, 1.4, [], 2.5)
	_flags(Rect2(-24.0, -10.0, 43.0, 26.0), 0.0, crater, 1.9)
	_wall(Vector2(-30.0, 16.0), Vector2(-10.0, 16.0), 0.0, 13.0, 1.4, [], 2.5)
	_wall(Vector2(16.0, 16.0), Vector2(25.0, 16.0), 0.0, 13.0, 1.4, [], 2.5)
	# Shops under the arcades, on both sides, one step over the court.
	for side: float in [-1.0, 1.0]:
		var front: float = -23.0 if side < 0.0 else 18.0
		var back: float = front + side * 7.0
		var bays: Array[Dictionary] = []
		for at: float in [4.6, 13.0, 21.4]:
			bays.append({"at": at, "half": 3.4, "sill": -1.0, "spring": 3.6, "apex": 8.8})
			for low: float in [-1.4, 1.4]:
				bays.append({"at": at + low, "half": 0.85, "sill": 10.0, "spring": 11.2, "apex": 13.0})
		_wall(Vector2(front, 16.0), Vector2(front, -10.0), 0.0, 14.5, 1.1, bays, 2.0)
		_wall(Vector2(back, 16.0), Vector2(back, -10.0), 0.0, 14.5, 1.1, [], 2.0)
		_flags(Rect2(minf(front, back), -10.0, 7.0, 26.0), 0.4, Vector3.ZERO, 1.3)
		_block(Vector3(front - side * 0.2, 0.1, 3.0), Vector3(1.6, 0.6, 26.0), 0.0, _floor)
		_at_box("wall", Vector3((front + back) * 0.5, 9.2, 3.0), Vector3(7.0, 0.7, 26.0), 0.6)
		for z: float in [16.0, 7.2, -1.2, -10.0]:
			_pier(Vector3(front - side * 0.5, 0.0, z), 9.4, 0.85)
			if z < 9.0:
				_wall(Vector2(front, z), Vector2(back, z), 0.0, 9.0, 0.8, [], 0.0)
			_piece("banner", Vector3(front - side * 1.6, 9.0, z), -90.0 * side, Vector3(1.0, 1.4, 1.0))
	# The great stairs: two flights, up to the terrace of the portal, eight metres over the court.
	const STAIR: float = 8.5
	_steps(STAIR, -8.0, 0.0, 13.0, 13, 0.308)
	_flags(Rect2(STAIR - 6.5, -19.0, 13.0, 4.5), 4.0, Vector3.ZERO, 1.5, 0.0)
	_steps(STAIR, -19.0, 4.0, 13.0, 13, 0.308)
	_flags(Rect2(-24.0, -40.0, 43.0, 14.5), 8.0)
	_wall(Vector2(STAIR + 7.0, -25.2), Vector2(19.4, -25.2), 6.0, 15.0, 0.8, [], 1.0)
	_wall(Vector2(-24.0, -10.4), Vector2(STAIR - 7.0, -10.4), 0.0, 9.2, 1.4, [{"at": 5.0, "half": 2.2, "sill": 0.6, "spring": 4.0, "apex": 6.6}, {"at": 12.0, "half": 2.2, "sill": 0.6, "spring": 4.0, "apex": 6.6}], 0.4)
	_wall(Vector2(-24.0, -11.4), Vector2(STAIR - 7.0, -11.4), 0.0, 9.0, 0.8, [], 0.0, false)
	_flags(Rect2(-24.0, -25.6, STAIR + 17.0, 14.4), 8.0)
	_wall(Vector2(STAIR + 7.0, -10.0), Vector2(19.0, -10.0), 0.0, 14.0, 1.4, [], 2.0)
	for side: float in [-1.0, 1.0]:
		var x: float = STAIR + side * 7.0
		for flight: int in 2:
			_at_box("wall", Vector3(x, 2.3 + flight * 4.0, -11.4 - flight * 11.0), Vector3(1.1, 6.6 + flight * 1.0, 7.4 + flight * 0.2), 0.9)
		_at_box("wall", Vector3(x, 2.4, -16.9), Vector3(1.1, 6.4, 5.0), 0.9)
		_block(Vector3(x, 6.0, -17.0), Vector3(1.1, 16.0, 18.4))
		_piece("statue", Vector3(x, 0.0, -6.9), 0.0, Vector3.ONE * 1.35)
		_block(Vector3(x, 3.0, -6.9), Vector3(1.8, 6.0, 1.8))
		_brazier(Vector3(STAIR + side * 5.4, 4.0, -17.6), 1.2, 2.6)
		_brazier(Vector3(STAIR + side * 7.4, 8.0, -28.0), 1.4, 3.0)
	_wall(Vector2(STAIR + 7.6, -10.0), Vector2(STAIR + 7.6, -26.0), 0.0, 15.0, 1.2, [], 2.0)
	_portal(Vector3(STAIR, 8.0, -33.5), 1.2)
	# The castle: the wall behind the terrace, its towers and the keep.
	_wall(Vector2(-26.0, -40.0), Vector2(24.0, -40.0), 0.0, 25.0, 2.0, [{"at": 34.5, "half": 5.6, "sill": 10.5, "spring": 17.0, "apex": 22.5}, {"at": 10.0, "half": 2.4, "sill": 14.0, "spring": 18.0, "apex": 21.0}, {"at": 19.0, "half": 2.4, "sill": 14.0, "spring": 18.0, "apex": 21.0}], 2.0)
	for tower: Array in [[Vector3(-26.0, 0.0, -38.0), 5.0, 32.0], [Vector3(21.5, 0.0, -36.0), 4.4, 36.0], [Vector3(-3.0, 0.0, -41.5), 3.2, 34.0], [Vector3(-28.0, 0.0, -10.0), 3.6, 24.0], [Vector3(24.5, 0.0, 16.0), 3.2, 20.0]]:
		_prism("wall", tower[0], tower[1], tower[2], 10, 0.9)
		_prism("trim", tower[0] + Vector3.UP * (tower[2] as float), (tower[1] as float) * 1.12, 1.2, 10, 0.8)
		_prism("wall", tower[0] + Vector3.UP * (tower[2] + 1.2), (tower[1] as float) * 1.05, (tower[1] as float) * 2.6, 10, 0.45, 0.05)
	_wall(Vector2(-24.0, -10.0), Vector2(-24.0, -40.0), 0.0, 16.0, 1.4, [], 2.5)
	_wall(Vector2(19.0, -25.0), Vector2(19.0, -40.0), 0.0, 17.0, 1.4, [], 2.5)
	_piece("castle", Vector3(-6.0, -4.0, -86.0), 0.0, Vector3.ONE * 1.45)
	_crown(Vector3(-8.0, -1.3, 0.0), Vector3(1.75, 2.1, 1.75), Vector3(9.0, 20.0, -8.0), 9.2)
	_place(&"forge", Vector3(-27.6, 0.4, 11.5), 90.0)
	_place(&"mirror", Vector3(-28.0, 0.4, 3.0), 90.0)
	_place(&"merchant", Vector3(22.9, 0.4, 11.5), -90.0)
	_place(&"board", Vector3(23.6, 0.4, 3.0), -90.0)
	_place(&"portal", Vector3(STAIR, 8.0, -33.5), 0.0)
	_fallen(Vector3(-20.0, 0.0, -7.5), 1.8, 12)
	_fallen(Vector3(-20.0, 8.0, -20.0), 3.5, 16)
	_fallen(Vector3(14.0, 0.0, 13.0), 1.6, 9)
	_piece("dead_tree_a", Vector3(-17.0, 8.0, -20.0), 40.0, Vector3.ONE * 0.8)
	_outside(36, 60.0, 90.0, -5.0)
	_root.set("views", [["general", Vector3(15.0, 17.0, 30.0), Vector3(-2.0, 3.0, -12.0)], ["above", Vector3(-2.0, 74.0, 26.0), Vector3(-2.0, 0.0, -9.0)],
		["shops", Vector3(4.0, 3.2, 8.0), Vector3(22.0, 3.0, 6.6)], ["shops_b", Vector3(-13.0, 3.0, 14.0), Vector3(-28.0, 2.8, 6.0)], ["back", Vector3(4.0, 13.0, -14.0), Vector3(-2.0, 2.0, 10.0)]] as Array[Array])
	_close()
