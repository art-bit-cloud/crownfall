class_name WaxValley
extends BossVista
## The bishop's place: a terrace of stone high over a valley drowned in wax. A road of candles goes on from it, broken, down to a cathedral
## that melted, and candles as tall as towers close the horizon.

const LAND: Shader = preload("res://scenes/areas/bosses/wax_land.gdshader")
const FLOOR: Shader = preload("res://scenes/areas/bosses/wax_floor.gdshader")
const SKY: Shader = preload("res://scenes/areas/bosses/wax_sky.gdshader")
const STONE: Texture2D = preload("res://assets/textures/stone_color.png")
const PARAPET: PackedScene = preload("res://assets/models/bosses/place/waxedge.glb")
const PILGRIM: PackedScene = preload("res://assets/models/bosses/place/pilgrim.glb")
const TOWER: PackedScene = preload("res://assets/models/bosses/place/tower.glb")
const CATHEDRAL: PackedScene = preload("res://assets/models/bosses/place/cathedral.glb")
const SUN: Vector3 = Vector3(-0.42, 0.10, -0.90)
## The edge of the terrace, where the road breaks and where it begins again, along -Z.
const EDGE: float = 16.0
const ROAD_FROM: float = 23.0
const ROAD_TO: float = 172.0
const ROAD_WIDE: float = 3.4
const RINGS: int = 74
const SPOKES: int = 200
const FAR: float = 520.0

var _hills: FastNoiseLite = FastNoiseLite.new()


func air() -> Environment:
	var air: Environment = (load("res://scenes/areas/arena_environment.tres") as Environment).duplicate(true)
	air.background_mode = Environment.BG_SKY
	air.sky = Sky.new()
	air.sky.sky_material = paint_of(SKY, {&"sun": SUN})
	air.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.56, 0.52, 0.62)
	air.ambient_light_energy = 0.36
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	air.volumetric_fog_enabled = true
	air.volumetric_fog_density = 0.004
	air.volumetric_fog_albedo = Color(0.85, 0.62, 0.42)
	air.adjustment_saturation = 0.82
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	air.fog_light_color = Color(0.070, 0.034, 0.028)
	air.fog_density = 0.0048
	air.fog_sun_scatter = 0.25
	air.fog_sky_affect = 0.0
	air.fog_height = -7.0
	air.fog_height_density = 0.03
	return Grade.mark(air, &"boss", 1.25)


func lights(key: DirectionalLight3D, rim: DirectionalLight3D) -> void:
	# From the side of the sun, but higher, so that the faces are read.
	key.basis = Basis.looking_at(-Vector3(-0.75, 0.62, -0.35).normalized())
	key.light_color = Color(1.0, 0.78, 0.56)
	key.light_energy = 1.25
	key.light_specular = 0.5
	rim.basis = Basis.looking_at(-Vector3(0.55, 0.55, 0.75).normalized())
	rim.light_color = Color(0.72, 0.66, 0.80)
	rim.light_energy = 0.55
	rim.light_specular = 0.2


func _build() -> void:
	_hills.seed = 4
	_hills.frequency = 0.011
	_hills.fractal_octaves = 4
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = EDGE
	disc.bottom_radius = EDGE - 0.6
	disc.height = 1.2
	disc.radial_segments = 96
	disc.rings = 0
	show_mesh(disc, paint_of(FLOOR, {&"stone": STONE, &"middle": Vector2(global_position.x, global_position.z)}), Vector3.DOWN * 0.6)
	show_mesh(_land(), paint_of(LAND, {&"stone": STONE, &"middle": Vector2(global_position.x, global_position.z)}))
	_light_edge()
	_light_road()
	_raise_horizon()
	floating(90, 7.0, 0.035, Color(3.0, 1.1, 0.3, 0.9), Vector3(0.25, 0.35, 0.1))
	floating(70, 10.0, 0.05, Color(0.75, 0.62, 0.50, 0.4), Vector3(0.3, -0.12, 0.1))


