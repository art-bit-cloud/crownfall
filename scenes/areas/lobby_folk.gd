class_name LobbyFolk
extends Node3D
## One of the two shapeshifters that live in the Captive Sky: the smith, who works at his anvil, and the trader, who studies a coin.
## Each has his own work and stops it to look at the hero who comes near. Made by art/folk.py; they look to +Z.

## The hammer fell on the iron, there.
signal struck(where: Vector3)

const GROUP: StringName = &"lobby_folk"
const SMITH: String = "res://assets/models/smith.glb"
const TRADER: String = "res://assets/models/trader.glb"
## Seconds of the clip "work" in which the hammer falls, and where the hot iron is, from the smith (BLOWS and PIECE in art/folk_moves.py).
const BLOWS: Array[float] = [1.0, 2.5, 4.0]
const ANVIL: Vector3 = Vector3(0.0, 0.0, 0.80)
const PIECE: Vector3 = Vector3(0.03, 0.65, 0.80)
const BLEND: float = 0.5
## Metres around each one where nobody walks.
const ROOM: float = 0.62

var _file: String
var _work: StringName
var _moves: AnimationPlayer
var _sparks: CPUParticles3D
var _lamp: OmniLight3D
var _before: float = 0.0


static func smith() -> LobbyFolk:
	var one: LobbyFolk = LobbyFolk.new()
	one.name = "Smith"
	one._file = SMITH
	one._work = &"work"
	return one


static func trader() -> LobbyFolk:
	var one: LobbyFolk = LobbyFolk.new()
	one.name = "Trader"
	one._file = TRADER
	one._work = &"wares"
	return one


