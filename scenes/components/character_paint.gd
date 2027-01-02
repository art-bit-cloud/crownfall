extends RefCounted
## What each character is made of. The images of the models say only the color: these looks tell the shaders which grey is steel,
## which cloth keeps its own color and where there is skin. Who is not here keeps the plain material, as the Ceifador.

const ARMOUR: Shader = preload("res://scenes/components/armour.gdshader")
const ARMOUR_END: Shader = preload("res://scenes/components/armour_end.gdshader")
const CARRION: Shader = preload("res://scenes/components/carrion.gdshader")
const CARRION_END: Shader = preload("res://scenes/components/carrion_end.gdshader")
const PLAIN_DYE: Shader = preload("res://scenes/components/plain_dye.gdshader")
const SCRATCHES: Texture2D = preload("res://assets/models/hero_metal_normal.png")
const THREADS: Texture2D = preload("res://assets/models/hero_cloth_normal.png")

## By the start of the name of the color image.
const WORN: Dictionary[String, Dictionary] = {
	"hero_Color": {},
	"set_eagle": {},
	"set_silver": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.45, &"wear_apart": 1.0, &"steel": Color(0.66, 0.68, 0.72), &"shade": Vector3(1.0, 0.86, 0.74)},
	"ruin_": {},
	# The bodies of the skins (GearSkin.BODIES) come before the ones of their class, whose names begin in the same way.
	"fighter_v2_": {&"own_cloth": 1.0, &"gold_share": 1.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.80, &"dull_cloth": 1.0, &"shade": Vector3(0.62, 0.55, 0.50)},
	"ninja_v2_": {&"own_cloth": 1.0, &"skin": 1.0, &"gold_share": 1.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.85, &"dull_cloth": 1.0, &"shade": Vector3(0.50, 0.47, 0.52)},
	"reaper_v3_": {&"own_cloth": 1.0, &"gold_share": 1.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.92, &"dull_cloth": 1.0, &"shade": Vector3(0.27, 0.25, 0.31)},
	"necromancer_v2_": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.7, &"shade": Vector3(0.46, 0.44, 0.38)},
	"algoz_v3_": {&"own_cloth": 1.0, &"gold_share": 1.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.92, &"dull_cloth": 1.0, &"shade": Vector3(0.24, 0.22, 0.24)},
	"bellringer_v2_": {&"own_cloth": 1.0, &"gold_share": 1.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.85, &"shade": Vector3(1.0, 0.95, 0.88)},
	"fighter_": {&"own_cloth": 1.0, &"skin": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"steel_share": 0.7, &"asks_metal": 1.0, &"shade": Vector3(0.52, 0.42, 0.34)},
	"ninja_": {&"own_cloth": 1.0, &"skin": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"steel_share": 1.0, &"asks_metal": 0.75, &"blackened": 0.8, &"shade": Vector3(0.62, 0.60, 0.64)},
	"necromancer_": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"steel_share": 0.8, &"asks_metal": 1.0, &"shade": Vector3(0.40, 0.35, 0.38)},
	"algoz_": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"asks_metal": 0.85, &"blackened": 0.95, &"shade": Vector3(0.36, 0.34, 0.39)},
	"bellringer_": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"steel_share": 0.0, &"shade": Vector3(0.66, 0.60, 0.50)},
	"crow_mage_": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"steel_share": 0.0, &"shade": Vector3(0.62, 0.60, 0.62)},
	"zombie_v2_": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.35, &"steel": Color(0.50, 0.49, 0.48), &"shade": Vector3(0.95, 0.92, 0.84)},
	"inquisitor_Color": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.6, &"shade": Vector3(0.95, 0.92, 0.88)},
	"penitent_Color": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"steel_share": 0.0, &"shade": Vector3(0.64, 0.55, 0.43)},
	"stump_Color": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"steel_share": 0.0, &"shade": Vector3(0.62, 0.64, 0.52)},
	"crossbow_Color": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.5, &"shade": Vector3(0.95, 0.93, 0.95)},
	"king_Color": {&"own_cloth": 1.0, &"gilded": 0.4, &"shade": Vector3(0.75, 0.72, 0.70)},
	"overseer_Color": {&"own_cloth": 1.0, &"gilded": 0.3, &"shade": Vector3(0.80, 0.76, 0.70)},
	"guardian_": {&"own_cloth": 1.0, &"gilded": 0.35, &"shade": Vector3(0.72, 0.70, 0.68)},
	"bishop_Color": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"steel_share": 0.0, &"shade": Vector3(0.80, 0.72, 0.60)},
	"duelist_Color": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0, &"asks_metal": 1.0, &"blackened": 0.8, &"shade": Vector3(0.78, 0.82, 1.25)},
	"jester_king_Color": {&"own_cloth": 1.0, &"gold_share": 0.0, &"gilded": 0.0},
}
const DEAD: Dictionary[String, Dictionary] = {
	"skeleton_Color": {},
	"zombie_Color": {&"iron_share": 0.0, &"bone": Color(0.60, 0.62, 0.50)},
	"minotaur_Color": {},
	"chainer_": {&"bone": Color(0.62, 0.54, 0.47)},
	"devourer_": {&"iron_share": 0.0, &"bone": Color(0.55, 0.53, 0.50)},
	"ember_Color": {&"iron_share": 0.4, &"embers": 1.0},
}