## Where the middle of the road is, by how far it has gone.
static func road_x(along: float) -> float:
	var gone: float = maxf(along - ROAD_FROM, 0.0)
	return -14.0 * sin(gone * 0.021) - gone * 0.12


func height(x: float, z: float) -> float:
	var far: float = Vector2(x, z).length()
	var open: float = smoothstep(EDGE - 1.0, EDGE + 11.0, far)
	var hill: float = _hills.get_noise_2d(x, z)
	var ground: float = -11.0 + hill * lerpf(5.0, 34.0, smoothstep(40.0, 330.0, far)) + smoothstep(150.0, 480.0, far) * 24.0
	ground = lerpf(-1.3, ground, open)
	var road: float = _road_share(x, z, 7.0)
	if road > 0.0:
		var along: float = -z
		var way: float = lerpf(-1.0, -5.0, smoothstep(ROAD_FROM, 70.0, along)) + smoothstep(100.0, ROAD_TO, along) * 6.0
		ground = lerpf(ground, way, road)
	return ground


## 1 on the road, 0 away from it.
func _road_share(x: float, z: float, soft: float) -> float:
	var along: float = -z
	if along < ROAD_FROM - 2.0 or along > ROAD_TO + 30.0:
		return 0.0
	var off: float = absf(x - road_x(along))
	return smoothstep(ROAD_WIDE + soft, ROAD_WIDE, off) * smoothstep(ROAD_FROM - 2.0, ROAD_FROM + 0.5, along)


func _land() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for ring: int in RINGS + 1:
		var far: float = (EDGE - 1.0) * pow(FAR / (EDGE - 1.0), float(ring) / RINGS)
		for spoke: int in SPOKES + 1:
			var out: Vector3 = ahead(_spoke_turn(spoke)) * far
			var high: float = height(out.x, out.z)
			var hot: float = smoothstep(-13.0, -15.5, high) + smoothstep(0.1, 0.02, absf(_hills.get_noise_2d(out.x * 0.7 + 300.0, out.z * 0.7))) * smoothstep(26.0, 40.0, far) * 0.9
			tool.set_color(Color(clampf(hot, 0.0, 1.0), _road_share(out.x, out.z, 1.6), 0.0))
			tool.add_vertex(Vector3(out.x, high, out.z))
	var row: int = SPOKES + 1
	for ring: int in RINGS:
		for spoke: int in SPOKES:
			var a: int = ring * row + spoke
			for i: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				tool.add_index(i)
	tool.generate_normals()
	return tool.commit()


## More lines ahead, where the road is, than behind.
func _spoke_turn(spoke: int) -> float:
	var share: float = float(spoke) / SPOKES * 2.0 - 1.0
	return PI * signf(share) * lerpf(absf(share), pow(absf(share), 2.4), 0.75)


func _stand(where: Vector3, size: Vector3, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn).scaled(size), where)


## The parapet that is left on the lip of the terrace, with its candles. The hero sees over it, and the road comes in where it is missing.
func _light_edge() -> void:
	var stands: Array[Transform3D] = []
	var praying: Array[Transform3D] = []
	var fires: Array[Vector4] = []
	for i: int in 22:
		var turn: float = TAU * i / 22.0
		var at: Vector3 = ahead(turn) * 15.55
		if i in [0, 5, 12, 17]:
			# where it fell, somebody stayed kneeling
			if i != 0:
				praying.append(_stand(at + Vector3.DOWN * 0.05, Vector3.ONE * 1.55, turn + PI))
			continue
		var stand: Transform3D = _stand(at + Vector3.DOWN * dice.randf_range(0.05, 0.3), Vector3(4.5, 3.3, 5.0), turn + (PI if i % 2 == 0 else 0.0))
		stands.append(stand)
		_burn(fires, stand, Wicks.WAXEDGE, 0.24)
		if i % 3 == 1:
			lamp(ahead(turn) * 14.7 + Vector3.UP * 1.5, Color(1.0, 0.58, 0.26), 1.1, 6.5)
	for stand: Transform3D in praying:
		_burn(fires, stand, Wicks.PILGRIM, 0.22)
		lamp(stand * Vector3(0.0, 0.9, 0.5), Color(1.0, 0.58, 0.26), 0.9, 4.0)
	crowd(PARAPET, stands, true)
	crowd(PILGRIM, praying, true)
	flames(fires, Color(1.0, 0.45, 0.12), 1.7)


