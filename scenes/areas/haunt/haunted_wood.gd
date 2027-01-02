class_name HauntedWood
extends Field
## The wood behind the fog, at the back of the valley: night, mist, dead trees and what fell from the wagons of a circus.
## The land is built by tools/build_haunt.gd. Here are its light and its air; who sits in it is in HauntWalk.

const MAPS: String = "res://assets/map/haunt/"
const FILE: String = "res://scenes/areas/haunt/haunted_wood.scn"
const SPOT: Vector3 = Vector3(2400.0, 0.0, -4000.0)
## The weather of the ground and of the grass. The same words as in Weather.
const AIR: Dictionary[StringName, float] = {&"field_cover": 1.0, &"field_wet": 0.34, &"field_pool": 0.30, &"field_wind": 0.25}
const MIST: Color = Color(0.62, 0.74, 0.76)

var things: HauntThings = HauntThings.new()


func _init() -> void:
	maps = MAPS
	land = HauntPlan.LAND
	fine_until = [7.0, 30.0, INF, 11.0, 9.0]


func _ready() -> void:
	super()
	for bed: Bed in _beds:
		for many: MultiMesh in [bed.many, bed.light]:
			if many != null:
				var blades: ShaderMaterial = many.mesh.surface_get_material(0)
				blades.set_shader_parameter(&"steepest", 0.70)
				blades.set_shader_parameter(&"wild", 1.0)
				blades.set_shader_parameter(&"life_map", load(MAPS + "life.res"))
				blades.set_shader_parameter(&"life_rect", Vector4(land.position.x, land.position.y, land.size.x, land.size.y))
	($Solid as StaticBody3D).disable_mode = CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE


func settle() -> void:
	position = SPOT
	_air = Grade.mark(_night(), &"cursed", 1.25)
	_hang_moon()
	things.wood = self
	add_child(things)
	_lay_mist()
	_tell_place()
	for word: StringName in AIR:
		RenderingServer.global_shader_parameter_set(word, AIR[word])
	Settings.graphics_changed.connect(_lighten)
	_lighten()


func _exit_tree() -> void:
	# the field of the title and the valley use the same materials
	for word: StringName in AIR:
		RenderingServer.global_shader_parameter_set(word, 0.0)


## At night he keeps his lamp.
func wake(hero: Node3D) -> void:
	super(hero)
	_light_hero(true)
	things.hero = hero


func sleep() -> void:
	things.hero = null
	super()



func _night() -> Environment:
	var air: Environment = CircusKingdom.air()
	(air.sky.sky_material as ShaderMaterial).set_shader_parameter(&"last_light", Vector3(0.25, 0.02, 1.0))
	air.background_energy_multiplier = 0.75
	air.ambient_light_color = Color(0.56, 0.68, 0.78)
	air.ambient_light_energy = 0.36
	air.fog_light_color = Color(0.070, 0.092, 0.100)
	air.fog_density = 0.017
	air.fog_sky_affect = 0.55
	air.volumetric_fog_albedo = MIST
	air.volumetric_fog_length = 70.0
	return air


func _lighten() -> void:
	_air.volumetric_fog_enabled = Settings.graphics_quality > 0 and Settings.mist > 0.0
	_air.volumetric_fog_density = 0.012 * Settings.mist


## One cold moon from the side, and the last light of the day behind the trees, so that whoever stands still has an edge.
func _hang_moon() -> void:
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.basis = Basis.looking_at(-Vector3(-0.80, 0.72, 0.55).normalized())
	moon.light_color = Color(0.72, 0.86, 1.0)
	moon.light_energy = 1.05
	moon.light_specular = 0.1
	moon.shadow_enabled = true
	moon.shadow_blur = 1.6
	moon.directional_shadow_max_distance = 80.0
	add_child(moon)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.basis = Basis.looking_at(-Vector3(0.25, 0.24, 1.0).normalized())
	rim.light_color = Color(0.95, 0.72, 0.58)
	rim.light_energy = 0.30
	rim.light_specular = 0.0
	rim.light_volumetric_fog_energy = 0.3
	add_child(rim)


## It lies on the clearings and hides what comes next on the path.
func _lay_mist() -> void:
	if Settings.mist <= 0.0:
		return
	var beds: Array[Vector4] = []
	for glade: Vector3 in HauntPlan.GLADES:
		beds.append(Vector4(glade.x, glade.y, glade.z * 2.6, 0.10))
	for i: int in [2, 6, 9, 11, 14]:
		beds.append(Vector4(HauntPlan.TRAIL[i].x, HauntPlan.TRAIL[i].y, 26.0, 0.16))
	for bed: Vector4 in beds:
		var paint: FogMaterial = FogMaterial.new()
		paint.density = bed.w * Settings.mist
		paint.albedo = MIST
		paint.height_falloff = 0.9
		paint.edge_fade = 0.7
		var mist: FogVolume = FogVolume.new()
		mist.size = Vector3(bed.z, 3.4, bed.z)
		mist.position = Vector3(bed.x, height(bed.x, bed.y) + 1.0, bed.y)
		mist.material = paint
		add_child(mist)
