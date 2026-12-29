class_name ClassLab
extends Node3D
## A hall to look at one class: every movement, blow and picture, slow or fast, from any side.
## Usage: Crownfall.exe -- --lab. Nothing is saved.

const SPEEDS: Array[float] = [1.0, 0.5, 0.25, 0.1]
const MOVES: Array[StringName] = [&"idle", &"relax", &"walk", &"walk_relax", &"run", &"run_relax", &"stop", &"draw", &"sheathe", &"dodge", &"hurt", &"death"]

var orbit: Vector2 = Vector2(0.6, -0.16)
var distance: float = 5.0

var _director: LabDirector = LabDirector.new()
var _speed: int = 0
var _queue: Array[AttackData] = []
var _show: StringName = &""
var _fps: Label
var _list: VBoxContainer
var _still: EnemyData
var _kind: PackedScene = preload("res://scenes/enemies/thief.tscn")

@onready var player: Player = $Player
@onready var effects: Effects = $Effects
@onready var _dummies: Node3D = $Dummies
@onready var _eye: Camera3D = $Eye


## Never lets a dummy attack.
class LabDirector:
	extends EncounterDirector

	func request(_enemy: Enemy, _cost: int = 1, _is_urgent: bool = false) -> bool:
		return false


static func is_wanted() -> bool:
	return OS.get_cmdline_user_args().has("--lab")


func _ready() -> void:
	Session.is_saving = false
	HitStop.clear()
	add_child(_director)
	_director.camera = _eye
	player.effects = effects
	player.camera = _eye
	player.has_controls = false
	effects.shook.connect(func(amount: float) -> void: _eye.h_offset = randf_range(-1.0, 1.0) * amount * Settings.shake)
	add_child(_make_floor())
	use_kind(_kind)
	_build_panel()
	take(Session.hero)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func take(hero: HeroClass) -> void:
	Session.choose(hero)
	player.become(hero)
	player.set_armed(true)
	_show = &""
	_fill_list()
	if _dummies.get_child_count() == 0:
		place_dummies(3)


## Which enemy stands in the hall. It never walks.
func use_kind(kind: PackedScene) -> void:
	_kind = kind
	var sample: Enemy = kind.instantiate()
	_still = sample.data.duplicate() as EnemyData
	_still.speed = 0.0
	sample.free()


func place_dummies(amount: int, life: int = 100000) -> void:
	player.set(&"_target", null)
	for old: Node in _dummies.get_children():
		_dummies.remove_child(old)
		old.queue_free()
	for i: int in amount:
		var dummy: Enemy = _kind.instantiate()
		dummy.data = _still
		dummy.setup(player, _director, effects, 1.0, 0.0)
		var ring: int = i / 4
		dummy.position = Vector3(0.0, 0.0, -2.4 - ring * 1.4).rotated(Vector3.UP, (i % 4 - (minf(amount, 4) - 1.0) * 0.5) * 0.6)
		_dummies.add_child(dummy)
		dummy.health.setup(life)


func weaken() -> void:
	for dummy: Node in _dummies.get_children():
		if (dummy as Enemy).is_alive():
			(dummy as Enemy).health.setup(1)
	strike(player.hero.skill)


func strike(attack: AttackData) -> void:
	_show = &""
	player.position = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.call(&"_start_attack", attack, Vector3.FORWARD)


func combo() -> void:
	_queue.assign(player.hero.combo)
	strike(_queue.pop_front())


## Plays one clip by itself, again and again.
func show_move(clip: StringName) -> void:
	_show = clip
	_queue.clear()
	player.visual.sheathe(String(clip).contains("relax"))
	player.visual.play(clip, 0 if CharacterVisual.LOOPS.has(clip) else _length(clip), 0.1)


func show_picture(sheet: StringName) -> void:
	var is_flat: bool = FxCatalog.SHEETS[player.hero.id][sheet][2]
	effects.card(player.hero.id, sheet, Vector3(0.0, 0.0 if is_flat else 1.2, -1.6), 0.0, 0.0, null, maxf(FxCatalog.SHEETS[player.hero.id][sheet][0], 0.6))


func _length(clip: StringName) -> int:
	return {&"draw": 22, &"sheathe": 26, &"dodge": 28, &"hurt": 36, &"death": 45, &"stop": 22}.get(clip, 60)


func _physics_process(_delta: float) -> void:
	HitStop.advance()
	if _show != &"" and not CharacterVisual.LOOPS.has(_show) and Engine.get_physics_frames() % (_length(_show) + 40) == 0:
		player.visual.play(_show, _length(_show), 0.1)
	if not _queue.is_empty() and player.state == Player.State.ATTACK and bool(player.call(&"_can_chain")):
		strike(_queue.pop_front())
	if player.state == Player.State.MOVE and _show != &"":
		player.set_physics_process(false)
	elif not player.is_physics_processing():
		player.set_physics_process(true)