static var _dyed: Dictionary[Array, ShaderMaterial] = {}


## Null for who keeps the plain material.
static func of(paint: BaseMaterial3D) -> ShaderMaterial:
	if paint.albedo_texture == null or paint.normal_texture == null or paint.roughness_texture == null:
		return null
	var file: String = paint.albedo_texture.resource_path.get_file()
	var made: ShaderMaterial = _look(file, WORN, ARMOUR)
	if made == null:
		made = _look(file, DEAD, CARRION)
	if made == null:
		return null
	made.set_shader_parameter(&"albedo_map", paint.albedo_texture)
	made.set_shader_parameter(&"normal_map", paint.normal_texture)
	made.set_shader_parameter(&"orm_map", paint.roughness_texture)
	made.set_shader_parameter(&"scratch_map", SCRATCHES)
	made.set_shader_parameter(&"thread_map", THREADS)
	if paint.emission_enabled and paint.emission_texture != null:
		made.set_shader_parameter(&"glow_map", paint.emission_texture)
		made.set_shader_parameter(&"glow", paint.emission_energy_multiplier)
	return made



static func _plain(paint: BaseMaterial3D) -> ShaderMaterial:
	var made: ShaderMaterial = ShaderMaterial.new()
	made.shader = PLAIN_DYE
	made.next_pass = paint.next_pass
	made.set_shader_parameter(&"albedo_map", paint.albedo_texture)
	made.set_shader_parameter(&"normal_map", paint.normal_texture)
	made.set_shader_parameter(&"orm_map", paint.roughness_texture)
	if paint.emission_enabled:
		made.set_shader_parameter(&"glow_map", paint.emission_texture)
		made.set_shader_parameter(&"glow", paint.emission_energy_multiplier)
	return made


static func _look(file: String, looks: Dictionary[String, Dictionary], shader: Shader) -> ShaderMaterial:
	for start: String in looks:
		if file.begins_with(start):
			var made: ShaderMaterial = ShaderMaterial.new()
			made.shader = shader
			for value: StringName in looks[start]:
				made.set_shader_parameter(value, looks[start][value])
			return made
	return null


static func is_ours(paint: Material) -> bool:
	return paint is ShaderMaterial and (paint as ShaderMaterial).shader in [ARMOUR, CARRION]


## The same paint with cloth and metal in other colors. How light and how dark each part is stays.
## The finish has other values of the shader, for who asks more than a color.
static func dyed(paint: Material, cloth: Color, metal: Color, finish: Dictionary = {}) -> Material:
	# A part of one flat color, as the lining of a coat, stays: without an image the dye would turn it white.
	if paint is BaseMaterial3D and (paint as BaseMaterial3D).albedo_texture == null:
		return paint
	var key: Array = [paint, cloth, metal, finish]
	if not _dyed.has(key):
		var made: ShaderMaterial = paint.duplicate() as ShaderMaterial if is_ours(paint) else _plain(paint as BaseMaterial3D)
		made.set_shader_parameter(&"cloth_dye", cloth)
		made.set_shader_parameter(&"metal_dye", metal)
		made.set_shader_parameter(&"dye_share", 0.72)
		for value: StringName in finish:
			made.set_shader_parameter(value, finish[value])
		_dyed[key] = made
	return _dyed[key]


## The same paint going away. Null for who is not painted here.
static func ending(paint: Material) -> ShaderMaterial:
	# The living shadow knows how to go away by itself.
	if paint is ShaderMaterial and (paint as ShaderMaterial).shader == LivingShadow.BODY:
		return paint as ShaderMaterial
	if not is_ours(paint):
		return null
	var end: ShaderMaterial = paint.duplicate() as ShaderMaterial
	end.shader = ARMOUR_END if end.shader == ARMOUR else CARRION_END
	end.next_pass = null
	return end
