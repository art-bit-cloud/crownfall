extends Node
## The three pairs of wings with their light at the most (awake, all the time), in the class lab. Only to look; saves nothing.
## Usage: tools/jogar_asas.ps1     Pictures: tools/film.sh -- wings_glow --fotos

var _lab: ClassLab
var _pair: int = 0
var _name: Button


func _ready() -> void:
	_lab = (load("res://scenes/lab/class_lab.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(_lab)
	await _lab.ready
	_lab.panel(false)
	_lab.orbit = Vector2(0.25, -0.12)
	_lab.distance = 5.6
	_build()
	_wear()
	if OS.get_cmdline_user_args().has("--fotos"):
		_photograph()


func _process(_delta: float) -> void:
	if _name == null:
		return
	_lab.player.wing_powers.awake_ticks = WingPowers.AWAKE_TICKS
	_lab.player.visual.power_wings(0.0, true)


func _wear() -> void:
	var pair: GearData = Session.GEAR.of_kind(GearData.Kind.WINGS)[_pair]
	Session.wear_wings(pair)
	_name.text = "Asa: %s (trocar)" % tr(pair.name_key)


func _next() -> void:
	_pair = (_pair + 1) % 3
	_wear()


func _build() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	var list: VBoxContainer = VBoxContainer.new()
	list.position = Vector2(24.0, 24.0)
	layer.add_child(list)
	_name = _button(list, "", _next)
	_button(list, "Parado", _lab.show_move.bind(&"idle"))
	_button(list, "Correr", _lab.show_move.bind(&"run"))
	_button(list, "Atacar", _lab.combo)
	var hint: Label = Label.new()
	hint.text = "Botão direito gira, roda aproxima, Esc sai"
	list.add_child(hint)


func _button(list: VBoxContainer, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	list.add_child(button)
	return button


func _photograph() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	for pair: int in 3:
		_pair = pair
		_wear()
		await get_tree().create_timer(1.5).timeout
		await _take(str(pair))
	_lab.show_move(&"run")
	await get_tree().create_timer(1.0).timeout
	await _take("correndo")
	get_tree().quit()


func _take(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/brilho_%s.jpg" % title, 0.9)
