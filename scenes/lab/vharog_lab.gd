class_name VharogLab
extends Node3D
## An isolated swamp to fight Vharog. Usage: Crownfall.exe -- --vharog. Nothing is saved and nothing of the kingdom is loaded.
## Keys: R starts again, F2 takes him to the change, F3 to the last fifth, Esc leaves.

const BOSS: PackedScene = preload("res://scenes/enemies/vharog/vharog.tscn")
const HERO_PLACE: Vector3 = Vector3(0.0, 0.05, 9.0)
const BOSS_PLACE: Vector3 = Vector3(0.0, 0.05, -3.0)
const RADIUS: float = 17.0
const WET: Array[Vector3] = [Vector3(-6.0, 0.0, -5.0), Vector3(7.0, 0.0, 1.0), Vector3(-3.0, 0.0, 7.5), Vector3(4.0, 0.0, -9.0)]
const WET_RADIUS: float = 3.4
const SOLID: int = 65
## Shallow water with a soft and crooked border, so that nobody takes it for a danger.
const WATER: String = """
shader_type spatial;
render_mode depth_draw_never, shadows_disabled, specular_disabled;
varying vec3 where;
void vertex() {
	where = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float crooked = sin(where.x * 2.1 + where.z * 0.7) * 0.05 + sin(where.z * 3.3 - where.x) * 0.04 + sin(where.x * 5.7 + 1.3) * 0.02;
	float far = length(UV - 0.5) * 2.0 + crooked;
	ALBEDO = vec3(0.030, 0.038, 0.022);
	ROUGHNESS = 0.6;
	SPECULAR = 0.15;
	ALPHA = (1.0 - smoothstep(0.55, 0.92, far)) * 0.62;
}
"""

var boss: Vharog
var director: EncounterDirector = EncounterDirector.new()
## How many prizes were given since the last start. It has to be one.
var prizes: int = 0

var _bar: HudBar = HudBar.new()
var _name: Label = Label.new()
var _own_bar: HudBar = HudBar.new()
var _hint: Label = Label.new()

@onready var player: Player = $Player
@onready var effects: Effects = $Effects
@onready var rig: CameraRig = $CameraRig
@onready var _eye: Camera3D = $CameraRig/Camera3D


static func is_wanted() -> bool:
	return OS.get_cmdline_user_args().has("--vharog")


func _ready() -> void:
	Session.is_saving = false
	HitStop.clear()
	Engine.time_scale = 1.0
	add_child(director)
	director.camera = _eye
	player.effects = effects
	player.camera = _eye
	rig.follow(player)
	effects.shook.connect(rig.shake)
	player.was_hit.connect(func(heavy: bool) -> void: rig.shake(0.35 if heavy else 0.2))
	_build_swamp()
	_build_bars()
	player.become(Session.hero)
	player.set_armed(true)
	restart()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func restart() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	if is_instance_valid(boss):
		boss.get_parent().remove_child(boss)
		boss.free()
	prizes = 0
	player.respawn(HERO_PLACE)
	player.set_armed(true)
	boss = BOSS.instantiate()
	boss.setup(player, director, effects, 1.0, 1.0)
	boss.position = BOSS_PLACE
	add_child(boss)
	boss.visual.rotation.y = PI
	boss.is_wet = is_wet
	boss.died.connect(func(_who: Enemy) -> void: prizes += 1)


func is_wet(where: Vector3) -> bool:
	for spot: Vector3 in WET:
		if Vector2(where.x - spot.x, where.z - spot.z).length() < WET_RADIUS:
			return true
	return false


func _physics_process(_delta: float) -> void:
	HitStop.advance()
	player.view_yaw = rig.get_view_yaw()
	_own_bar.part = float(player.health.health) / player.health.max_health
	var is_here: bool = is_instance_valid(boss) and boss.is_alive()
	_bar.visible = is_here
	if is_here:
		_bar.part = float(boss.health.health) / boss.health.max_health
		_name.text = tr("VHAROG_KING") if boss.is_king else tr("VHAROG_NAME")
	_hint.text = tr("VHAROG_KEYS") if is_here and not player.is_dead() else tr("VHAROG_AGAIN")


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_R:
			restart()
		KEY_F2:
			bring_to(0.5)
		KEY_F3:
			bring_to(0.2)
		KEY_ESCAPE:
			get_tree().quit()


## Takes the health down to a share, as blows would.
func bring_to(share: float) -> void:
	if is_instance_valid(boss) and boss.is_alive():
		var gone: int = boss.health.health - floori(boss.health.max_health * share)
		if gone > 0:
			boss.health.damage(gone)


# --- the place ---------------------------------------------------------------

