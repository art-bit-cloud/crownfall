class_name Main
extends Node3D
## Joins the world, the camera and the screens. The main menu is the throne hall itself, so a match starts without loading.

const MENU_PLACE: Vector3 = Vector3(-36.0, 0.1, 0.0)
const MENU_FACING: Vector3 = Vector3.RIGHT
const FADE_SECONDS: float = 0.35

## Tests and tools turn it off before the scene enters the tree: the match starts at once and nothing is saved.
@export var starts_in_menu: bool = true

var is_playing: bool = false

var _menu_view: Node3D

@onready var arena: Arena = $World/Arena
@onready var player: Player = $World/Arena/Player
@onready var camera_rig: CameraRig = $CameraRig
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var hud: Hud = $GUI/Hud
@onready var screens: ScreenStack = $GUI/Screens
@onready var main_menu: MainMenu = $GUI/Screens/MainMenu
@onready var inventory_screen: InventoryScreen = $GUI/Screens/InventoryScreen
@onready var pause_menu: PauseMenu = $GUI/Screens/PauseMenu
@onready var confirm: ConfirmScreen = $GUI/Screens/ConfirmScreen
@onready var class_screen: ClassScreen = $GUI/Screens/ClassScreen
@onready var body_screen: BodyScreen = $GUI/Screens/BodyScreen
@onready var music: Music = $Music
@onready var _curtain: ColorRect = $GUI/Curtain


func _ready() -> void:
	if ImpactLab.is_called():
		get_tree().change_scene_to_file.call_deferred("res://scenes/lab/impact_lab.tscn")
		return
	if ClassLab.is_wanted():
		get_tree().change_scene_to_file.call_deferred("res://scenes/lab/class_lab.tscn")
	HitStop.clear()
	Engine.time_scale = 1.0
	Input.ignore_joypad_on_unfocused_application = true
	get_tree().auto_accept_quit = false
	arena.set_camera(camera)
	camera_rig.follow(player)
	player.was_hit.connect(func(heavy: bool) -> void: camera_rig.shake(0.35 if heavy else 0.2))
	arena.effects.shook.connect(camera_rig.shake)
	arena.wave_cleared.connect(_on_wave_cleared)
	hud.setup(player, arena)
	music.follow(arena)
	_setup_screens()
	if Bench.is_wanted():
		var bench: Bench = Bench.new()
		bench.arena = arena
		add_child(bench)
	if starts_in_menu and not Bench.is_wanted():
		_enter_menu()
	else:
		is_playing = true
	_update_mouse()


func _setup_screens() -> void:
	screens.effects = arena.effects
	screens.changed.connect(_on_screens_changed)
	inventory_screen.effects = arena.effects
	main_menu.confirm = confirm
	main_menu.continued.connect(_begin)
	main_menu.new_game.connect(_ask_new_game)
	main_menu.class_wanted.connect(_ask_other_class)
	main_menu.body_wanted.connect(_ask_other_body)
	main_menu.quit_wanted.connect(_quit)
	class_screen.previewed.connect(player.become)
	body_screen.previewed.connect(player.try_look)
	body_screen.turned.connect(_turn_hero)
	body_screen.left.connect(_end_body_choice)
	pause_menu.confirm = confirm
	pause_menu.inventory = inventory_screen
	pause_menu.arena = arena
	pause_menu.resumed.connect(screens.close_all)
	pause_menu.menu_wanted.connect(_leave_to_menu)
	get_viewport().gui_focus_changed.connect(func(_control: Control) -> void: arena.effects.play(&"ui_move"))


func _physics_process(_delta: float) -> void:
	HitStop.advance()
	player.view_yaw = camera_rig.get_view_yaw()


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing:
		return
	if event.is_action_pressed(&"inventory") and (screens.top() == null or screens.top() == inventory_screen):
		if screens.top() == null:
			screens.open(inventory_screen)
		else:
			screens.back()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and event.is_action_pressed(&"pause"):
		screens.open(pause_menu)
		get_viewport().set_input_as_handled()
	elif screens.top() == null and event.is_action_pressed(&"equip"):
		hud.equip_card()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and is_playing and screens.top() == null and not Bench.is_wanted():
		screens.open(pause_menu)


func _on_screens_changed() -> void:
	var stops: bool = is_playing and screens.top() != null
	if get_tree().paused and not stops:
		player.hush()
	get_tree().paused = stops
	hud.visible = is_playing and not stops
	_update_mouse()


## The camera turns with the mouse, so the game keeps it.
func _update_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if is_playing and screens.top() == null else Input.MOUSE_MODE_VISIBLE