func _burn(fires: Array[Vector4], stand: Transform3D, wicks: Array[Vector3], size: float) -> void:
	for wick: Vector3 in wicks:
		var at: Vector3 = stand * wick
		fires.append(Vector4(at.x, at.y - size * 0.08, at.z, size))


func _light_road() -> void:
	var stands: Array[Transform3D] = []
	var praying: Array[Transform3D] = []
	var fires: Array[Vector4] = []
	var along: float = ROAD_FROM + 1.0
	while along < ROAD_TO:
		for side: float in [-1.0, 1.0]:
			var luck: float = dice.randf()
			if luck < 0.12:
				continue
			var x: float = road_x(along) + side * (ROAD_WIDE + dice.randf_range(-0.2, 0.5))
			var foot: float = height(x, -along) - 0.1
			if luck < 0.40:
				# they pray to the cathedral, or to him
				var stand: Transform3D = _stand(Vector3(x, foot, -along), Vector3.ONE * dice.randf_range(1.7, 2.3), dice.randf_range(-0.4, 0.4) + (PI if luck < 0.26 else 0.0))
				praying.append(stand)
				_burn(fires, stand, Wicks.PILGRIM, 0.5)
				continue
			var tall: float = dice.randf_range(0.5, 1.5)
			stands.append(_stand(Vector3(x, foot, -along), Vector3(1.4, tall, 1.4), dice.randf() * TAU))
			fires.append(Vector4(x, foot + 1.5 * tall, -along, 0.8))
		along += dice.randf_range(2.6, 4.4)
	crowd(CANDLE, stands)
	crowd(PILGRIM, praying)
	flames(fires, Color(1.0, 0.45, 0.12), 2.2)


## The cathedral at the end of the road and, all around, mountains of candles, bigger the farther they are.
func _raise_horizon() -> void:
	var door: Vector3 = Vector3(road_x(ROAD_TO + 14.0), 0.0, -ROAD_TO - 24.0)
	door.y = height(door.x, door.z + 20.0) - 2.5
	var house: Transform3D = _stand(door, Vector3.ONE * 88.0, 0.14)
	crowd(CATHEDRAL, [house] as Array[Transform3D])
	var fires: Array[Vector4] = []
	for spot: Vector3 in [Vector3(0.0, 0.06, 0.30), Vector3(-0.05, 0.05, 0.31), Vector3(0.05, 0.05, 0.31), Vector3(-0.19, 0.66, 0.16), Vector3(0.21, 0.62, 0.16)] as Array[Vector3]:
		var at: Vector3 = house * spot
		fires.append(Vector4(at.x, at.y, at.z, 4.5))
	var stands: Array[Transform3D] = []
	for i: int in 26:
		var turn: float = TAU * (i + dice.randf_range(0.1, 0.9)) / 26.0
		var far: float = dice.randf_range(70.0, 330.0)
		var at: Vector3 = ahead(turn) * far
		if at.z < 0.0 and absf(at.x - road_x(-at.z)) < 44.0:
			continue
		var tall: float = dice.randf_range(26.0, 44.0) * (0.55 + far / 230.0)
		at.y = height(at.x, at.z) - tall * 0.07
		var stand: Transform3D = _stand(at, Vector3(tall, tall * dice.randf_range(0.9, 1.25), tall), dice.randf() * TAU)
		stands.append(stand)
		_burn(fires, stand, Wicks.TOWER, tall * 0.13)
	crowd(TOWER, stands)
	flames(fires, Color(1.0, 0.42, 0.10), 2.4)
