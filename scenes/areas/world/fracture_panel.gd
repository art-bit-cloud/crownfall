class_name FracturePanel
extends CanvasLayer
## The trial panel of the Fracture of the Crown, only in development: F8 opens and closes it. Nothing of it goes to the saved match.
## Usage: tools/jogar_fratura.ps1

const QUALITIES: Array[String] = ["Baixo", "Médio", "Alto", "Ultra"]
const SKIES: Array[String] = ["Limpo", "Névoa", "Chuva", "Tempestade"]
const NIGHT_LIGHT: float = 0.16

var _fracture: CrownFracture
var _world: OpenWorld
var _box: PanelContainer
var _speed: Label
var _is_night: bool = false


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fracture = get_parent()
	_world = _fracture.get_parent()
	# the numbers of the trial are its own
	_fracture.look = _fracture.look.duplicate()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_box = PanelContainer.new()
	_box.position = Vector2(24.0, 150.0)
	_box.hide()
	add_child(_box)
	var list: VBoxContainer = VBoxContainer.new()
	list.custom_minimum_size.x = 700.0
	_box.add_child(list)
	var title: Label = Label.new()
	title.text = "Fratura da Coroa (F8 fecha)"
	list.add_child(title)
	_speed = Label.new()
	list.add_child(_speed)
	var stages: Array[String] = []
	for i: int in Campaign.KINGS + 1:
		stages.append(str(i))
	_row(list, "Estágio", stages, func(i: int) -> void: _fracture.hold(i))
	_row(list, "Testar", ["Cai um Rei", "Abrir de novo", "Chuva de fragmentos"], _try)
	_row(list, "Sistema", ["Ligado", "Desligado"], func(i: int) -> void:
		_fracture.is_on = i == 0
		_fracture.paint())
	_row(list, "Qualidade", QUALITIES, func(i: int) -> void:
		_fracture.level = i
		_fracture.paint())
	_row(list, "Hora", ["Dia", "Noite (simulada)"], func(i: int) -> void: be_night(i == 1))
	_row(list, "Clima", SKIES, func(i: int) -> void:
		_world.weather.is_held = true
		_world.weather.be(i as Weather.Kind)
		_world._deep = -1.0)
	_slider(list, "Brilho", 0.0, 3.0, &"power")
	_slider(list, "Espessura", -0.05, 0.2, &"wide")
	_slider(list, "Fragmentos", 0.0, 3.0, &"motes")
	_slider(list, "Luz do abismo", 0.0, 3.0, &"abyss")


func _process(_delta: float) -> void:
	if _is_night:
		_darken()
	if _box.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_speed.text = "%d quadros por segundo, placa %.2f ms" % [Engine.get_frames_per_second(), RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())]


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode == KEY_F8:
		_box.visible = not _box.visible
		if not _box.visible:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _try(which: int) -> void:
	if which == 0:
		_fracture.hold(mini(_fracture.stage + 1, Campaign.KINGS), true)
	elif which == 1:
		_fracture.replay()
	else:
		_fracture._rest = 0.0


## The world has no night of its own. This only takes its light away, to see the crack against the dark.
func be_night(is_night: bool) -> void:
	_is_night = is_night
	_fracture.night = 1.0 if is_night else 0.0
	_fracture.look.night_power = FractureLook.new().night_power / (NIGHT_LIGHT if is_night else 1.0)
	_fracture.paint()
	_world._deep = -1.0
	Grade.lean(&"night", 1.0 if is_night else 0.0)


func _darken() -> void:
	# the world paints its air again only when something changes: this asks for it, so that the night is over a clean one
	_world._deep = -1.0
	_world._breathe(Vector2(_world.to_local(_world._hero.global_position).x, _world.to_local(_world._hero.global_position).z), 0.0)
	var air: Environment = _world.air()
	var sun: DirectionalLight3D = _world.get_node(^"Sun")
	air.background_energy_multiplier *= NIGHT_LIGHT
	air.ambient_light_energy *= 0.55
	air.fog_light_energy *= NIGHT_LIGHT
	sun.light_energy *= 0.12
	sun.light_color = Color(0.60, 0.72, 1.0)


func _row(list: Control, title: String, words: Array[String], chosen: Callable) -> void:
	var row: HFlowContainer = HFlowContainer.new()
	var label: Label = Label.new()
	label.text = title
	label.custom_minimum_size.x = 100.0
	row.add_child(label)
	for i: int in words.size():
		var button: Button = Button.new()
		button.text = words[i]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(chosen.bind(i))
		row.add_child(button)
	list.add_child(row)


func _slider(list: Control, title: String, low: float, high: float, what: StringName) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	var label: Label = Label.new()
	label.text = title
	label.custom_minimum_size.x = 100.0
	row.add_child(label)
	var slider: HSlider = HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.01
	slider.value = _fracture.look.get(what)
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(value: float) -> void:
		_fracture.look.set(what, value)
		_fracture.paint())
	row.add_child(slider)
	list.add_child(row)