func _enter_menu() -> void:
	Session.is_saving = false
	Session.load_save()
	arena.spawns_waves = false
	hud.hide()
	player.has_controls = false
	player.respawn(MENU_PLACE)
	player.set_armed(false)
	player.visual.rotation.y = ViewMath.facing_yaw(MENU_FACING) - 0.25
	_menu_view = _make_menu_view()
	add_child(_menu_view)
	screens.has_root = true
	screens.open(main_menu)


## The hero stands on the right, the throne and the fires are out of focus behind him.
func _make_menu_view() -> Node3D:
	var view: Node3D = Node3D.new()
	var side: Vector3 = MENU_FACING.cross(Vector3.UP)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 38.0
	eye.position = MENU_PLACE + MENU_FACING * 4.7 + Vector3.UP * 1.15
	eye.basis = Basis.looking_at(MENU_PLACE + Vector3.UP * 1.22 + side * 0.98 - eye.position)
	var lens: CameraAttributesPractical = CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_far_distance = 7.0
	lens.dof_blur_far_transition = 9.0
	lens.dof_blur_amount = 0.07
	eye.attributes = lens
	view.add_child(eye)
	eye.current = true
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = MENU_PLACE + MENU_FACING * 2.6 - side * 1.6 + Vector3.UP * 2.3
	lamp.light_color = Color(1.0, 0.82, 0.6)
	lamp.light_energy = 1.7
	lamp.omni_range = 5.5
	view.add_child(lamp)
	return view


func _ask_new_game() -> void:
	screens.open(class_screen.ask(Session.hero, _on_new_class))


func _on_new_class(hero: HeroClass) -> void:
	if hero.has_body_choice:
		# the helm starts off, so that the choice is seen
		screens.open(body_screen.ask(BodyLook.make(BodyLook.MALE, BodyLook.HAIRS[0], false), -1, &"BODY_START", _on_new_body.bind(hero)))
	else:
		_on_new_body(BodyLook.new(), hero)


func _on_new_body(look: BodyLook, hero: HeroClass) -> void:
	if Session.has_save():
		screens.open(confirm.ask(&"NEW_GAME_TITLE", tr(&"NEW_GAME_BODY"), &"NEW_GAME_YES", _begin_new.bind(hero, look)))
	else:
		_begin_new(hero, look)


func _begin_new(hero: HeroClass, look: BodyLook = null) -> void:
	Session.reset()
	if look != null:
		Session.body_look = look
	Session.choose(hero)
	_begin()


## The same saved match, with another face.
func _ask_other_body() -> void:
	var armor: ItemInstance = Session.inventory.equipped[ItemData.Slot.ARMOR]
	screens.open(body_screen.ask(Session.body_look, armor.rarity if armor != null else -1, &"BODY_SAVE", _change_body))


func _change_body(look: BodyLook) -> void:
	Session.is_saving = true
	Session.take_body_look(look)
	Session.is_saving = false
	_end_body_choice()
	screens.back()


func _end_body_choice() -> void:
	_turn_hero(0)
	player.become(player.hero)


## Shows the sides and the back of the hero in the hall.
func _turn_hero(quarters: int) -> void:
	player.visual.rotation.y = ViewMath.facing_yaw(MENU_FACING) - 0.25 + quarters * PI * 0.5


## The same saved match, with another class.
func _ask_other_class() -> void:
	screens.open(class_screen.ask(Session.hero, _change_class))


func _change_class(hero: HeroClass) -> void:
	Session.is_saving = true
	Session.choose(hero)
	Session.is_saving = false
	screens.back()


## From the menu to the match, behind a short dark curtain.
func _begin() -> void:
	screens.has_root = false
	screens.close_all()
	await _fade(1.0)
	_menu_view.queue_free()
	camera.current = true
	arena.start_at(Session.wave)
	player.set_armed(true)
	player.has_controls = true
	player.hush()
	var ahead: Vector3 = arena.first_view()
	player.visual.rotation.y = ViewMath.facing_yaw(ahead)
	camera_rig.look_to(ahead)
	hud.show()
	is_playing = true
	Session.is_saving = true
	Session.save_now()
	_update_mouse()
	await _fade(0.0)


func _on_wave_cleared(wave: int) -> void:
	Session.wave = wave + 1
	Session.save_now()


func _leave_to_menu() -> void:
	_save_match()
	await _fade(1.0)
	get_tree().paused = false
	get_tree().reload_current_scene()


func _quit() -> void:
	_save_match()
	get_tree().quit()


func _save_match() -> void:
	if is_playing and Session.is_saving:
		arena.collect_all()
		Session.save_now()
	Session.is_saving = false


func _fade(to: float) -> void:
	_curtain.show()
	if to > 0.0:
		_curtain.modulate.a = 0.0
	var tween: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_curtain, ^"modulate:a", to, FADE_SECONDS)
	await tween.finished
	_curtain.visible = to > 0.0
