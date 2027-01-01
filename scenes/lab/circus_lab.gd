class_name CircusLab
extends Node3D
## A walk through the kingdom of the jester king. Usage: Crownfall.exe -- --circo. Nothing is saved, nothing of the rest of the game is loaded.
## With --lona it starts inside the great tent, with --luta in the fight with the king.
## Keys: F7 another class, F4 again from where you are, F2 the second part of the king, F3 little health, Esc leaves.

const HUD: PackedScene = preload("res://ui/hud/hud.tscn")
## Low, as in the drawing: the gate is tall.
const VIEW: float = -7.0
## The inside of the tent is beyond the hills.
const FAR: Vector3 = Vector3(0.0, 0.0, 1200.0)
const KING: PackedScene = preload("res://scenes/enemies/bosses/jester_king.tscn")
const FIGHTER: Vector3 = Vector3(0.0, 0.05, 8.0)
const KING_PLACE: Vector3 = Vector3(0.0, 0.05, -1.5)
## Seconds on the floor before the king wants to play again.
const AGAIN: float = 3.2

var director: EncounterDirector = EncounterDirector.new()
var hud: Hud = HUD.instantiate()
var land: CircusKingdom
var tent: CircusTent
var king: JesterKing

var _curtain: ColorRect = ColorRect.new()
var _is_passing: bool = false
var _fallen: float = 0.0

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
	player.was_hit.connect(_on_hero_hit)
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
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--lona") or args.has("--luta"):
		go_in()
	if args.has("--luta"):
		fight()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## What scares only scares once: a new walk is a new circus.
func _make_land() -> void:
	_take_king_away()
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
	land.raise = _raise_doll
	add_child(land)
	land.seat_sleepers()
	if is_node_ready():
		_sharpen()


## In the lab the hero is of the first level, so they hurt less than in the game.
func _raise_doll(where: Vector3, turn: float) -> void:
	var doll: CircusDoll = CircusTrip.DOLL.instantiate()
	doll.setup(player, director, effects, 1.0, 0.4)
	land.add_child(doll)
	doll.global_position = where
	doll.visual.rotation.y = ViewMath.facing_yaw(Vector3(sin(turn), 0.0, cos(turn)))


func is_inside() -> bool:
	return tent != null and tent.visible


## The king comes to the ring, whoever is in it already.
func _call_king() -> void:
	_take_king_away()
	_fallen = 0.0
	var hero: Vector3 = player.global_position - FAR
	var spot: Vector3 = KING_PLACE
	if Vector2(hero.x - spot.x, hero.z - spot.z).length() < 6.0:
		spot = Vector3(hero.x, 0.05, hero.z) + (Vector3(-hero.x, 0.0, -hero.z).normalized() if Vector2(hero.x, hero.z).length() > 0.5 else Vector3.FORWARD) * 7.0
	king = KING.instantiate()
	king.greets = true
	king.setup(player, director, effects, 1.0, 1.0)
	king.position = spot
	tent.add_child(king)
	king.visual.rotation.y = ViewMath.facing_yaw(king._toward())
	JesterPuff.at(effects, king.global_position + Vector3.UP * 1.2, 60, 5.0)
	hud.show_boss(king, &"BOSS_JESTER")
	tent.begin_fight(king)


## The fight from its start, with the hero in his place.
func fight() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	_take_king_away()
	_put(FAR + FIGHTER, Vector3.FORWARD)
	_call_king()


func _take_king_away() -> void:
	for old: Node in get_tree().get_nodes_in_group(&"enemies"):
		if old is JesterKing and is_ancestor_of(old):
			old.free()
	if is_instance_valid(king):
		king.free()
	king = null


func _on_hero_hit(heavy: bool) -> void:
	rig.shake(0.35 if heavy else 0.2)
	if is_inside():
		tent.cheer()


func bring_to(share: float) -> void:
	if is_instance_valid(king) and king.is_alive() and king.state != Enemy.State.ROAR:
		var gone: int = king.health.health - floori(king.health.max_health * share)
		if gone > 0:
			king.health.damage(gone)


## The town sleeps while the hero is in the tent.
func go_in() -> void:
	if tent == null:
		tent = CircusTent.new()
		tent.position = FAR
		tent.world = CircusTent.air()
		tent.hero = player
		add_child(tent)
		tent.called.connect(_call_king)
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


func _physics_process(delta: float) -> void:
	HitStop.advance()
	player.view_yaw = rig.get_view_yaw()
	if player.is_dead() and is_instance_valid(king):
		_fallen += delta
		if _fallen >= AGAIN:
			fight()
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
			if is_inside() and tent.has_fight():
				fight()
			else:
				restart()
		KEY_F4:
			if is_instance_valid(king) and is_inside():
				fight()
				return
			var was_inside: bool = is_inside()
			_make_land()
			if was_inside:
				go_in()
			else:
				restart()
		KEY_F2:
			bring_to(0.5)
		KEY_F3:
			bring_to(0.1)
		KEY_ESCAPE:
			get_tree().quit()