func _paint(texture: String, size: float, tint: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_texture = load("res://assets/textures/map/%s_a.png" % texture)
	paint.albedo_color = tint
	paint.roughness = 0.85
	paint.uv1_triplanar = true
	paint.uv1_world_triplanar = true
	paint.uv1_scale = Vector3.ONE / size
	return paint


func _solid(mesh: Mesh, shape: Shape3D, where: Vector3, turn: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = SOLID
	body.collision_mask = 0
	body.position = where
	body.rotation = turn
	var drawn: MeshInstance3D = MeshInstance3D.new()
	drawn.mesh = mesh
	body.add_child(drawn)
	var touch: CollisionShape3D = CollisionShape3D.new()
	touch.shape = shape
	body.add_child(touch)
	add_child(body)
	return body


func _box(size: Vector3, where: Vector3, turn: Vector3, paint: Material) -> StaticBody3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = paint
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	return _solid(mesh, shape, where, turn)


func _build_swamp() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 7
	var mud: StandardMaterial3D = _paint("mud_forest", 3.2, Color(0.62, 0.66, 0.58))
	var stone: StandardMaterial3D = _paint("rock_wall_08", 2.4, Color(0.50, 0.55, 0.50))
	var bark: StandardMaterial3D = _paint("bark_willow_02", 1.6, Color(0.55, 0.55, 0.48))
	_box(Vector3(90.0, 1.0, 90.0), Vector3(0.0, -0.5, 0.0), Vector3.ZERO, mud)
	# A gentle ramp, to see the soles follow the slope.
	_box(Vector3(6.0, 1.0, 6.0), Vector3(11.5, -0.27, -7.0), Vector3(0.0, 0.0, deg_to_rad(7.0)), mud)
	var sides: int = 28
	for i: int in sides:
		var angle: float = TAU * i / sides
		var high: float = dice.randf_range(2.6, 4.2)
		_box(Vector3(4.2, high, 1.4), Vector3(sin(angle), 0.0, cos(angle)) * (RADIUS + 0.7) + Vector3.UP * (high * 0.5 - 0.3), Vector3(0.0, angle + dice.randf_range(-0.07, 0.07), 0.0), stone)
	for where: Vector3 in [Vector3(-10.5, 0.0, 3.0), Vector3(9.0, 0.0, 9.0), Vector3(-7.0, 0.0, -11.5)]:
		var trunk: CylinderMesh = CylinderMesh.new()
		trunk.top_radius = 0.42
		trunk.bottom_radius = 0.75
		trunk.height = 7.0
		trunk.material = bark
		var touch: CylinderShape3D = CylinderShape3D.new()
		touch.radius = 0.65
		touch.height = 7.0
		_solid(trunk, touch, where + Vector3.UP * 3.2, Vector3(dice.randf_range(-0.08, 0.08), dice.randf() * TAU, dice.randf_range(-0.08, 0.08)))
	var shader: Shader = Shader.new()
	shader.code = WATER
	var water: ShaderMaterial = ShaderMaterial.new()
	water.shader = shader
	# Under every mark of danger.
	water.render_priority = -10
	for spot: Vector3 in WET:
		var disc: PlaneMesh = PlaneMesh.new()
		disc.size = Vector2.ONE * WET_RADIUS * 2.2
		disc.material = water
		var puddle: MeshInstance3D = MeshInstance3D.new()
		puddle.mesh = disc
		puddle.position = spot + Vector3.UP * 0.008
		puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puddle)
	_plant_reeds(dice)


func _plant_reeds(dice: RandomNumberGenerator) -> void:
	var blade: CylinderMesh = CylinderMesh.new()
	blade.top_radius = 0.004
	blade.bottom_radius = 0.018
	blade.height = 1.0
	blade.radial_segments = 4
	blade.rings = 1
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(0.16, 0.20, 0.09)
	blade.material = paint
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = blade
	many.instance_count = 900
	for i: int in many.instance_count:
		var angle: float = floorf(dice.randf() * 26.0) / 26.0 * TAU + dice.randf_range(-0.06, 0.06)
		var place: Vector3 = Vector3(sin(angle), 0.0, cos(angle)) * dice.randf_range(RADIUS - 2.0, RADIUS - 0.2)
		var tall: float = dice.randf_range(0.7, 1.9)
		var lean: Basis = Basis.from_euler(Vector3(dice.randf_range(-0.22, 0.22), dice.randf() * TAU, dice.randf_range(-0.22, 0.22)))
		many.set_instance_transform(i, Transform3D(lean * Basis.from_scale(Vector3(1.0, tall, 1.0)), place + Vector3.UP * tall * 0.5))
	var reeds: MultiMeshInstance3D = MultiMeshInstance3D.new()
	reeds.multimesh = many
	add_child(reeds)


func _build_bars() -> void:
	var gui: CanvasLayer = CanvasLayer.new()
	gui.name = "Gui"
	add_child(gui)
	for part: Control in [_bar, _own_bar, _hint]:
		gui.add_child(part)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_bar.offset_left = -420.0
	_bar.offset_right = 420.0
	_bar.offset_top = 84.0
	_bar.offset_bottom = 106.0
	_bar.color = Color("5f8f2a")
	_bar.add_child(_name)
	_name.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_name.offset_top = -48.0
	_name.offset_bottom = -4.0
	_name.theme_type_variation = &"HudHeading"
	_name.add_theme_font_size_override(&"font_size", 32)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_own_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_own_bar.offset_left = 60.0
	_own_bar.offset_right = 440.0
	_own_bar.offset_top = -90.0
	_own_bar.offset_bottom = -66.0
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_hint.offset_left = 60.0
	_hint.offset_top = -54.0
	_hint.add_theme_font_size_override(&"font_size", 20)
	_hint.modulate = Color(1.0, 1.0, 1.0, 0.7)
