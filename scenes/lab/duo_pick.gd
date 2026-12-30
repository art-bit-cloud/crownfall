class_name DuoPick
extends Control
## The two choose who they are at the same time, each one with his own device, and read what the abilities do.

signal chosen
signal given_up

const HELP: Array[String] = [
	"Direcional ou analógico: trocar   |   A: pronto   |   B: voltar",
	"A e D: trocar   |   Enter ou espaço: pronto   |   Esc: voltar",
]
const DEVICES: Array[String] = ["controle", "mouse e teclado"]
const FIGURE: Vector2i = Vector2i(280, 560)
const STICK_ON: float = 0.6
const STICK_OFF: float = 0.3

var _ones: Array[HeroClass] = []
var _names: Array[Label] = []
var _abouts: Array[Label] = []
var _rows: Array[VBoxContainer] = []
var _figures: Array[CharacterVisual] = []
var _feet: Array[MenuOption] = []
var _is_set: Array[bool] = [false, false]
var _stick_is_out: bool = false
var _is_done: bool = false


func _ready() -> void:
	_ones = Session.CLASSES.filter(func(one: HeroClass) -> bool: return one.is_ready)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.025, 0.032, 0.044)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var page: HBoxContainer = HBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 80.0
	page.offset_right = -80.0
	page.offset_top = 40.0
	page.offset_bottom = -40.0
	page.add_theme_constant_override(&"separation", 60)
	add_child(page)
	for i: int in 2:
		_make_side(page, i)
		_show_class(i)


func _make_side(page: Control, number: int) -> void:
	var side: VBoxContainer = VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.custom_minimum_size.x = 850.0
	side.alignment = BoxContainer.ALIGNMENT_BEGIN
	side.add_theme_constant_override(&"separation", 6)
	page.add_child(side)
	var who: Label = GameScreen.make_label("Jogador %d, %s" % [number + 1, DEVICES[number]], &"HudLabel")
	who.modulate = Duo.COLORS[number]
	side.add_child(who)
	var head: HBoxContainer = HBoxContainer.new()
	side.add_child(head)
	head.add_child(_button("<", _turn.bind(number, -1)))
	var title: Label = GameScreen.make_label("", &"HudHeading")
	title.add_theme_font_size_override(&"font_size", 52)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(title)
	_names.append(title)
	head.add_child(_button(">", _turn.bind(number, 1)))
	var about: Label = GameScreen.make_label("", &"HudLabel")
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size.y = 68.0
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(about)
	_abouts.append(about)
	side.add_child(HSeparator.new())
	var middle: HBoxContainer = HBoxContainer.new()
	middle.add_theme_constant_override(&"separation", 24)
	side.add_child(middle)
	middle.custom_minimum_size.y = 640.0
	middle.add_child(_make_stage())
	var rows: VBoxContainer = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override(&"separation", 8)
	middle.add_child(rows)
	_rows.append(rows)
	side.add_child(HSeparator.new())
	var foot: MenuOption = _button("", _toggle.bind(number))
	side.add_child(foot)
	_feet.append(foot)
	side.add_child(GameScreen.make_label(HELP[number], &"HudLabel"))


## For the mouse only: the keys of each one are read in _input.
func _button(text: String, action: Callable) -> MenuOption:
	var option: MenuOption = GameScreen.make_option(text, action)
	option.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	option.focus_mode = Control.FOCUS_NONE
	return option


## A small world with one body, his light and his camera.
func _make_stage() -> Control:
	var frame: SubViewportContainer = SubViewportContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view: SubViewport = SubViewport.new()
	view.own_world_3d = true
	view.size = FIGURE
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	frame.add_child(view)
	var air: WorldEnvironment = WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.0, 0.0, 0.0, 0.0)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.62, 0.70, 0.85)
	air.environment.ambient_light_energy = 0.7
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	view.add_child(air)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_energy = 1.9
	sun.light_color = Color(1.0, 0.92, 0.80)
	sun.rotation_degrees = Vector3(-32.0, -150.0, 0.0)
	view.add_child(sun)
	var body: CharacterVisual = CharacterVisual.new()
	var model: Node3D = _ones[0].model.instantiate()
	model.name = "Model"
	body.add_child(model)
	view.add_child(body)
	_figures.append(body)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 30.0
	view.add_child(eye)
	# he looks to -Z, a little to the side
	eye.look_at_from_position(Vector3(-1.1, 1.35, -5.0), Vector3(0.0, 1.05, 0.0))
	eye.current = true
	return frame


func _show_class(number: int) -> void:
	var hero: HeroClass = Duo.classes[number]
	_names[number].text = tr(hero.name_key)
	_abouts[number].text = tr(hero.about_key)
	for old: Node in _rows[number].get_children():
		_rows[number].remove_child(old)
		old.queue_free()
	DuoGuide.write_skills(_rows[number], hero, number)
	var body: CharacterVisual = _figures[number]
	body.embody(hero.model)
	body.bridge_poses(hero.is_heavy)
	body.sheathe(false)
	body.play(&"idle")
	var sheet: HeroSheet = Session.sheet(hero)
	if sheet.weapon_look != null:
		body.hold_gear(sheet.weapon_look, hero.id, sheet.weapon.rarity, false, hero.trail_color)
	else:
		body.hold(sheet.weapon.data.scene if hero.shows_weapon else null, sheet.weapon.rarity)
	body.take_look(sheet.body_look)
	_write_foot(number)


func _write_foot(number: int) -> void:
	_feet[number].text = "PRONTO, esperando o outro" if _is_set[number] else "Escolher"
	_names[number].modulate = Duo.COLORS[number] if _is_set[number] else Color.WHITE


func _turn(number: int, step: int) -> void:
	if _is_set[number] or _is_done:
		return
	Duo.classes[number] = _ones[posmod(_ones.find(Duo.classes[number]) + step, _ones.size())]
	_show_class(number)


func _toggle(number: int) -> void:
	if _is_done:
		return
	_is_set[number] = not _is_set[number]
	_write_foot(number)
	if _is_set[0] and _is_set[1]:
		_is_done = true
		chosen.emit()


func _back(number: int) -> void:
	if _is_done:
		return
	if _is_set[number]:
		_toggle(number)
	else:
		given_up.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		var motion: InputEventJoypadMotion = event
		if motion.axis == JOY_AXIS_LEFT_X:
			if absf(motion.axis_value) > STICK_ON and not _stick_is_out:
				_stick_is_out = true
				_turn(0, 1 if motion.axis_value > 0.0 else -1)
			elif absf(motion.axis_value) < STICK_OFF:
				_stick_is_out = false
	elif event is InputEventJoypadButton and event.is_pressed():
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_LEFT:
				_turn(0, -1)
			JOY_BUTTON_DPAD_RIGHT:
				_turn(0, 1)
			JOY_BUTTON_A, JOY_BUTTON_START:
				_toggle(0)
			JOY_BUTTON_B:
				_back(0)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).physical_keycode:
			KEY_A, KEY_LEFT:
				_turn(1, -1)
			KEY_D, KEY_RIGHT:
				_turn(1, 1)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				_toggle(1)
			KEY_ESCAPE:
				_back(1)
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()