func _process(_delta: float) -> void:
	var middle: Vector3 = Vector3(0.0, 1.05, -0.4 if _show == &"" else 0.0)
	_eye.global_position = middle + Basis.from_euler(Vector3(orbit.y, orbit.x, 0.0)) * Vector3(0.0, 0.0, distance)
	_eye.look_at(middle)
	_eye.h_offset = move_toward(_eye.h_offset, 0.0, 0.02)
	_fps.text = "%d FPS" % Engine.get_frames_per_second()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
		var way: Vector2 = (event as InputEventMouseMotion).relative
		orbit = Vector2(orbit.x - way.x * 0.006, clampf(orbit.y - way.y * 0.006, -1.4, 0.1))
	elif event is InputEventMouseButton and event.is_pressed():
		var button: MouseButton = (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(distance * 0.9, 0.9)
		elif button == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(distance * 1.1, 16.0)
	elif event.is_action_pressed(&"pause"):
		get_tree().quit()


func _make_floor() -> MeshInstance3D:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	var stone: StandardMaterial3D = StandardMaterial3D.new()
	stone.albedo_texture = preload("res://assets/textures/map/cobblestone_floor_07_a.png")
	stone.albedo_color = Color(0.55, 0.57, 0.62)
	stone.uv1_scale = Vector3(18.0, 18.0, 1.0)
	stone.roughness = 0.9
	plane.material = stone
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = plane
	return ground


func panel(shown: bool) -> void:
	$Panel.visible = shown


func _build_panel() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Panel"
	add_child(layer)
	var back: PanelContainer = PanelContainer.new()
	back.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	back.custom_minimum_size.x = 420.0
	layer.add_child(back)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	back.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_fps = Label.new()
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.offset_left = -190.0
	_fps.offset_top = 18.0
	layer.add_child(_fps)


func _fill_list() -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_title(tr(&"LAB_TITLE"))
	_button(tr(&"LAB_CLASS") % tr(player.hero.name_key), func() -> void: take(Session.CLASSES[(Session.CLASSES.find(player.hero) + 1) % Session.CLASSES.size()]))
	_button(tr(&"LAB_WINGS") % (tr(Session.wings.name_key) if Session.wings != null else tr(&"LAB_NONE")), next_wings)
	_button(tr(&"LAB_SPEED") % roundi(SPEEDS[_speed] * 100.0), func() -> void:
		_speed = (_speed + 1) % SPEEDS.size()
		Engine.time_scale = SPEEDS[_speed]
		_fill_list())
	_button(tr(&"LAB_SHOWN") % tr(&"LAB_ON" if Settings.shows_effects else &"LAB_OFF"), func() -> void:
		Settings.shows_effects = not Settings.shows_effects
		_fill_list())
	_button(tr(&"OPTION_EFFECTS") % tr(StringName("QUALITY_%d" % Settings.effects_quality)), func() -> void:
		Settings.effects_quality = (Settings.effects_quality + 1) % 4
		_fill_list())
	_button(tr(&"LAB_DUMMIES"), place_dummies.bind(3))
	_button(tr(&"LAB_CROWD"), place_dummies.bind(12))
	_button(tr(&"LAB_LIMP"), weaken)
	_title(tr(&"LAB_BLOWS"))
	_button(tr(&"LAB_COMBO"), combo)
	for i: int in player.hero.combo.size():
		_button(tr(&"LAB_BLOW") % (i + 1), strike.bind(player.hero.combo[i]))
	for i: int in player.hero.skills().size():
		_button(tr(player.hero.key_of(i)), strike.bind(player.hero.skills()[i]))
	_title(tr(&"LAB_MOVES"))
	for clip: StringName in MOVES:
		_button(clip, show_move.bind(clip))
	_title(tr(&"LAB_PICTURES"))
	for sheet: StringName in FxCatalog.SHEETS[player.hero.id]:
		_button(sheet, show_picture.bind(sheet))
	var hint: Label = Label.new()
	hint.text = tr(&"LAB_HINT")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(hint)


func next_wings() -> void:
	var pairs: Array[GearData] = Session.GEAR.of_kind(GearData.Kind.WINGS)
	var next: int = pairs.find(Session.wings) + 1
	Session.wear_wings(pairs[next] if next < pairs.size() else null)
	_fill_list()


func _title(text: String) -> void:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = &"SectionLabel"
	_list.add_child(label)


func _button(text: String, action: Callable) -> void:
	var button: Button = Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	_list.add_child(button)
