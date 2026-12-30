class_name VharogLab
extends Node3D
## An isolated swamp to fight Vharog. Usage: Crownfall.exe -- --vharog. Nothing is saved and nothing of the kingdom is loaded.
## Keys: R starts again, F2 takes him to the change, F3 to the last fifth, Esc leaves.

const BOSS: PackedScene = preload("res://scenes/enemies/vharog/vharog.tscn")
const HERO_PLACE: Vector3 = Vector3(0.0, 0.05, 9.0)
const BOSS_PLACE: Vector3 = Vector3(0.0, 0.05, -3.0)
const SOLID: int = 65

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
	add_child(VharogSwamp.new())
	_darken()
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
	boss.is_wet = VharogSwamp.is_wet
	boss.died.connect(func(_who: Enemy) -> void: prizes += 1)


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

## The common air of the arena, with the painted sky and a haze that turns the distance into layers.
func _darken() -> void:
	var world: WorldEnvironment = $Environment
	var air: Environment = world.environment.duplicate(true) as Environment
	var paint: ShaderMaterial = VharogMarsh.paint("sky")
	paint.set_shader_parameter(&"panorama", load("res://assets/map/field/field_sky.png"))
	air.sky = Sky.new()
	air.sky.sky_material = paint
	air.sky.process_mode = Sky.PROCESS_MODE_QUALITY
	air.background_mode = Environment.BG_SKY
	air.ambient_light_energy = 1.0
	air.fog_enabled = true
	air.fog_light_color = Color(0.105, 0.138, 0.108).linear_to_srgb()
	air.fog_sun_scatter = 0.08
	air.fog_density = 0.0046
	air.fog_aerial_perspective = 0.55
	air.fog_sky_affect = 0.0
	air.volumetric_fog_density = 0.0035
	air.volumetric_fog_albedo = Color(0.66, 0.66, 0.52)
	air.volumetric_fog_sky_affect = 0.0
	world.environment = air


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
