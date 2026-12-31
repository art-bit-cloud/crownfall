class_name CircusLab
extends Node3D
## A walk through the kingdom of the jester king. Usage: Crownfall.exe -- --circo. Nothing is saved, nothing of the rest of the game is loaded.
## With --lona it starts inside the great tent. Keys: F7 another class, F4 back to the gate, Esc leaves.

const HUD: PackedScene = preload("res://ui/hud/hud.tscn")
## Low, as in the drawing: the gate is tall.
const VIEW: float = -7.0
## The inside of the tent is beyond the hills.
const FAR: Vector3 = Vector3(0.0, 0.0, 1200.0)

var director: EncounterDirector = EncounterDirector.new()
var hud: Hud = HUD.instantiate()
var land: CircusKingdom
var tent: CircusTent

var _curtain: ColorRect = ColorRect.new()
var _is_passing: bool = false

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
	_curtain.color = Color.BLACK
	_curtain.modulate.a = 0.0
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	gui.add_child(_curtain)
	player.become(Session.hero)
	_sharpen()
	get_viewport().size_changed.connect(_sharpen)
	restart()
	if OS.get_cmdline_user_args().has("--lona"):
		go_in()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## What scares only scares once: a new walk is a new circus.
func _make_land() -> void:
	if land != null:
		land.free()
	if tent != null:
		tent.free()
		tent = null
	($Key as Node3D).show()
	($Rim as Node3D).show()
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


func is_inside() -> bool:
	return tent != null and tent.visible


## The town sleeps while the hero is in the tent.
func go_in() -> void:
	if tent == null:
		tent = CircusTent.new()
		tent.position = FAR
		tent.world = CircusTent.air()
		tent.hero = player
		add_child(tent)
	_wake(tent, land)
	_put(FAR + CircusTent.START, Vector3.FORWARD)


func go_out() -> void:
	_wake(land, tent)
	_put(CircusKingdom.OUTSIDE, Vector3.BACK)


func _wake(place: CircusPlace, other: CircusPlace) -> void:
	other.hide()
	other.process_mode = Node.PROCESS_MODE_DISABLED
	place.show()
	place.process_mode = Node.PROCESS_MODE_INHERIT
	($Environment as WorldEnvironment).environment = place.world
	($Key as Node3D).visible = place == land
	($Rim as Node3D).visible = place == land
	_sharpen()


func _put(where: Vector3, ahead: Vector3) -> void:
	player.respawn(where)
	player.set_armed(true)
	player.visual.rotation.y = ViewMath.facing_yaw(ahead)
	rig.look_to(ahead, VIEW)


## Black, the other place, and light again.
func _pass(change: Callable) -> void:
	_is_passing = true
	player.has_controls = false
	var here: CircusKingdom = land
	var veil: Tween = create_tween()
	veil.tween_property(_curtain, ^"modulate:a", 1.0, 0.45)
	await veil.finished
	if land == here:
		change.call()
	await get_tree().create_timer(0.35).timeout
	player.has_controls = true
	_is_passing = false
	create_tween().tween_property(_curtain, ^"modulate:a", 0.0, 0.7)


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
	if is_inside():
		_put(FAR + CircusTent.START, Vector3.FORWARD)
	else:
		_put(CircusKingdom.START, Vector3.FORWARD)


func _physics_process(_delta: float) -> void:
	HitStop.advance()
	player.view_yaw = rig.get_view_yaw()
	if _is_passing:
		return
	if is_inside():
		if player.global_position.z - FAR.z > CircusTent.DOOR:
			_pass(go_out)
	elif player.global_position.distance_to(CircusKingdom.DOOR) < 2.3:
		_pass(go_in)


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
			var was_inside: bool = is_inside()
			_make_land()
			if was_inside:
				go_in()
			else:
				restart()
		KEY_ESCAPE:
			get_tree().quit()
