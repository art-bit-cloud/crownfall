class_name Waystone
extends Node3D
## A stone of the old guard beside the road. Its rune is lit by who comes near, and the spirit of somebody of the same class
## shows the movement, over and over, until the hero has done it too.

enum Rune { DODGE, AIM, SKILLS, POTION }

const STONE: String = "res://assets/map/field/waystone.res"
const GHOST: Shader = preload("res://scenes/areas/shaders/spirit.gdshader")
const NOISE: Texture2D = preload("res://assets/textures/vfx/noise.png")
const COLD: Color = Color(0.45, 0.78, 1.0)
const DONE: Color = Color(1.0, 0.72, 0.28)
## The face of the stone where the rune is, and how big it is.
const FACE: Vector3 = Vector3(0.0, 1.32, 0.215)
const RUNE_SIZE: float = 0.30
## Lines of each sign, from -1 to 1.
const SIGNS: Dictionary[Rune, Array] = {
	Rune.DODGE: [[Vector2(-0.8, 0.8), Vector2(0.0, 0.0), Vector2(-0.8, -0.8)], [Vector2(0.0, 0.8), Vector2(0.8, 0.0), Vector2(0.0, -0.8)]],
	Rune.AIM: [[Vector2(0, 0.62), Vector2(0.62, 0), Vector2(0, -0.62), Vector2(-0.62, 0), Vector2(0, 0.62)], [Vector2(0, 1.05), Vector2(0, 0.30)], [Vector2(0, -1.05), Vector2(0, -0.30)], [Vector2(1.05, 0), Vector2(0.30, 0)], [Vector2(-1.05, 0), Vector2(-0.30, 0)]],
	Rune.SKILLS: [[Vector2(0, 1.0), Vector2(0, -1.0)], [Vector2(-0.86, 0.5), Vector2(0.86, -0.5)], [Vector2(-0.86, -0.5), Vector2(0.86, 0.5)], [Vector2(0, 0.5), Vector2(0.43, -0.25), Vector2(-0.43, -0.25), Vector2(0, 0.5)]],
	Rune.POTION: [[Vector2(-0.24, 0.9), Vector2(0.24, 0.9)], [Vector2(-0.16, 0.9), Vector2(-0.16, 0.3), Vector2(-0.68, -0.5), Vector2(-0.42, -0.95), Vector2(0.42, -0.95), Vector2(0.68, -0.5), Vector2(0.16, 0.3), Vector2(0.16, 0.9)], [Vector2(-0.5, -0.38), Vector2(0.5, -0.38)]],
}
const PAUSE: float = 1.1
## Where the spirit stands, from the stone, and how far its dodge goes.
const SPOT: Vector3 = Vector3(-2.1, 0.0, 0.9)
const DODGE_WAY: Vector3 = Vector3(-3.6, 0.0, 0.0)

var rune: Rune = Rune.DODGE
var is_done: bool = false

var _field: Field
var _paint: StandardMaterial3D = StandardMaterial3D.new()
var _light: OmniLight3D = OmniLight3D.new()
var _ghost: CharacterVisual
var _ghost_paint: ShaderMaterial = ShaderMaterial.new()
var _name: Label3D = Label3D.new()
var _is_awake: bool = false
var _show: Tween
var _glow: Tween


## Call after adding to the tree. toward: where the road goes, so that the face looks at who comes.
func settle(field: Field, at: Vector2, toward: Vector2, p_rune: Rune) -> void:
	rune = p_rune
	_field = field
	global_position = field.ground_point(at.x, at.y) + Vector3.DOWN * 0.12
	rotation.y = atan2(-toward.x, -toward.y)
	var stone: MeshInstance3D = MeshInstance3D.new()
	stone.mesh = load(STONE)
	stone.rotation.z = 0.035
	add_child(stone)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.0, 2.0, 0.42)
	shape.shape = box
	shape.position.y = 1.0
	body.add_child(shape)
	add_child(body)
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.albedo_color = Color(0.05, 0.07, 0.09)
	var sign_mesh: MeshInstance3D = MeshInstance3D.new()
	sign_mesh.mesh = _carve(SIGNS[rune])
	sign_mesh.material_override = _paint
	sign_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_mesh.position = FACE
	stone.add_child(sign_mesh)
	_light.position = FACE + Vector3(0.0, 0.0, 0.7)
	_light.omni_range = 4.0
	_light.light_energy = 0.0
	_light.light_color = COLD
	add_child(_light)


static func _carve(lines: Array) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line: Array in lines:
		for i: int in line.size() - 1:
			var a: Vector2 = line[i] * RUNE_SIZE
			var b: Vector2 = line[i + 1] * RUNE_SIZE
			var along: Vector2 = (b - a).normalized() * 0.016
			var side: Vector2 = along.orthogonal()
			for p: Vector2 in [a - along - side, b + along - side, b + along + side, a - along - side, b + along + side, a - along + side]:
				tool.add_vertex(Vector3(p.x, p.y, 0.0))
	return tool.commit()