func _ready() -> void:
	add_to_group(GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var model: Node3D = (load(_file) as PackedScene).instantiate()
	add_child(model)
	Ink.draw(model)
	if _file == TRADER:
		# there is little here for the brass of his arm to mirror, and all metal it would be black
		for node: Node in model.find_children("Trader*", "MeshInstance3D", true, false):
			var skin: BaseMaterial3D = (node as MeshInstance3D).get_surface_override_material(0) as BaseMaterial3D
			skin.metallic = 0.45
	_moves = model.find_child("AnimationPlayer", true, false)
	for clip: StringName in [_work, &"greet"] as Array[StringName]:
		_moves.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_moves.play(_work)
	_fill(Vector3.ZERO, ROOM, 1.7)
	if _file == SMITH:
		_fill(ANVIL, 0.42, 0.9)
		_sparks = _make_sparks()
		add_child(_sparks)
		_lamp = OmniLight3D.new()
		_lamp.position = PIECE + Vector3.UP * 0.25
		_lamp.light_color = Color(1.0, 0.50, 0.18)
		_lamp.omni_range = 3.2
		_lamp.light_energy = 0.5
		add_child(_lamp)


## The hero is near, or went away.
func attend(is_near: bool) -> void:
	var wanted: StringName = &"greet" if is_near else _work
	if _moves.current_animation != wanted:
		_moves.play(wanted, BLEND)
		_before = INF


func _process(delta: float) -> void:
	if _sparks == null:
		return
	_lamp.light_energy = move_toward(_lamp.light_energy, 0.5, delta * 9.0)
	if _moves.current_animation != _work:
		return
	var now: float = _moves.current_animation_position
	for blow: float in BLOWS:
		if _before < blow and now >= blow:
			_strike()
	_before = now


func _strike() -> void:
	_sparks.restart()
	_lamp.light_energy = 3.2
	struck.emit(to_global(PIECE))


## A round wall that stops the feet and lets the camera pass.
func _fill(at: Vector3, radius: float, height: float) -> void:
	var form: CylinderShape3D = CylinderShape3D.new()
	form.radius = radius
	form.height = height
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = form
	shape.position = at + Vector3.UP * height * 0.5
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(shape)
	add_child(body)


func _make_sparks() -> CPUParticles3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.disable_fog = true
	var grain: BoxMesh = BoxMesh.new()
	grain.size = Vector3(0.0045, 0.034, 0.0045)
	grain.material = paint
	var cloud: CPUParticles3D = CPUParticles3D.new()
	cloud.mesh = grain
	cloud.emitting = false
	cloud.one_shot = true
	cloud.explosiveness = 0.95
	cloud.amount = Settings.amount(56)
	cloud.lifetime = 0.55
	cloud.position = PIECE
	cloud.direction = Vector3(0.0, 0.7, 0.6)
	cloud.spread = 65.0
	cloud.initial_velocity_min = 1.2
	cloud.initial_velocity_max = 4.2
	cloud.gravity = Vector3.DOWN * 8.0
	cloud.particle_flag_align_y = true
	cloud.scale_amount_min = 0.3
	cloud.scale_amount_max = 1.2
	cloud.color_ramp = Gradient.new()
	cloud.color_ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	cloud.color_ramp.colors = PackedColorArray([Color(6.0, 3.6, 1.4), Color(4.0, 1.2, 0.2), Color(0.5, 0.05, 0.0)])
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cloud


## The forge with the face of its owner (art/smithy.py): only names come in the file, and here they become the stone and the iron of the place.
## fire: the mesh of the flames of the braziers.
static func forge(fire: Mesh) -> Node3D:
	var whole: Node3D = (load("res://assets/props/smithy.glb") as PackedScene).instantiate()
	whole.name = "Smithy"
	var sheets: Dictionary[String, Material] = _sheets()
	for node: Node in whole.find_children("*", "MeshInstance3D", true, false):
		var piece: MeshInstance3D = node as MeshInstance3D
		for i: int in piece.mesh.get_surface_count():
			piece.set_surface_override_material(i, sheets[piece.mesh.surface_get_material(i).resource_name])
	var flames: MeshInstance3D = MeshInstance3D.new()
	flames.name = "Flames"
	flames.mesh = fire
	var box: AABB = fire.get_aabb()
	var size: Vector3 = Vector3(1.05 / box.size.x, 0.85 / box.size.y, 0.75 / box.size.z)
	flames.basis = Basis.from_scale(size)
	flames.position = Vector3(0.0, 0.76, 0.10) - Vector3(box.get_center().x, box.position.y, box.get_center().z) * size
	flames.lod_bias = 128.0
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	whole.add_child(flames)
	for at: Array in [[Vector3(0.0, 1.15, 0.25), 3.0, 2.6], [Vector3(0.0, 1.05, 1.7), 6.0, 1.1]]:
		var light: OmniLight3D = OmniLight3D.new()
		light.position = at[0]
		light.omni_range = at[1]
		light.light_energy = at[2]
		light.light_color = Color(1.0, 0.47, 0.17)
		whole.add_child(light)
	return whole


static func _sheets() -> Dictionary[String, Material]:
	var stone: ShaderMaterial = ShaderMaterial.new()
	stone.shader = load("res://scenes/areas/shaders/sketch_stone.gdshader")
	for pair: Array in [["map_a", load("res://assets/textures/map/rock_wall_08_a.png")], ["map_b", load("res://assets/textures/map/rock_wall_08_b.png")],
			["scale", 0.55], ["tint", Vector3(0.40, 0.43, 0.52)], ["moss", 0.0], ["relief", 1.1], ["saturation", 0.1]]:
		stone.set_shader_parameter(pair[0], pair[1])
	var wood: StandardMaterial3D = StandardMaterial3D.new()
	wood.albedo_texture = load("res://assets/textures/map/medieval_wood_a.png")
	wood.albedo_color = Color(0.62, 0.50, 0.42)
	wood.roughness = 0.8
	wood.uv1_triplanar = true
	wood.uv1_scale = Vector3.ONE * 0.9
	var hide_sheet: StandardMaterial3D = StandardMaterial3D.new()
	hide_sheet.albedo_color = Color(0.13, 0.055, 0.035)
	hide_sheet.roughness = 0.7
	var coal: StandardMaterial3D = StandardMaterial3D.new()
	coal.albedo_color = Color(0.5, 0.08, 0.01)
	coal.emission_enabled = true
	coal.emission = Color(1.0, 0.27, 0.04)
	coal.emission_energy_multiplier = 2.6
	var water: StandardMaterial3D = StandardMaterial3D.new()
	water.albedo_color = Color(0.012, 0.016, 0.03)
	water.roughness = 0.05
	water.metallic_specular = 0.8
	return {"stone": stone, "iron": load("res://assets/map/heaven/iron.tres"), "wood": wood, "hide": hide_sheet, "coal": coal, "water": water}
