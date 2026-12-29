class_name BossLab
extends Node3D
## A place apart to fight the two bosses of the sketches. Usage: Crownfall.exe -- --chefes. Nothing is saved, nothing of the kingdom is loaded.
## Keys: F5 the bishop, F6 the duelist, F7 another class, R again, F2 the second part, F3 little health, Esc leaves.

const BOSSES: Dictionary[StringName, PackedScene] = {
	&"bishop": preload("res://scenes/enemies/bosses/wax_bishop.tscn"), &"duelist": preload("res://scenes/enemies/bosses/mirror_duelist.tscn"),
}
const NAMES: Dictionary[StringName, String] = {&"bishop": "BOSS_BISHOP", &"duelist": "BOSS_DUELIST"}
const HERO_PLACE: Vector3 = Vector3(0.0, 0.05, 8.5)
const BOSS_PLACE: Vector3 = Vector3(0.0, 0.05, -3.5)

var which: StringName = &"bishop"
var boss: GrandBoss
var director: EncounterDirector = EncounterDirector.new()

var _hall: BossHall
var _mirror: FloorMirror
var _bar: HudBar = HudBar.new()
var _name: Label = Label.new()
var _own_bar: HudBar = HudBar.new()
var _hint: Label = Label.new()

@onready var player: Player = $Player
@onready var effects: Effects = $Effects
@onready var rig: CameraRig = $CameraRig
@onready var _eye: Camera3D = $CameraRig/Camera3D
@onready var _key: DirectionalLight3D = $Key
@onready var _rim: DirectionalLight3D = $Rim


static func is_wanted() -> bool:
	return OS.get_cmdline_user_args().has("--chefes")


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
	_build_bars()
	if Duo.is_on:
		Session.reset()
		Session.choose(Duo.classes[0])
		which = Duo.world
		Duo.join(player, self)
		Duo.partner.was_hit.connect(func(heavy: bool) -> void: rig.shake(0.3 if heavy else 0.15))
		_own_bar.hide()
	player.become(Session.hero)
	player.set_armed(true)
	call_boss(which)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func call_boss(who: StringName) -> void:
	which = who
	_take_boss_away()
	if _hall != null:
		remove_child(_hall)
		_hall.free()
	_hall = BossHall.new(who == &"duelist")
	add_child(_hall)
	_set_air()
	restart()


func restart() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	_take_boss_away()
	player.respawn(HERO_PLACE)
	player.set_armed(true)
	boss = BOSSES[which].instantiate()
	boss.setup(player, director, effects, Duo.toughness(), 1.0)
	boss.position = BOSS_PLACE
	add_child(boss)
	boss.visual.rotation.y = PI


func _take_boss_away() -> void:
	for old: Node in get_tree().get_nodes_in_group(&"enemies"):
		if old is Enemy and is_ancestor_of(old):
			old.get_parent().remove_child(old)
			old.free()
	if is_instance_valid(boss):
		boss.free()
	boss = null


func change_class() -> void:
	var at: int = Session.CLASSES.find(player.hero)
	Session.choose(Session.CLASSES[(at + 1) % Session.CLASSES.size()])
	player.become(Session.hero)
	restart()


func _physics_process(_delta: float) -> void:
	HitStop.advance()
	player.view_yaw = rig.get_view_yaw()
	_own_bar.part = float(player.health.health) / player.health.max_health
	var is_here: bool = is_instance_valid(boss) and boss.is_alive()
	_bar.visible = is_here
	if is_here:
		_bar.part = float(boss.health.health) / boss.health.max_health
		_name.text = tr(NAMES[which])
	_hint.text = tr("BOSS_KEYS") if is_here and not player.is_dead() else tr("BOSS_AGAIN")
	if Duo.is_on:
		_hint.text = "1 ou direcional esquerdo: ver habilidades   |   Start ou Esc: escolher outro mundo" if _is_fight_on() else "Y ou R: lutar de novo   |   Start ou Esc: escolher outro mundo"


## With two people, R and Y are blows: the fight begins again only when it is over.
func _is_fight_on() -> bool:
	return is_instance_valid(boss) and boss.is_alive() and not Duo.is_over(player)


func _unhandled_input(event: InputEvent) -> void:
	if not Duo.is_on:
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		Duo.leave()
	elif event.is_action_pressed(&"skill_4") and not _is_fight_on():
		restart()


func _unhandled_key_input(event: InputEvent) -> void:
	if Duo.is_on and event is InputEventKey and (event as InputEventKey).physical_keycode in [KEY_R, KEY_ESCAPE]:
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_F5:
			call_boss(&"bishop")
		KEY_F6:
			call_boss(&"duelist")
		KEY_F7:
			change_class()
		KEY_R:
			restart()
		KEY_F2:
			bring_to(0.5)
		KEY_F3:
			bring_to(0.12)
		KEY_ESCAPE:
			get_tree().quit()


## Takes the health down to a share, as blows would.
func bring_to(share: float) -> void:
	if is_instance_valid(boss) and boss.is_alive() and boss.state != Enemy.State.ROAR:
		var gone: int = boss.health.health - floori(boss.health.max_health * share)
		if gone > 0:
			boss.health.damage(gone)


# --- the place ---------------------------------------------------------------

func _set_air() -> void:
	var glass: bool = which == &"duelist"
	var world: WorldEnvironment = $Environment
	var air: Environment = (load("res://scenes/areas/arena_environment.tres") as Environment).duplicate(true)
	var sky: ProceduralSkyMaterial = air.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = Color(0.36, 0.38, 0.43) if glass else Color(0.055, 0.05, 0.06)
	sky.sky_horizon_color = Color(0.95, 0.96, 1.0) if glass else Color(0.30, 0.24, 0.20)
	sky.ground_horizon_color = Color(0.42, 0.42, 0.45) if glass else Color(0.16, 0.12, 0.09)
	sky.ground_bottom_color = Color(0.02, 0.03, 0.04)
	air.ambient_light_energy = 0.42 if glass else 0.9
	air.volumetric_fog_density = 0.005 if glass else 0.014
	air.volumetric_fog_albedo = Color(0.66, 0.68, 0.74) if glass else Color(0.80, 0.68, 0.55)
	world.environment = air
	_key.light_color = Color(0.92, 0.95, 1.0) if glass else Color(1.0, 0.86, 0.68)
	_key.light_energy = 2.1 if glass else 1.15
	_rim.light_color = Color(0.55, 0.72, 1.0)
	_rim.light_energy = 0.8
	# On the dark glass a sun would be a white hole.
	_key.light_specular = 0.12 if glass else 0.5
	_rim.light_specular = 0.0 if glass else 0.5
	if glass and _mirror == null:
		_mirror = FloorMirror.of(player.visual)
		if Duo.is_here():
			FloorMirror.of(Duo.partner.visual)
	elif not glass and _mirror != null:
		_mirror.queue_free()
		_mirror = null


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
