class_name MirrorLake
extends BossVista
## The duelist's place: the floor of her ballroom, which lost its walls and lies now in a lake without end. Everything that stands on the
## water is drawn once more, upside down, under it: that is the whole reflection.

const WATER: Shader = preload("res://scenes/areas/bosses/lake_water.gdshader")
const SKY: Shader = preload("res://scenes/areas/bosses/lake_sky.gdshader")
const MOON: Texture2D = preload("res://assets/textures/map/moon.png")
const MOON_AT: Vector3 = Vector3(0.38, 0.30, -0.87)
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
	air.ambient_light_energy = 0.62
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# The fog in volumes would also lie under the water and hide the image.
	air.volumetric_fog_enabled = false
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	air.fog_light_color = Color(0.17, 0.21, 0.29)
	air.fog_density = 0.0042
	air.fog_sky_affect = 0.0
	return air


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
	floating(110, 8.0, 0.03, Color(1.1, 1.3, 1.7, 0.8), Vector3(0.12, 0.10, 0.05))


## Many copies of a model on the water, and their image.
func mirrored(model: PackedScene, places: Array[Transform3D], casts: bool = false, paint: Material = null) -> void:
	crowd(model, places, casts, paint)
	var under: Array[Transform3D] = []
	for place: Transform3D in places:
		under.append(FLIP * place)
	for piece: MultiMeshInstance3D in crowd(model, under, false, paint):
		piece.layers = 2