## The rune is lit and the spirit comes.
func wake(hero: HeroClass) -> void:
	if _is_awake or is_done:
		return
	_is_awake = true
	_burn(COLD, 0.30)
	if rune == Rune.POTION:
		return
	if _ghost == null:
		_make_ghost(hero)
	_ghost.show()
	_perform(hero, 0)


func rest() -> void:
	if not _is_awake or is_done:
		return
	_is_awake = false
	_burn(Color(0.05, 0.07, 0.09), 0.0)
	_dismiss()


func finish() -> void:
	if is_done:
		return
	is_done = true
	_burn(DONE, 0.30)
	_dismiss()


func _burn(color: Color, energy: float) -> void:
	if _glow != null:
		_glow.kill()
	_glow = create_tween().set_parallel()
	_glow.tween_property(_paint, ^"albedo_color", color * (1.0 if energy == 0.0 else 2.6), 0.5)
	_glow.tween_property(_light, ^"light_color", color if energy > 0.0 else COLD, 0.5)
	_glow.tween_property(_light, ^"light_energy", energy, 0.5)


func _dismiss() -> void:
	if _show != null:
		_show.kill()
	if _ghost == null:
		return
	_show = create_tween()
	_show.tween_method(_fade, float(_ghost_paint.get_shader_parameter(&"strength")), 0.0, 0.5)
	_show.tween_callback(_ghost.hide)


func _make_ghost(hero: HeroClass) -> void:
	_ghost = CharacterVisual.new()
	var empty: Node3D = hero.model.instantiate()
	empty.name = "Model"
	_ghost.add_child(empty)
	add_child(_ghost)
	var sheet: HeroSheet = Session.sheet(hero)
	if sheet.weapon_look != null:
		_ghost.hold_gear(sheet.weapon_look, hero.id, 0, false, hero.trail_color)
	else:
		_ghost.hold(sheet.weapon.data.scene if hero.shows_weapon else null, 0)
	_ghost.take_look(sheet.body_look)
	_ghost.wear(sheet.armor_rarity(), sheet.armor_look(), sheet.helm_look(), sheet.gloves_look())
	_ghost_paint.shader = GHOST
	_ghost_paint.set_shader_parameter(&"noise", NOISE)
	_ghost_paint.set_shader_parameter(&"tint", COLD)
	_ghost_paint.set_shader_parameter(&"strength", 0.0)
	for node: Node in _ghost.find_children("*", "GeometryInstance3D", true, false):
		if node is MeshInstance3D:
			var part: MeshInstance3D = node
			part.material_override = _ghost_paint
			part.material_overlay = null
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			(node as GeometryInstance3D).hide()
	_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name.font_size = 72
	_name.outline_size = 20
	_name.pixel_size = 0.0036
	_name.modulate = Color(0.86, 0.95, 1.0)
	_name.no_depth_test = false
	_name.position.y = 2.35
	_ghost.add_child(_name)


func _fade(value: float) -> void:
	_ghost_paint.set_shader_parameter(&"strength", value)
	_name.modulate.a = value
	_name.outline_modulate.a = value


## One movement, a pause, and the next one.
func _perform(hero: HeroClass, index: int) -> void:
	var way: Vector3 = DODGE_WAY if rune == Rune.DODGE else Vector3.ZERO
	var clip: StringName = &"dodge"
	var ticks: int = Player.DODGE_TICKS
	var title: StringName = &"SKILL_DODGE"
	if rune == Rune.AIM:
		var blow: AttackData = hero.combo[index % hero.combo.size()]
		clip = blow.animation
		ticks = blow.total_ticks()
		title = &""
	elif rune == Rune.SKILLS:
		var which: int = index % hero.skills().size()
		clip = hero.skills()[which].animation
		ticks = hero.skills()[which].total_ticks()
		title = hero.key_of(which)
	_name.text = tr(title) if title != &"" else ""
	var from: Vector3 = _on_ground(SPOT)
	var to: Vector3 = _on_ground(SPOT + way)
	_ghost.position = from
	_ghost.rotation.y = ViewMath.facing_yaw(way if way != Vector3.ZERO else Vector3(-0.6, 0.0, 0.8))
	_ghost.play(&"idle")
	if _show != null:
		_show.kill()
	_show = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_show.tween_method(_fade, 0.0, 1.0, 0.35)
	_show.tween_interval(0.25)
	_show.tween_callback(_ghost.play.bind(clip, ticks, 0.05))
	if way != Vector3.ZERO:
		_show.tween_property(_ghost, ^"position", to, ticks / 60.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	else:
		_show.tween_interval(ticks / 60.0)
	_show.tween_callback(_ghost.play.bind(&"idle", 0, 0.2))
	_show.tween_interval(0.35)
	_show.tween_method(_fade, 1.0, 0.0, 0.35)
	_show.tween_interval(PAUSE - 0.6)
	_show.tween_callback(_perform.bind(hero, index + 1))


## A place beside the stone, on the grass and not under it.
func _on_ground(from: Vector3) -> Vector3:
	var place: Vector3 = to_global(from)
	var local: Vector3 = _field.to_local(place)
	return to_local(_field.ground_point(local.x, local.z))
