class_name MirrorLake
extends BossVista
## The duelist's place: the floor of her ballroom, which lost its walls and lies now in a lake without end. Everything that stands on the
## water is drawn once more, upside down, under it: that is the whole reflection.

const WATER: Shader = preload("res://scenes/areas/bosses/lake_water.gdshader")
const SKY: Shader = preload("res://scenes/areas/bosses/lake_sky.gdshader")
const MOON: Texture2D = preload("res://assets/textures/map/moon.png")
const MIRROR_PAINT: Shader = preload("res://scenes/areas/bosses/mirror_glass.gdshader")
const MIRROR: PackedScene = preload("res://assets/models/bosses/place/mirror.glb")
const PALACE: PackedScene = preload("res://assets/models/bosses/place/palace.glb")
const CHANDELIER: PackedScene = preload("res://assets/models/bosses/place/chandelier.glb")
const STAIRS: PackedScene = preload("res://assets/models/bosses/place/stairs.glb")
## Turn around the middle, how far, how tall, how much it leans back and to the side (degrees), and how deep it sank (share of its height).
const MIRRORS: Array[Array] = [
	[-38.0, 26.0, 12.0, 8.0, -11.0, 0.12], [64.0, 28.0, 9.0, -6.0, 9.0, 0.14], [118.0, 36.0, 18.0, 6.0, -7.0, 0.20],
	[163.0, 25.0, 8.0, 14.0, -15.0, 0.08], [214.0, 38.0, 20.0, -5.0, 8.0, 0.18], [268.0, 27.0, 11.0, 9.0, 13.0, 0.10],
	[-6.0, 88.0, 24.0, 5.0, -9.0, 0.24], [52.0, 105.0, 38.0, -5.0, 8.0, 0.22], [90.0, 76.0, 16.0, 6.0, -14.0, 0.3],
	[140.0, 120.0, 46.0, -4.0, -6.0, 0.2], [186.0, 85.0, 20.0, 6.0, 12.0, 0.25], [238.0, 125.0, 44.0, 5.0, 7.0, 0.22],
	[-64.0, 95.0, 28.0, 4.0, -10.0, 0.26], [-24.0, 190.0, 52.0, 4.0, 6.0, 0.25], [4.0, 230.0, 60.0, -4.0, -7.0, 0.3],
]
const MOON_AT: Vector3 = Vector3(0.38, 0.215, -0.87)
const FLIP: Transform3D = Transform3D(Vector3(1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -0.02, 0.0))


func has_mirror() -> bool:
	return true


func air() -> Environment:
	var air: Environment = (load("res://scenes/areas/arena_environment.tres") as Environment).duplicate(true)
	air.background_mode = Environment.BG_SKY
	air.sky = Sky.new()
	air.sky.sky_material = paint_of(SKY, {&"moon": MOON_AT, &"face": MOON})
	air.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.50, 0.58, 0.74)
	air.ambient_light_energy = 0.42
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# The fog in volumes would also lie under the water and hide the image.
	air.volumetric_fog_enabled = false
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	air.fog_light_color = Color(0.050, 0.068, 0.104)
	air.fog_density = 0.0062
	air.fog_sky_affect = 0.0
	return Grade.mark(air, &"boss", 1.25)


func lights(key: DirectionalLight3D, rim: DirectionalLight3D) -> void:
	key.basis = Basis.looking_at(-Vector3(0.70, 0.66, -0.25).normalized())
	key.light_color = Color(0.86, 0.92, 1.0)
	key.light_energy = 1.7
	key.light_specular = 0.12
	rim.basis = Basis.looking_at(-Vector3(-0.55, 0.50, 0.75).normalized())
	rim.light_color = Color(0.62, 0.74, 1.0)
	rim.light_energy = 0.6
	rim.light_specular = 0.0


func _build() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * 1600.0
	var water: ShaderMaterial = paint_of(WATER)
	water.render_priority = -10
	show_mesh(plane, water)
	_stand_mirrors()
	mirrored(PALACE, [_place(21.0, 235.0, 170.0, 0.0, -2.0, 0.045, 10.0)] as Array[Transform3D], false, _pale(PALACE, Color(1.6, 1.5, 1.3)))
	mirrored(CHANDELIER, [_place(33.0, 25.0, 7.0, 0.0, 0.0, 0.14, 60.0), _place(166.0, 45.0, 14.0, 8.0, 0.0, 0.2, 200.0)] as Array[Transform3D], true)
	mirrored(STAIRS, [_place(-72.0, 26.0, 9.0, 0.0, 3.0, 0.03, -20.0), _place(47.0, 62.0, 20.0, 0.0, -4.0, 0.06, 35.0), _place(204.0, 48.0, 15.0, 0.0, 5.0, 0.05, 160.0)] as Array[Transform3D], true)
	floating(110, 8.0, 0.03, Color(1.1, 1.3, 1.7, 0.8), Vector3(0.12, 0.10, 0.05))


## Many copies of a model on the water, and their image.
func mirrored(model: PackedScene, places: Array[Transform3D], casts: bool = false, paint: Material = null) -> void:
	crowd(model, places, casts, paint)
	for piece: MultiMeshInstance3D in crowd(model, places, false, paint):
		# turned over as a whole, so that its faces still look outwards
		piece.transform = FLIP
		piece.layers = 2


## Something that looks to the middle from afar.
func _place(turn: float, far: float, tall: float, back: float, side: float, sunk: float, more: float = 0.0) -> Transform3D:
	var lean: Basis = Basis(Vector3.UP, deg_to_rad(turn + more)) * Basis(Vector3.RIGHT, -deg_to_rad(back)) * Basis(Vector3.BACK, deg_to_rad(side))
	return Transform3D(lean.scaled(Vector3.ONE * tall), ahead(deg_to_rad(turn)) * far + Vector3.DOWN * tall * sunk)


## Mirrors as tall as houses, out in the water, and the ones that fell flat around the floor: these say where it ends.
func _stand_mirrors() -> void:
	var places: Array[Transform3D] = []
	for data: Array in MIRRORS:
		places.append(_place(data[0], data[1], data[2], data[3], data[4], data[5]))
	for i: int in 13:
		var turn: float = 360.0 * (i + dice.randf_range(0.2, 0.8)) / 13.0
		places.append(_place(turn, dice.randf_range(16.2, 17.2), dice.randf_range(2.4, 3.8), dice.randf_range(62.0, 76.0), dice.randf_range(-14.0, 14.0), 0.03, dice.randf_range(-50.0, 50.0)))
	mirrored(MIRROR, places, true, _glass())


## The same paint, with less blue in it.
func _pale(model: PackedScene, tint: Color) -> BaseMaterial3D:
	var sample: Node3D = model.instantiate()
	var paint: BaseMaterial3D = (sample.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0).duplicate() as BaseMaterial3D
	paint.albedo_color = tint
	sample.free()
	return paint


func _glass() -> ShaderMaterial:
	var sample: Node3D = MIRROR.instantiate()
	var made: BaseMaterial3D = (sample.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
	var paint: ShaderMaterial = paint_of(MIRROR_PAINT, {&"color_map": made.albedo_texture, &"normal_map": made.normal_texture, &"orm_map": made.roughness_texture})
	sample.free()
	return paint
