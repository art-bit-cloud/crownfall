class_name Main
extends Node3D
## Joins the world, the camera and the screens. The main menu is the open field before the castle. A match starts in the square, and the portal
## there leads to the open world; after a fall, or by the gate that waits for him there, the hero is back in the square.

## The hero of the title stands with his back to the castle.
const MENU_FACING: Vector3 = Vector3.BACK
const MENU_TURN: float = -0.22
## From the start of the road the mountains are far.
const FIELD_SIGHT: float = 6000.0
const CIRCUS_SIGHT: float = 700.0
## At level 1, and more with each level as the contracts (Missions.GROWTH).
const JESTER_XP: int = 500
## Whose part of the crown takes fire when the hero comes back, and what is said then.
const CROWN_WORDS: Dictionary[StringName, StringName] = {Campaign.BISHOP: &"CROWN_SECOND", Campaign.JESTER: &"CROWN_THIRD"}
const FIELD: String = "res://scenes/areas/field.tscn"
const WORLD: String = "res://scenes/areas/world/world.tscn"
const FADE_SECONDS: float = 0.35
## The curtain never waits longer than this for what is behind the portal.
const WORLD_WAIT_MS: int = 15000
## Lower than in the hunt, to see the crown, the castle and the moon.
const SQUARE_PITCH: float = -13.0
## Enough sky to see the castle.
const FIELD_PITCH: float = -9.0
## The pillars there stand close to the ways.
const SQUARE_SOFT_RADIUS: float = 0.7
const HALL: String = "res://scenes/areas/lobby_hall.tscn"
const THRONE: String = "res://scenes/areas/lobby_throne.tscn"
## The pointer of the whole game: dark iron with a golden edge, and all gold over what can be used. Its tip is the first pixels.
const POINTER: Texture2D = preload("res://assets/ui/cursor/point.svg")
const POINTER_USE: Texture2D = preload("res://assets/ui/cursor/use.svg")
const POINTER_TIP: Vector2 = Vector2(2.0, 2.0)
## How far from the middle he stands to see a new part of the crown take fire.
const CROWN_VIEW: float = 10.0
const CATACOMB: String = "res://scenes/areas/lobby_catacomb.tscn"
const SQUARE: String = "res://scenes/areas/lobby_heaven.tscn"
## What a king is called where his throne stands.
const KING_NAMES: Dictionary[StringName, StringName] = {Campaign.FIRST_KING: &"KING_FIRST", Campaign.BISHOP: &"BOSS_BISHOP", Campaign.JESTER: &"BOSS_JESTER", Campaign.DUELIST: &"BOSS_DUELIST", Campaign.SWAMP: &"KING_SWAMP"}

## Tests and tools turn it off before the scene enters the tree: the match starts at once and nothing is saved.
@export var starts_in_menu: bool = true

var is_playing: bool = false
## Null until the first match.
var square: Lobby
var is_in_square: bool = false
## The one of the title, and of the beginning of a new match. Null in the rest of the game.
var field: Field
var journey: Journey
## The halls between the gate and the court, and who is in them. Null in the rest of the game.
var hall: CastleHall
var hall_walk: HallWalk
## The court of the first king and what happens there. Null in the rest of the game.
var court: ThroneCourt
var throne: ThroneFight
## The first part of the crown and the crows. Null in the rest of the game.
var crown_scene: CrownScene
## The way out into the open world. Null in the rest of the game. With "-- --mundo" the game starts in it and nothing is saved.
var expedition: Expedition
## The terrace of the Bispo de Cera. Null in the rest of the game.
var bishop_fight: BishopFight
var circus: CircusTrip
## The catacombs of wax and what happens in them. Null in the rest of the game.
var catacomb: Catacomb
var catacomb_walk: CatacombWalk
## The room of the seven thrones, inside the crown, and the king whose memory is fought now.
var thrones: ThroneRoom
var rematch: StringName = &""
var forge_screen: ForgeScreen = ForgeScreen.new()
var market_screen: MarketScreen = MarketScreen.new()
var board_screen: BoardScreen = BoardScreen.new()
## Tools and tests that want the square at once turn it off.
var begins_in_field: bool = true

## What the story asks, in the Sky Lobby. In the open world the list of the missions tells it.
var goals: MissionList = MissionList.new()
var overhead: OverheadView = OverheadView.new()
var photo: PhotoCamera = PhotoCamera.new()

var _menu_view: Node3D
var _near: StringName = &""
## Behind the curtain nothing else can be asked.
var _is_moving: bool = false
var _is_dressing: bool = false
var _is_shopping: bool = false
## The screens that were already drawn once (_try_screens).
var _tried: Array[GameScreen] = []
var _sight: float

@onready var arena: Arena = $World/Arena
@onready var player: Player = $World/Arena/Player
@onready var camera_rig: CameraRig = $CameraRig
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var hud: Hud = $GUI/Hud
@onready var screens: ScreenStack = $GUI/Screens
@onready var main_menu: MainMenu = $GUI/Screens/MainMenu
@onready var inventory_screen: InventoryScreen = $GUI/Screens/InventoryScreen
var map_screen: MapScreen = MapScreen.new()
@onready var pause_menu: PauseMenu = $GUI/Screens/PauseMenu
@onready var confirm: ConfirmScreen = $GUI/Screens/ConfirmScreen
@onready var travel_screen: TravelScreen = $GUI/Screens/TravelScreen
@onready var class_screen: ClassScreen = $GUI/Screens/ClassScreen
@onready var body_screen: BodyScreen = $GUI/Screens/BodyScreen
@onready var build_screen: BuildScreen = $GUI/Screens/BuildScreen
@onready var music: Music = $Music
@onready var _curtain: ColorRect = $GUI/Curtain
var _bars: StoryBars = StoryBars.new()
## On the curtain, while a place gets ready.
var _waiting: VBoxContainer = VBoxContainer.new()
var _ready_line: LoadingLine = LoadingLine.new()


