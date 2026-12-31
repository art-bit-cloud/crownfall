class_name CircusLab
extends Node3D
## A walk through the kingdom of the jester king. Usage: Crownfall.exe -- --circo. Nothing is saved, nothing of the rest of the game is loaded.
## Keys: F7 another class, F4 back to the gate, Esc leaves.

const HUD: PackedScene = preload("res://ui/hud/hud.tscn")
## Low, as in the drawing: the gate is tall.
const VIEW: float = -7.0

var director: EncounterDirector = EncounterDirector.new()
var hud: Hud = HUD.instantiate()
var land: CircusKingdom

@onready var player: Player = $Player
@onready var effects: Effects = $Effects
@onready var rig: CameraRig = $CameraRig
@onready var _eye: Camera3D = $CameraRig/Camera3D


static func is_wanted() -> bool:
	return OS.get_cmdline_user_args().has("--circo")


func _ready() -> void:
	Session.is_saving = false
	HitStop.clear()
	Engine.time_scale = 1.0
	add_child(director)
	director.camera = _eye
	_make_land()
	player.effects = effects
	player.camera = _eye
	_eye.far = 700.0
	rig.follow(player)
	effects.shook.connect(rig.shake)
	var gui: CanvasLayer = CanvasLayer.new()
	gui.name = "Gui"
	add_child(gui)
	gui.add_child(hud)
	hud.setup(player)
	player.become(Session.hero)
	_sharpen()
	get_viewport().size_changed.connect(_sharpen)
	restart()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## What scares only scares once: a new walk is a new circus.
func _make_land() -> void:
	if land != null:
		land.free()
	var air: Environment = CircusKingdom.air()
	($Environment as WorldEnvironment).environment = air
	CircusKingdom.light($Key as DirectionalLight3D, $Rim as DirectionalLight3D)
	land = CircusKingdom.new()
	land.world = air
	land.suns = [$Key as DirectionalLight3D, $Rim as DirectionalLight3D]
	land.hero = player
	add_child(land)
	if is_node_ready():
		_sharpen()


## Thin ropes, grass and stripes: the picture is made larger than a small window and then brought down.
func _sharpen() -> void:
	var view: Viewport = get_viewport()
	view.scaling_3d_scale = clampf(1440.0 / maxf(view.get_visible_rect().size.y, get_window().size.y), 1.0, 2.0)
	view.msaa_3d = Viewport.MSAA_4X
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	view.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
	view.positional_shadow_atlas_size = 4096
	RenderingServer.directional_shadow_atlas_set_size(8192, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, false, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_volumetric_fog_volume_size(128, 96)
	($Environment as WorldEnvironment).environment.ssil_enabled = true


func restart() -> void:
	player.respawn(CircusKingdom.START)
	player.set_armed(true)
	player.visual.rotation.y = ViewMath.facing_yaw(Vector3.FORWARD)
	rig.look_to(Vector3.FORWARD, VIEW)


func _physics_process(_delta: float) -> void:
	HitStop.advance()
	player.view_yaw = rig.get_view_yaw()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_F7:
			Session.choose(Session.CLASSES[(Session.CLASSES.find(player.hero) + 1) % Session.CLASSES.size()])
			player.become(Session.hero)
			restart()
		KEY_F4:
			_make_land()
			restart()
		KEY_ESCAPE:
			get_tree().quit()