func _ready() -> void:
	$GUI.add_child(_bars)
	$GUI.move_child(_bars, hud.get_index() + 1)
	_waiting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_waiting.alignment = BoxContainer.ALIGNMENT_CENTER
	_waiting.add_theme_constant_override(&"separation", 22)
	var words: Label = GameScreen.make_label(&"PREPARING", &"HudLabel")
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_waiting.add_child(words)
	_ready_line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_waiting.add_child(_ready_line)
	_waiting.hide()
	_curtain.add_child(_waiting)
	Rehearsal.told = _ready_line.reach
	if ImpactLab.is_called():
		get_tree().change_scene_to_file.call_deferred("res://scenes/lab/impact_lab.tscn")
		return
	if BossLab.is_wanted():
		get_tree().change_scene_to_file.call_deferred("res://scenes/lab/boss_lab.tscn")
		return
	if CircusLab.is_wanted():
		get_tree().change_scene_to_file.call_deferred("res://scenes/lab/circus_lab.tscn")
		return
	if ClassLab.is_wanted():
		get_tree().change_scene_to_file.call_deferred("res://scenes/lab/class_lab.tscn")
	Input.set_custom_mouse_cursor(POINTER, Input.CURSOR_ARROW, POINTER_TIP)
	Input.set_custom_mouse_cursor(POINTER_USE, Input.CURSOR_POINTING_HAND, POINTER_TIP)
	HitStop.clear()
	Engine.time_scale = 1.0
	Input.ignore_joypad_on_unfocused_application = true
	get_tree().auto_accept_quit = false
	_sight = camera.far
	arena.set_camera(camera)
	camera_rig.follow(player)
	player.was_hit.connect(func(heavy: bool) -> void: camera_rig.shake(0.35 if heavy else 0.2))
	arena.effects.shook.connect(camera_rig.shake)
	arena.wave_cleared.connect(_on_wave_cleared)
	arena.hunt_ended.connect(_on_hunt_ended)
	hud.setup(player, arena)
	hud.add_child(goals)
	goals.follow(player, null)
	goals.hide()
	Session.missions_changed.connect(_tell_goal)
	overhead.name = "Overhead"
	add_child(overhead)
	overhead.changed.connect(_update_mouse)
	overhead.arrived.connect(_on_spot_reached)
	camera_rig.rise_wanted.connect(_look_from_above)
	camera_rig.fall_wanted.connect(_look_from_behind)
	photo.name = "Photo"
	photo.player = player
	photo.effects = arena.effects
	add_child(photo)
	photo.changed.connect(_on_photo_changed)
	music.follow(arena)
	_setup_screens()
	if Bench.is_wanted():
		var bench: Bench = Bench.new()
		bench.arena = arena
		add_child(bench)
	if HitchLog.is_wanted():
		var log: HitchLog = HitchLog.new()
		log.main = self
		add_child(log)
	if GroupTrial.is_wanted():
		var trial: GroupTrial = GroupTrial.new()
		trial.arena = arena
		trial.hud = hud
		add_child(trial)
	if OpenWorld.is_wanted():
		start_world()
	elif starts_in_menu and not Bench.is_wanted() and not GroupTrial.is_wanted():
		ResourceLoader.load_threaded_request(_square_scene())
		_enter_menu()
	else:
		is_playing = true
	_update_mouse()


func _setup_screens() -> void:
	screens.effects = arena.effects
	screens.changed.connect(_on_screens_changed)
	inventory_screen.effects = arena.effects
	screens.add_child(map_screen)
	for screen: SquareScreen in [forge_screen, market_screen, board_screen] as Array[SquareScreen]:
		screen.effects = arena.effects
		screen.hide()
		screens.add_child(screen)
	main_menu.continued.connect(_continue)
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
	pause_menu.thrones_wanted.connect(_leave_rematch)
	get_viewport().gui_focus_changed.connect(func(_control: Control) -> void: arena.effects.play(&"ui_move"))


func _physics_process(_delta: float) -> void:
	HitStop.advance()
	player.view_yaw = photo.view_yaw() if photo.is_on else camera_rig.get_view_yaw()


func _unhandled_input(event: InputEvent) -> void:
	# the camera reads its own buttons
	if not is_playing or photo.is_on:
		return
	# With the left trigger held these buttons are abilities.
	if event is InputEventJoypadButton and screens.top() == null and player.input.is_casting() \
			and (event.is_action(&"interact") or event.is_action(&"equip")):
		return
	if event.is_action_pressed(&"inventory") and (screens.top() == null or screens.top() == inventory_screen):
		if screens.top() == null:
			screens.open(inventory_screen)
		else:
			screens.back()
		get_viewport().set_input_as_handled()
	elif _asks_map(event) and expedition != null and (screens.top() == null or screens.top() == map_screen):
		if screens.top() == null:
			screens.open(map_screen.show_map(expedition.map))
		else:
			screens.back()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and event.is_action_pressed(&"photo"):
		_raise_camera()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and event.is_action_pressed(&"pause"):
		screens.open(pause_menu)
		get_viewport().set_input_as_handled()
	elif screens.top() == null and is_in_square and event.is_action_pressed(&"interact"):
		_use_spot()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and expedition != null and expedition.is_at_gate and event.is_action_pressed(&"interact"):
		_go_home()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and expedition != null and expedition.fire >= 0 and not _is_moving and not player.is_dead() and event.is_action_pressed(&"interact"):
		expedition.rest()
		screens.open(build_screen)
		get_viewport().set_input_as_handled()
	elif screens.top() == null and expedition != null and expedition.is_at_passage and event.is_action_pressed(&"interact"):
		_go_to_bishop()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and expedition != null and expedition.is_at_catacomb and event.is_action_pressed(&"interact"):
		_go_to_catacomb()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and catacomb_walk != null and catacomb_walk.is_at_gate and event.is_action_pressed(&"interact"):
		_go_home()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and thrones != null and event.is_action_pressed(&"interact"):
		_use_throne()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and rematch != &"" and throne != null and throne.is_at_gate and event.is_action_pressed(&"interact"):
		_go_home()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and bishop_fight != null and bishop_fight.is_at_gate and event.is_action_pressed(&"interact"):
		_go_home()
	elif screens.top() == null and circus != null and circus.is_at_gate and event.is_action_pressed(&"interact"):
		_go_home()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and expedition != null and expedition.errands.near != &"" and event.is_action_pressed(&"interact"):
		expedition.errands.use()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and expedition != null and expedition.secrets.near != &"" and event.is_action_pressed(&"interact"):
		expedition.secrets.use()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and expedition != null and expedition.fort.near != &"" and event.is_action_pressed(&"interact"):
		expedition.fort.use()
		get_viewport().set_input_as_handled()
	elif screens.top() == null and event.is_action_pressed(&"equip"):
		hud.equip_card()


## On the controller the arrow down is of the flasks: only with the button of the zoom held it is the map.
func _asks_map(event: InputEvent) -> bool:
	return event.is_action_pressed(&"map") and (event is not InputEventJoypadButton or Input.is_action_pressed(&"pad_shift"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and is_playing and screens.top() == null and not Bench.is_wanted() and not OS.get_cmdline_user_args().has("--film"):
		screens.open(pause_menu)


func _on_screens_changed() -> void:
	# The button of the pause closes everything at once.
	if _is_dressing and screens.top() == null:
		_end_mirror()
	if _is_shopping and screens.top() == null:
		_end_shop()
	var stops: bool = is_playing and screens.top() != null
	if get_tree().paused and not stops:
		player.hush()
	get_tree().paused = stops
	# the bars are there only while a scene is watched
	hud.visible = is_playing and not stops and _bars.bars == 0.0 and not photo.is_on
	_update_mouse()


## The camera turns with the mouse, so the game keeps it.
func _update_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if is_playing and screens.top() == null and not overhead.is_on else Input.MOUSE_MODE_VISIBLE


func _raise_camera() -> void:
	if _is_moving:
		return
	var why: StringName = photo.refusal()
	if why != &"":
		hud.say_place(why)
		return
	if overhead.is_on:
		_look_from_behind(true)
	photo.open(camera)


## The game goes on behind the lens, without the bars. After it, the view starts from where the photo looked.
func _on_photo_changed() -> void:
	hud.visible = is_playing and not photo.is_on and not get_tree().paused
	if not photo.is_on:
		camera_rig.look_to(player.get_facing(), rad_to_deg(camera_rig.rotation.x))


func _look_from_above() -> void:
	if photo.is_on:
		return
	if is_in_square and is_playing and not _is_moving and screens.top() == null and overhead.is_drawn():
		camera_rig.rise()
		overhead.turn_on()


func _look_from_behind(at_once: bool = false) -> void:
	camera_rig.fall(at_once)
	overhead.turn_off()


## The hero walked to the place that was clicked: the same as the key in front of it.
func _on_spot_reached(id: StringName) -> void:
	_near = id
	_use_spot()


func _enter_menu() -> void:
	Session.is_saving = false
	Session.load_save()
	arena.spawns_waves = false
	hud.hide()
	player.has_controls = false
	_enter_field()
	player.respawn(field.ground_point(0.0, 0.0))
	player.set_armed(false)
	player.visual.rotation.y = ViewMath.facing_yaw(MENU_FACING) + MENU_TURN
	_menu_view = _make_title_view()
	add_child(_menu_view)
	(_menu_view.get_child(0) as Camera3D).make_current()
	screens.has_root = true
	screens.open(main_menu)
	_unveil_title()


func _enter_field(scene: String = FIELD) -> void:
	field = (load(scene) as PackedScene).instantiate()
	$World.add_child(field)
	field.settle()
	arena.set_away(true)
	var world: WorldEnvironment = arena.get_node_or_null(^"WorldEnvironment")
	if world != null:
		world.environment = field.air()
	field.wake(player)
	music.set_ambience(&"amb_court")


## Straight to the first stretch of the open world, with the hero of the saved match, or with "--classe=" another one. The save is only read.
func start_world() -> void:
	Session.is_saving = false
	Session.load_save()
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--classe="):
			Session.choose(Session.find_class(word.get_slice("=", 1)))
	_enter_world(false, Fort.TRIAL if OS.get_cmdline_user_args().has("--fortaleza") else OpenWorld.START)
	is_playing = true
	hud.show()
	_curtain.modulate.a = 1.0
	_curtain.show()
	await _rehearse()
	await _open_curtain()


## Behind the curtain. has_home: there is a gate back to the square, and a fall also leads there.
func _enter_world(has_home: bool, arrival: Vector2 = OpenWorld.START) -> void:
	arena.spawns_waves = false
	arena.wave = Session.wave
	Session.danger = Arena.wave_danger(Session.wave)
	_enter_field(WORLD)
	var world: OpenWorld = field as OpenWorld
	world.prepare(arrival)
	camera.far = FIELD_SIGHT
	pause_menu.calm_place = &"PLACE_WORLD"
	var ahead: Vector2 = (FortPlan.AT - arrival).normalized() if arrival == Fort.TRIAL else Vector2.DOWN
	_put_hero(world.ground_point(arrival.x, arrival.y), Vector3(ahead.x, 0.0, ahead.y), false)
	player.input.is_peaceful = false
	hud.set_calm(false, false)
	hud.say_place(&"PLACE_WORLD")
	expedition = Expedition.new()
	$World.add_child(expedition)
	expedition.fell.connect(_go_home)
	expedition.rose.connect(music.play.bind(&"music_camp"))
	expedition.bells_rang.connect(_ring_bells)
	expedition.begin(world, player, arena, hud, has_home)
	expedition.fort.travel_wanted.connect(_ask_way.bind(has_home))


## The picture of the title: the hero on the right, from head to feet, and the castle over his shoulder.
func _make_title_view() -> Node3D:
	var view: Node3D = Node3D.new()
	var eye: Camera3D = Camera3D.new()
	eye.fov = 38.0
	eye.far = FIELD_SIGHT
	var foot: Vector3 = field.ground_point(0.0, 0.0)
	eye.position = foot + Vector3(-0.93, 1.80, 4.50)
	eye.basis = Basis.looking_at(Vector3(0.0, -0.45, -4.45))
	view.add_child(eye)
	return view


## The hero stands on the right of the picture, with a lamp on him.
func _make_view(place: Vector3, facing: Vector3) -> Node3D:
	var view: Node3D = Node3D.new()
	var side: Vector3 = facing.cross(Vector3.UP)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 38.0
	eye.position = place + facing * 4.7 + Vector3.UP * 1.15
	eye.basis = Basis.looking_at(place + Vector3.UP * 1.22 + side * 0.98 - eye.position)
	view.add_child(eye)
	var lamp: OmniLight3D = OmniLight3D.new()
	lamp.position = place + facing * 2.6 - side * 1.6 + Vector3.UP * 2.3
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
	_begin(begins_in_field)


## The same saved match, with another face.
func _ask_other_body() -> void:
	screens.open(body_screen.ask(Session.body_look, Session.sheet().armor_look(), &"BODY_SAVE", _change_body))


func _change_body(look: BodyLook) -> void:
	Session.is_saving = true
	Session.take_body_look(look)
	Session.is_saving = false
	_end_body_choice()
	screens.back()


func _end_body_choice() -> void:
	_turn_hero(0)
	player.become(player.hero)
	if _is_dressing:
		_end_mirror()


## Shows the sides and the back of the hero in the hall, or at the mirror.
func _turn_hero(quarters: int) -> void:
	var facing: Vector3 = square.spot_view(&"mirror") if _is_dressing else MENU_FACING
	player.visual.rotation.y = ViewMath.facing_yaw(facing) + (-0.25 if _is_dressing else MENU_TURN) + quarters * PI * 0.5


## The same saved match, with another class.
func _ask_other_class() -> void:
	screens.open(class_screen.ask(Session.hero, _change_class))


func _change_class(hero: HeroClass) -> void:
	Session.is_saving = true
	Session.choose(hero)
	Session.is_saving = false
	screens.back()


## A saved match goes on from its chapter.
func _continue() -> void:
	match Session.campaign.chapter:
		&"road":
			_begin(true)
		&"hall", &"throne", &"dungeon":
			_begin(false, true)
		_:
			# what the crown still owes is seen in the lobby
			var at: Vector2 = Session.campaign.rest_at
			_begin(false, false, at if Expedition.is_safe(at) and not Session.campaign.owes_light() else Vector2.INF)


## From the menu to the square, or to the field where a new match begins, behind a short dark curtain.
## rest_at: the fire of the open world where the saved match goes on.
func _begin(in_field: bool = false, at_throne: bool = false, rest_at: Vector2 = Vector2.INF) -> void:
	# What is on the screen goes dark as it is, and nothing is pressed meanwhile.
	get_viewport().gui_disable_input = true
	await _fade(1.0)
	get_viewport().gui_disable_input = false
	screens.has_root = false
	screens.close_all()
	_menu_view.queue_free()
	camera.current = true
	arena.ends_in_square = true
	if in_field:
		_start_journey()
	elif at_throne:
		_leave_field()
		if Session.campaign.chapter == &"hall":
			_enter_hall()
		else:
			_enter_throne()
	elif rest_at.is_finite():
		_leave_field()
		_enter_world(true, rest_at)
		expedition.wake_at(rest_at)
	else:
		_leave_field()
		_enter_square()
	hud.show()
	is_playing = true
	Session.is_saving = true
	Session.save_now()
	_update_mouse()
	await _rehearse()
	if in_field and not Session.campaign.has_seen(&"intro"):
		await journey.show_land(camera_rig, _bars)
	if is_in_square:
		await _show_crown()
		await _show_bishop_part()
	else:
		await _open_curtain()


## The hero of the title turns to the castle and the person takes him from there.
func _start_journey() -> void:
	camera.far = FIELD_SIGHT
	pause_menu.calm_place = &"PLACE_FIELD"
	_put_hero(field.ground_point(0.0, 0.0), Vector3(0.42, 0.0, -1.0).normalized(), false)
	player.input.is_peaceful = false
	hud.set_calm(false, false)
	hud.say_place(&"PLACE_FIELD")
	journey = Journey.new()
	$World.add_child(journey)
	journey.arrived.connect(_on_arrived)
	journey.begin(field, player, arena, hud, camera_rig, _bars)


func _on_arrived() -> void:
	_is_moving = true
	player.has_controls = false
	arena.collect_all()
	await _fade(1.0)
	_leave_field()
	Session.campaign.go_to(&"hall")
	_enter_hall()
	Session.save_now()
	await _rehearse()
	await _open_curtain()
	_is_moving = false


## The way inside, from the gate to the door of the throne.
func _enter_hall() -> void:
	hall = (load(HALL) as PackedScene).instantiate()
	_go_inside(hall)
	_put_hero(hall.spawn_point(), Vector3.FORWARD, false)
	camera_rig.look_to_open(Vector3.FORWARD, SQUARE_PITCH)
	hud.say_place(hall.place)
	hall_walk = HallWalk.new()
	$World.add_child(hall_walk)
	hall_walk.passed.connect(_on_hall_passed)
	hall_walk.begin(hall, player, arena, hud, camera_rig)


func _on_hall_passed() -> void:
	_is_moving = true
	player.has_controls = false
	arena.collect_all()
	await _fade(1.0)
	arena.clear_enemies()
	hall_walk.queue_free()
	hall_walk = null
	hall.sleep()
	hall.queue_free()
	hall = null
	Session.campaign.go_to(&"throne")
	_enter_throne()
	Session.save_now()
	await _rehearse()
	await _open_curtain()
	_is_moving = false


## What every place inside the walls asks of the rest of the game.
func _go_inside(inside: LobbyCourt) -> void:
	$World.add_child(inside)
	inside.settle()
	arena.set_away(true)
	var world: WorldEnvironment = arena.get_node_or_null(^"WorldEnvironment")
	if world != null:
		world.environment = inside.air()
	inside.wake(player, arena.effects)
	pause_menu.calm_place = inside.place
	player.input.is_peaceful = false
	hud.set_calm(false, false)
	music.play(&"music_camp")
	music.set_ambience(inside.ambience)


## Inside the walls: the court where the first king waits, or, after him, the dungeon under it.
func _enter_throne() -> void:
	court = (load(THRONE) as PackedScene).instantiate()
	_go_inside(court)
	var is_beaten: bool = Session.campaign.has_fallen(Campaign.FIRST_KING) and rematch == &""
	_put_hero(court.to_global(ThroneCourt.DUNGEON_BORN) if is_beaten else court.spawn_point(), Vector3.FORWARD, false)
	camera_rig.look_to_open(Vector3.FORWARD, SQUARE_PITCH)
	hud.say_place(&"PLACE_DUNGEON" if is_beaten else court.place)
	throne = ThroneFight.new()
	$World.add_child(throne)
	throne.king_fell.connect(_on_first_king_fell)
	throne.passed.connect(_on_passed)
	throne.is_rematch = rematch != &""
	throne.begin(court, player, arena, hud, camera_rig, _bars, music, is_beaten)
	# the castle that the crows leave is read while he walks down
	if is_beaten:
		ResourceLoader.load_threaded_request(FIELD)


func _on_first_king_fell() -> void:
	if rematch != &"":
		_on_memory_fell()
		return
	Session.campaign.fell(Campaign.FIRST_KING, Session.level)
	Session.campaign.go_to(&"dungeon")
	Session.save_now()
	ResourceLoader.load_threaded_request(FIELD)


## Out of the dungeon: the Captive Sky, for the first time.
func _on_passed() -> void:
	_is_moving = true
	player.has_controls = false
	arena.collect_all()
	await _fade(1.0)
	_leave_throne()
	_enter_square()
	Session.save_now()
	await _rehearse()
	await _show_crown()
	await _open_curtain()
	_is_moving = false


## Behind the curtain, the first time in the lobby after the first king: his part of the crown takes fire, and the crows tell the others.
## Who closes the game before its end sees it the next time.
func _show_crown() -> void:
	if not square is LobbyHeaven or not Session.campaign.has_fallen(Campaign.FIRST_KING) or Campaign.FIRST_KING in Session.campaign.crown:
		return
	var land: Field = (load(FIELD) as PackedScene).instantiate()
	$World.add_child(land)
	land.settle()
	land.sleep()
	_put_hero(square.to_global(CrownScene.HERO), (square.global_position - square.to_global(CrownScene.HERO)).normalized(), false)
	hud.hide()
	crown_scene = CrownScene.new()
	crown_scene.setup(square, land, arena.get_node_or_null(^"WorldEnvironment"), player, arena.effects, music, camera_rig, _bars)
	$World.add_child(crown_scene)
	crown_scene.ended.connect(func() -> void:
		Session.campaign.light(Campaign.FIRST_KING)
		Session.campaign.see(&"crown_1")
		Session.save_now()
		hud.show()
		hud.say_place(&"CROWN_FIRST")
		crown_scene.queue_free()
		crown_scene = null)
	await crown_scene.play()


func _leave_throne() -> void:
	arena.clear_enemies()
	throne.queue_free()
	throne = null
	court.sleep()
	court.queue_free()
	court = null
	hud.show_lesson(&"", [] as Array[Array], &"", false)


func _leave_field() -> void:
	arena.clear_enemies()
	# the broken ground holds on to pieces of this place
	arena.effects.scars.clear()
	# they are freed only at the end of the frame, and until then their borders would pull the hero back
	for place: Node in [journey, expedition]:
		if place != null:
			place.process_mode = Node.PROCESS_MODE_DISABLED
	if journey != null:
		journey.queue_free()
		journey = null
	if expedition != null:
		expedition.queue_free()
		expedition = null
	field.sleep()
	field.queue_free()
	field = null
	camera.far = _sight


## The square of the game, or another one asked for in the command line.
func _square_scene() -> String:
	var asked: String = LobbySketch.asked()
	return SQUARE if asked == "" else asked


## The court is tall: there the camera begins lower, with less floor in the picture.
func _square_pitch() -> float:
	return (square as LobbySketch).pitch if square is LobbySketch else SQUARE_PITCH


## Behind the curtain.
func _enter_square() -> void:
	if square == null:
		square = (ResourceLoader.load_threaded_get(_square_scene()) as PackedScene).instantiate()
		$World.add_child(square)
		square.settle()
		square.spot_changed.connect(_on_spot_changed)
		overhead.setup(square, player, camera_rig)
	arena.set_away(true)
	var world: WorldEnvironment = arena.get_node_or_null(^"WorldEnvironment")
	if world != null:
		world.environment = square.air()
	square.wake(player, arena.effects)
	is_in_square = true
	Session.campaign.go_to(&"hunt")
	Session.campaign.open(&"world")
	Session.campaign.rest_at = Vector2.INF
	goals.show()
	_tell_goal()
	if square is LobbyHeaven:
		(square as LobbyHeaven).parts.show_parts(Session.campaign.crown)
	camera_rig.soft_radius = SQUARE_SOFT_RADIUS
	camera_rig.can_rise = true
	pause_menu.calm_place = square.place
	player.input.is_peaceful = true
	_put_hero(square.spawn_point(), Vector3.FORWARD, false)
	hud.set_calm(true)
	hud.say_place(square.place)
	music.play(&"music_camp")
	music.set_ambience(square.ambience)
	# while he walks to the portal, what is behind it is read in another thread
	if begins_in_field:
		for file: String in OpenWorld.first_files():
			ResourceLoader.load_threaded_request(file)


## Through the portal, with the same hero, to the open world.
## At the portal: with a free fort there is a choice.
func _ask_hunting() -> void:
	var ways: Array[Array] = []
	if Session.campaign.hears_circus():
		ways.append([&"TRAVEL_CIRCUS", _go_to_circus])
	if Session.forts.has(Fort.ID):
		ways.append([&"TRAVEL_FORT", _go_hunting.bind(FortPlan.spot(Fort.RISE_AT))])
	if ways.is_empty() or OS.get_cmdline_user_args().has("--anel"):
		_go_hunting()
		return
	ways.append([&"TRAVEL_GATE", _go_hunting])
	screens.open(travel_screen.ask(ways))


## At the fire of the fort.
func _ask_way(has_home: bool) -> void:
	# he is already on his way
	if _is_moving or player.is_dead() or not player.has_controls or expedition == null:
		return
	var ways: Array[Array] = []
	for way: Array in expedition.ways():
		ways.append([way[0], _travel.bind(way[1])])
	if has_home:
		ways.append([&"TRAVEL_HOME", _go_home])
	screens.open(travel_screen.ask(ways))


func _travel(to: Vector2) -> void:
	if _is_moving or player.is_dead() or expedition == null:
		return
	_is_moving = true
	player.has_controls = false
	arena.effects.play(&"gate_open")
	arena.collect_all()
	await _fade(1.0)
	var world: OpenWorld = field as OpenWorld
	world.prepare(to)
	_put_hero(world.ground_point(to.x, to.y), Vector3.BACK, false)
	expedition.arrive(to)
	await _open_curtain()
	_is_moving = false


func _go_hunting(arrival: Vector2 = OpenWorld.START) -> void:
	if _is_moving:
		return
	if OS.get_cmdline_user_args().has("--anel"):
		_go_to_ring()
		return
	_is_moving = true
	player.has_controls = false
	arena.effects.play(square.gate_sound)
	await _fade(1.0)
	_leave_lobby()
	_enter_world(true, arrival)
	Session.save_now()
	await _rehearse()
	await _open_curtain()
	_is_moving = false


## Back to the square: by the gate, or after a fall. What was on the ground comes along.
func _go_home() -> void:
	if _is_moving:
		return
	_is_moving = true
	player.has_controls = false
	if not player.is_dead():
		# a saved match that went on beside a fire has not seen the lobby yet
		arena.effects.play(square.gate_sound if square != null else &"gate_open")
	arena.collect_all()
	Session.campaign.rest_at = Vector2.INF
	# inside the crown he never left the lobby
	if thrones == null and rematch == &"":
		Session.end_way_out()
	Session.save_now()
	await _fade(1.0)
	if bishop_fight != null:
		_leave_bishop()
	elif circus != null:
		_leave_circus()
	elif catacomb != null:
		_leave_catacomb()
	elif throne != null:
		_leave_throne()
	elif thrones != null:
		_leave_thrones()
	else:
		_leave_field()
	if rematch != &"":
		_enter_thrones(rematch)
		await _rehearse()
		await _open_curtain()
	else:
		_enter_square()
		await _rehearse()
		await _show_bishop_part()
	_is_moving = false


# --- the seven thrones ---

## The hero touches the crown of the lobby, and is inside it.
func _go_to_thrones() -> void:
	if _is_moving:
		return
	_is_moving = true
	player.has_controls = false
	arena.effects.play(&"heaven_gate")
	Session.save_now()
	await _fade(1.0)
	_leave_square()
	_enter_thrones()
	await _rehearse()
	await _open_curtain()
	_is_moving = false


## Behind the curtain. After a rematch he comes back in front of the throne of that king.
func _enter_thrones(from: StringName = &"") -> void:
	rematch = &""
	pause_menu.is_rematch = false
	arena.pays_items = true
	arena.set_away(true)
	thrones = ThroneRoom.new()
	thrones.know(Session.campaign)
	$World.add_child(thrones)
	thrones.near_changed.connect(_on_throne_near)
	thrones.wake(player, arena.effects)
	var world: WorldEnvironment = arena.get_node_or_null(^"WorldEnvironment")
	if world != null:
		world.environment = thrones.air
	camera_rig.soft_radius = SQUARE_SOFT_RADIUS
	pause_menu.calm_place = &"PLACE_THRONES"
	player.input.is_peaceful = true
	_put_hero(thrones.born(from), thrones.ahead(from), false)
	camera_rig.look_to_open(thrones.ahead(from), ThroneRoom.PITCH)
	hud.set_calm(true)
	hud.say_place(&"PLACE_THRONES")
	music.play(&"music_camp")
	music.set_ambience(&"amb_heaven")


func _leave_thrones() -> void:
	hud.show_near(&"", false)
	thrones.sleep()
	thrones.queue_free()
	thrones = null
	camera_rig.soft_radius = 0.0


## The lobby or the room of the thrones, whichever he is in.
func _leave_lobby() -> void:
	if thrones != null:
		_leave_thrones()
	else:
		_leave_square()


func _on_throne_near(spot: StringName) -> void:
	if spot == &"" or spot == ThroneRoom.HEART:
		hud.show_near(&"" if spot == &"" else &"WORLD_GATE", true)
		return
	match Session.campaign.standing(spot):
		Campaign.Standing.FALLEN:
			hud.show_near(StringName(tr(&"THRONE_FALLEN") % tr(KING_NAMES[spot])), true)
		Campaign.Standing.OPEN:
			hud.show_near(StringName(tr(&"THRONE_OPEN") % tr(KING_NAMES[spot])), true)
		Campaign.Standing.HEARD:
			hud.tell_near(tr(&"THRONE_HEARD") % tr(KING_NAMES[spot]))
		_:
			hud.tell_near(tr(&"THRONE_UNKNOWN"))


func _use_throne() -> void:
	if _is_moving or not player.has_controls:
		return
	var spot: StringName = thrones.near
	if spot == ThroneRoom.HEART:
		_go_home()
	elif spot != &"":
		match Session.campaign.standing(spot):
			Campaign.Standing.OPEN:
				if spot == Campaign.JESTER:
					_go_to_circus()
				else:
					_go_hunting()
			Campaign.Standing.FALLEN:
				screens.open(confirm.ask(StringName(tr(KING_NAMES[spot])), tr(&"REMATCH_ABOUT"), &"REMATCH_YES", _go_to_rematch.bind(spot)))


## The king lives again only in the memory of the crown: nothing of the story moves.
func _go_to_rematch(king: StringName) -> void:
	if _is_moving or thrones == null or king not in Campaign.READY or not Session.campaign.has_fallen(king):
		return
	_is_moving = true
	player.has_controls = false
	arena.effects.play(&"heaven_gate")
	Session.save_now()
	await _fade(1.0)
	_leave_thrones()
	rematch = king
	pause_menu.is_rematch = true
	arena.pays_items = false
	match king:
		Campaign.FIRST_KING:
			_enter_throne()
		Campaign.BISHOP:
			enter_bishop()
		Campaign.JESTER:
			enter_circus()
	await _rehearse()
	await _open_curtain()
	_is_moving = false


func _leave_rematch() -> void:
	screens.close_all()
	if rematch != &"":
		_go_home()


func _on_memory_fell() -> void:
	Session.save_now()
	await get_tree().create_timer(3.0).timeout
	hud.say_text(tr(&"REMATCH_WON"), 5.0)


## Through the passage that his guard kept, still in the same way out. The prize of the guard is given here to who did not go back for it.
func _go_to_bishop() -> void:
	if _is_moving:
		return
	_is_moving = true
	player.has_controls = false
	arena.effects.play(&"gate_open")
	arena.collect_all()
	if Session.quest.id() == &"guard":
		Session.claim_quest()
	Session.save_now()
	await _fade(1.0)
	_leave_field()
	enter_bishop()
	await _rehearse()
	await _open_curtain()
	_is_moving = false


## Behind the curtain.
func enter_bishop() -> void:
	arena.set_away(true)
	bishop_fight = BishopFight.new()
	if rematch != &"":
		bishop_fight.back = &"THRONES_BACK"
	$World.add_child(bishop_fight)
	camera.far = FIELD_SIGHT
	pause_menu.calm_place = &"PLACE_BISHOP"
	player.input.is_peaceful = false
	_put_hero(BishopFight.AWAY + BishopFight.HERO, Vector3.FORWARD, true)
	hud.set_calm(false, false)
	bishop_fight.begin(player, arena, hud, camera_rig, music)
	bishop_fight.bishop_fell.connect(_on_bishop_fell)
	camera_rig.look_to(Vector3.FORWARD, BishopFight.VIEW)
	var world: WorldEnvironment = arena.get_node_or_null(^"WorldEnvironment")
	if world != null:
		world.environment = bishop_fight.air()
	music.play(&"music_camp")
	music.set_ambience(&"amb_court")
	hud.say_place(&"PLACE_BISHOP")


func _on_bishop_fell() -> void:
	if rematch != &"":
		_on_memory_fell()
		return
	Session.campaign.fell(Campaign.BISHOP, Session.level)
	Session.note_quest(&"bishop")
	Session.save_now()


func _leave_bishop() -> void:
	arena.clear_enemies()
	bishop_fight.queue_free()
	bishop_fight = null
	camera.far = _sight


## The guard fell. The person watches the three bells, and the way opens at the last one.
func _ring_bells() -> void:
	if _is_moving or expedition == null or expedition.passage == null:
		return
	_is_moving = true
	hud.hide()
	# nobody strikes him while he watches
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var story: BellsScene = BellsScene.new()
	story.setup(field as OpenWorld, Expedition.PASSAGE, expedition.passage, player, arena.effects, camera_rig, _bars)
	$World.add_child(story)
	story.ended.connect(func() -> void:
		player.process_mode = Node.PROCESS_MODE_INHERIT
		_is_moving = false
		hud.show()
		hud.say_text(tr(&"GOAL_BISHOP"), 4.0)
		story.queue_free())
	await story.play()


## Down to the catacombs, still in the same way out.
func _go_to_catacomb() -> void:
	if _is_moving:
		return
	_is_moving = true
	player.has_controls = false
	arena.effects.play(&"gate_open")
	arena.collect_all()
	Session.save_now()
	await _fade(1.0)
	_leave_field()
	enter_catacomb()
	await _rehearse()
	await _open_curtain()
	_is_moving = false


## Behind the curtain.
func enter_catacomb() -> void:
	catacomb = (load(CATACOMB) as PackedScene).instantiate()
	_go_inside(catacomb)
	_put_hero(catacomb.spawn_point(), Vector3.FORWARD, true)
	camera_rig.look_to_open(Vector3.FORWARD, CatacombWalk.VIEW)
	hud.say_place(&"PLACE_CATACOMB")
	catacomb_walk = CatacombWalk.new()
	$World.add_child(catacomb_walk)
	catacomb_walk.beaten.connect(func() -> void:
		Session.note_quest(&"catacomb")
		Session.save_now())
	catacomb_walk.begin(catacomb, player, arena, hud, camera_rig)


func _leave_catacomb() -> void:
	arena.clear_enemies()
	catacomb_walk.process_mode = Node.PROCESS_MODE_DISABLED
	catacomb_walk.queue_free()
	catacomb_walk = null
	catacomb.sleep()
	catacomb.queue_free()
	catacomb = null


## Through the portal to the kingdom of the third king.
func _go_to_circus() -> void:
	if _is_moving:
		return
	_is_moving = true
	player.has_controls = false
	arena.effects.play(square.gate_sound)
	Session.save_now()
	await _fade(1.0)
	_leave_lobby()
	enter_circus()
	await _rehearse()
	await _open_curtain()
	_is_moving = false


## Behind the curtain.
func enter_circus() -> void:
	arena.set_away(true)
	camera.far = CIRCUS_SIGHT
	pause_menu.calm_place = &"PLACE_CIRCUS"
	player.input.is_peaceful = false
	_put_hero(CircusTrip.hero_place(), Vector3.FORWARD, true)
	hud.set_calm(false, false)
	circus = CircusTrip.new()
	if rematch != &"":
		circus.back = &"THRONES_BACK"
		circus.is_rematch = true
	circus.gave_up.connect(_go_home)
	$World.add_child(circus)
	circus.begin(player, arena, hud, camera_rig, music, arena.get_node_or_null(^"WorldEnvironment"))
	circus.king_fell.connect(_on_jester_fell)
	circus.darkens.connect(_pass_in_circus)
	camera_rig.look_to(Vector3.FORWARD, CircusTrip.VIEW)
	# the circus has its own tunes
	music.hush()
	hud.say_place(&"PLACE_CIRCUS")


## Between the street and the great tent.
func _pass_in_circus(change: Callable) -> void:
	_is_moving = true
	player.has_controls = false
	arena.collect_all()
	await _fade(1.0)
	change.call()
	# the camera follows only who has the controls
	player.has_controls = true
	await _rehearse()
	await _open_curtain()
	_is_moving = false


func _on_jester_fell() -> void:
	if rematch != &"":
		_on_memory_fell()
		return
	Session.campaign.fell(Campaign.JESTER, Session.level)
	Session.add_xp(roundi(JESTER_XP * (1.0 + Missions.GROWTH * (Session.level - 1))))
	Session.win_gift(Campaign.MASK)
	Session.win_gift(Campaign.DAGGERS)
	Session.save_now()
	await get_tree().create_timer(4.0).timeout
	hud.say_text(tr(&"GIFTS_WON"), 5.0)


func _leave_circus() -> void:
	arena.clear_enemies()
	circus.process_mode = Node.PROCESS_MODE_DISABLED
	circus.queue_free()
	circus = null
	camera.far = _sight


## Opens the curtain. The first time in the lobby after the bishop or a later king, the hero stands before the crown and his part takes fire.
## Who closes the game before it sees it the next time.
func _show_bishop_part() -> void:
	var king: StringName = &""
	for one: StringName in CROWN_WORDS:
		if king == &"" and Session.campaign.has_fallen(one) and one not in Session.campaign.crown:
			king = one
	if not square is LobbyHeaven or king == &"":
		await _open_curtain()
		return
	var parts: CrownParts = (square as LobbyHeaven).parts
	var part: Vector3 = parts.middle_of(int(String(king).trim_prefix("king_")) - 1)
	var out: Vector3 = part - square.global_position
	out.y = 0.0
	out = out.normalized()
	_put_hero(square.global_position + out * CROWN_VIEW, -out, false)
	player.has_controls = false
	# the camera follows only who has the controls: it is placed by hand, once the hero is seen where he was put
	for i: int in 2:
		await get_tree().physics_frame
	await get_tree().process_frame
	camera_rig.look_to_open(-out, _square_pitch())
	await _open_curtain()
	await get_tree().create_timer(0.7).timeout
	parts.light_up(king, arena.effects)
	Session.campaign.light(king)
	Session.save_now()
	hud.say_place(CROWN_WORDS[king])
	await get_tree().create_timer(CrownParts.BIRTH_SECONDS).timeout
	player.has_controls = true


## What the story asks now, on the side of the screen of the lobby.
func _tell_goal() -> void:
	var text: String = StoryGoal.at_home()
	var all: Array[Dictionary] = []
	if text != "":
		all.append({"text": text, "at": Vector2.INF, "is_done": false, "is_quest": true})
	goals.show_all(all, StoryGoal.chapter())


func _leave_square() -> void:
	goals.hide()
	_look_from_behind(true)
	camera_rig.can_rise = false
	square.sleep()
	is_in_square = false
	camera_rig.soft_radius = 0.0


## The old hunt in the ring, with the king at its end. It is out of the way of the game, and the portal leads to it only with "-- --anel".
func _go_to_ring() -> void:
	if _is_moving:
		return
	_is_moving = true
	player.has_controls = false
	arena.effects.play(square.gate_sound)
	await _fade(1.0)
	_leave_square()
	pause_menu.calm_place = &""
	player.input.is_peaceful = false
	arena.set_away(false)
	arena.start_at(Session.wave)
	_put_hero(player.global_position, arena.first_view(), true)
	hud.set_calm(false)
	player.has_controls = false
	await Rehearsal.play(arena, &"ring", Rehearsal.HUNT)
	player.has_controls = true
	await _open_curtain()
	_is_moving = false


## Falling costs only the way back: what was on the ground is collected, and the portal leads to the same pack.
func _on_hunt_ended(_won: bool) -> void:
	_is_moving = true
	player.has_controls = false
	arena.collect_all()
	Session.save_now()
	await _fade(1.0)
	_enter_square()
	await _rehearse()
	await _open_curtain()
	_is_moving = false


## Behind the curtain: the graphics card gets ready for this place, for who is in it and for what they do.
func _rehearse() -> void:
	var had_controls: bool = player.has_controls
	player.has_controls = false
	_ready_line.start()
	_waiting.show()
	# no lesson counts and nobody wakes up with what the hero shows here
	var stories: Array = [expedition, journey, hall_walk, throne, catacomb_walk].filter(func(story: Node) -> bool: return story != null)
	# his floor is part of his story, so only he stands still
	if bishop_fight != null:
		stories.append(bishop_fight.bishop)
	if circus != null:
		stories.append(circus)
	for story: Node in stories:
		story.process_mode = Node.PROCESS_MODE_DISABLED
	if is_in_square:
		await Rehearsal.play(arena, &"square", [] as Array[PackedScene], square)
	elif thrones != null:
		await Rehearsal.play(arena, &"thrones", [] as Array[PackedScene], thrones)
	elif bishop_fight != null:
		await Rehearsal.play(arena, &"bishop", [BishopFight.BISHOP] as Array[PackedScene], bishop_fight)
	elif circus != null:
		await Rehearsal.play(arena, &"circus_tent" if circus.is_inside() else &"circus", [CircusTrip.KING if circus.is_inside() else CircusTrip.DOLL] as Array[PackedScene], circus.here())
	elif catacomb != null:
		await Rehearsal.play(arena, &"catacomb", [Arena.ZOMBIE, Arena.THIEF, Arena.EMBER, Arena.GUARDIAN] as Array[PackedScene], catacomb)
	elif expedition != null:
		await Rehearsal.play(arena, &"world", _troop(Expedition.PACKS + [[Vector2.ZERO, 0.0, Battles.HARM.keys()], [Vector2.ZERO, 0.0, [Herds.WOLF, Herds.STAG, Herds.BOAR]], [Vector2.ZERO, 0.0, [Arena.SCAVENGER, Arena.FALLEN, Arena.DEVOURER, Arena.OVERSEER, Arena.INQUISITOR]], [Vector2.ZERO, 0.0, Fort.WATCHES[0].map(func(one: Array) -> PackedScene: return one[0])]], 2), field)
	elif journey != null:
		await Rehearsal.play(arena, &"field", _troop(Journey.PACKS, 1) + ([Arena.CHAINER] as Array[PackedScene]), field)
	elif hall != null:
		await Rehearsal.play(arena, &"hall", _troop(HallWalk.PACKS, 2), hall)
	elif throne != null:
		await Rehearsal.play(arena, &"throne", [ThroneFight.KING, Arena.THIEF] as Array[PackedScene], court)
	for story: Node in stories:
		story.process_mode = Node.PROCESS_MODE_INHERIT
	await _try_screens()
	await _wait_for_world()
	_waiting.hide()
	player.has_controls = had_controls


## Each screen of the match is drawn once under the curtain, so that none of them stops the picture when it is opened.
func _try_screens() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var all: Array[GameScreen] = [inventory_screen, pause_menu, build_screen, forge_screen, market_screen, board_screen]
	if expedition != null:
		all.append(map_screen.show_map(expedition.map))
	all = all.filter(func(screen: GameScreen) -> bool: return screen not in _tried)
	_tried.append_array(all)
	var sounds: int = AudioServer.get_bus_index(&"SFX")
	var was_mute: bool = AudioServer.is_bus_mute(sounds)
	AudioServer.set_bus_mute(sounds, true)
	for screen: GameScreen in all:
		screen.stack = screens
		screen.opened()
		screen.show()
		for i: int in 2:
			await get_tree().process_frame
		screen.hide()
	AudioServer.set_bus_mute(sounds, was_mute)


## In the lobby: what is behind the portal is still being read, and the end of it would stop the picture while he walks.
func _wait_for_world() -> void:
	if not is_in_square or not begins_in_field or DisplayServer.get_name() == "headless":
		return
	var until: int = Time.get_ticks_msec() + WORLD_WAIT_MS
	while Time.get_ticks_msec() < until and OpenWorld.first_files().any(func(file: String) -> bool: return ResourceLoader.load_threaded_get_status(file) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		await get_tree().process_frame


## The title is the first thing that a new computer has to prepare.
func _unveil_title() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_curtain.modulate.a = 1.0
	_curtain.show()
	_ready_line.start()
	_waiting.show()
	# nobody presses what he does not see
	get_viewport().gui_disable_input = true
	await Rehearsal.unveil(field, get_tree(), 0.3)
	await PaintAlbum.open(arena, func(share: float) -> void: _ready_line.reach(0.3 + 0.7 * share))
	get_viewport().gui_disable_input = false
	_waiting.hide()
	await _open_curtain()


## Each kind once.
static func _troop(packs: Array, place: int) -> Array[PackedScene]:
	var kinds: Array[PackedScene] = []
	for pack: Array in packs:
		for scene: PackedScene in pack[place]:
			if scene not in kinds:
				kinds.append(scene)
	return kinds


func _put_hero(where: Vector3, ahead: Vector3, armed: bool) -> void:
	player.respawn(where)
	player.set_armed(armed)
	player.has_controls = true
	player.hush()
	player.visual.rotation.y = ViewMath.facing_yaw(ahead)
	camera_rig.look_to_open(ahead, _square_pitch() if is_in_square else (FIELD_PITCH if field != null else camera_rig.start_pitch))


func _on_spot_changed(id: StringName) -> void:
	_near = id
	if id == &"":
		hud.show_near(&"", false)
	else:
		hud.show_near(Lobby.spot(id)["name"], Lobby.spot(id)["ready"])


func _use_spot() -> void:
	if _is_moving or _is_dressing or _is_shopping or not player.has_controls:
		return
	match _near:
		&"crown":
			_go_to_thrones()
		&"portal":
			_ask_hunting()
		&"mirror":
			_open_mirror()
		&"forge":
			_open_shop(forge_screen)
		&"merchant":
			_open_shop(market_screen)
		&"board":
			_open_shop(board_screen)


## The camera goes to the owner of the shop, who goes on living behind the page. The board has nobody: there it only comes near.
func _open_shop(screen: SquareScreen) -> void:
	_is_shopping = true
	is_playing = false
	player.has_controls = false
	player.hide()
	var keeper: Node3D = square.keeper(_near)
	if keeper != null:
		_menu_view = _make_view(keeper.global_position, keeper.global_basis.z.normalized())
	else:
		_menu_view = Node3D.new()
		var eye: Camera3D = Camera3D.new()
		var ahead: Vector3 = -square.spot_view(_near)
		eye.fov = 46.0
		eye.position = square.spot_point(_near) - ahead * 1.2 + Vector3.UP * 1.9
		eye.basis = Basis.looking_at(ahead)
		_menu_view.add_child(eye)
	add_child(_menu_view)
	(_menu_view.get_child(0) as Camera3D).make_current()
	screens.open(screen)


func _end_shop() -> void:
	_is_shopping = false
	_menu_view.queue_free()
	camera.make_current()
	player.show()
	is_playing = true
	player.has_controls = true
	player.hush()
	hud.show()
	_update_mouse()


## The same screen of the menu, with the hero in front of the mirror. The world goes on behind it, so that he breathes.
func _open_mirror() -> void:
	if not Session.hero.has_body_choice:
		hud.say_place(&"SQUARE_NO_LOOK")
		return
	_is_dressing = true
	is_playing = false
	player.has_controls = false
	var place: Vector3 = square.spot_point(&"mirror")
	player.respawn(place)
	player.set_armed(false)
	_turn_hero(0)
	_menu_view = _make_view(place, square.spot_view(&"mirror"))
	add_child(_menu_view)
	(_menu_view.get_child(0) as Camera3D).make_current()
	screens.open(body_screen.ask(Session.body_look, Session.sheet().armor_look(), &"BODY_SAVE", _change_look_here))


func _change_look_here(look: BodyLook) -> void:
	Session.take_body_look(look)
	screens.close_all()


func _end_mirror() -> void:
	_is_dressing = false
	player.become(player.hero)
	_menu_view.queue_free()
	camera.make_current()
	is_playing = true
	player.has_controls = true
	player.hush()
	var ahead: Vector3 = square.spot_view(&"mirror")
	player.visual.rotation.y = ViewMath.facing_yaw(ahead)
	camera_rig.look_to_open(ahead, _square_pitch() if is_in_square else camera_rig.start_pitch)
	hud.show()
	_update_mouse()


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
		Session.finish_saving()
	Session.is_saving = false


## Some pictures are drawn behind the curtain first, so that a new place does not start with a stop.
func _open_curtain() -> void:
	for i: int in 6:
		await get_tree().process_frame
	await _fade(0.0)


func _fade(to: float) -> void:
	_curtain.show()
	if to > 0.0:
		_curtain.modulate.a = 0.0
	var tween: Tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_curtain, ^"modulate:a", to, FADE_SECONDS)
	await tween.finished
	_curtain.visible = to > 0.0
