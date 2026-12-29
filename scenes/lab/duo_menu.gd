class_name DuoMenu
extends Control
## First screen of the test for two: which world, and the class of each one. "-- --solo" opens the game of one person.

const WORLDS: Array[Array] = [
	[&"start", "Início, tutorial e castelo", "Tela inicial, a estrada com os tutoriais, a chegada ao castelo e, depois, o pátio e a caçada."],
	[&"court", "Pátio", "O lobby. O portal leva os dois para a caçada."],
	[&"hunt", "Caçada", "O reino, do primeiro bando até o Rei Migalha."],
	[&"vharog", "Chefe: Vharog, o Rei Sapo", "Pântano. Na metade da vida ele muda de forma."],
	[&"bishop", "Chefe: Bispo de Cera", "Capela das velas."],
	[&"duelist", "Chefe: Duelista de Espelhos", "Salão dos espelhos. Ela faz cópias de si mesma."],
]
const SCENES: Dictionary[StringName, String] = {
	&"vharog": "res://scenes/lab/vharog_lab.tscn", &"bishop": "res://scenes/lab/boss_lab.tscn", &"duelist": "res://scenes/lab/boss_lab.tscn",
}
const MAIN: String = "res://scenes/main/main.tscn"
const HELP: Array[String] = [
	"Jogador 1, controle\nAndar: analógico esquerdo   |   Câmera: analógico direito\nBater: X   |   Esquivar: B   |   Poção: LB\nHabilidades: RT, RB, LT e Y   |   Mira: R3",
	"Jogador 2, mouse e teclado\nAndar: WASD   |   Câmera: mouse\nBater: botão esquerdo   |   Esquivar: espaço   |   Poção: 2\nHabilidades: Q, E, F e R   |   Mira: C",
]

var _about: Label = Label.new()
var _classes: Array[MenuOption] = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--solo"):
		Duo.is_on = false
		get_tree().change_scene_to_file.call_deferred(MAIN)
		return
	for arg: String in args:
		if arg.begins_with("--mundo=") and not Duo.is_on:
			_open.call_deferred(StringName(arg.trim_prefix("--mundo=")))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.025, 0.032, 0.044)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var page: HBoxContainer = HBoxContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 116
	page.offset_right = -116
	page.add_theme_constant_override(&"separation", 90)
	add_child(page)
	var left: VBoxContainer = _column(page)
	var title: Label = GameScreen.make_label(&"GAME_NAME", &"TitleLabel")
	title.uppercase = true
	title.add_theme_font_size_override(&"font_size", 84)
	left.add_child(title)
	left.add_child(GameScreen.make_label("Teste para dois jogadores. Escolha o mundo:", &"HudLabel"))
	left.add_child(HSeparator.new())
	for data: Array in WORLDS:
		var option: MenuOption = GameScreen.make_option(data[1], _open.bind(data[0]))
		option.focus_entered.connect(func() -> void: _about.text = data[2])
		left.add_child(option)
		if data[0] == Duo.world:
			option.grab_focus.call_deferred()
	left.add_child(HSeparator.new())
	left.add_child(GameScreen.make_option(&"QUIT_SHORT", get_tree().quit))
	_about.theme_type_variation = &"HudLabel"
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size = Vector2(0.0, 70.0)
	left.add_child(_about)
	var right: VBoxContainer = _column(page)
	right.add_theme_constant_override(&"separation", 14)
	for i: int in 2:
		var help: Label = GameScreen.make_label(HELP[i], &"HudLabel")
		help.modulate = Duo.COLORS[i]
		right.add_child(help)
		var choice: MenuOption = GameScreen.make_option(&"", _next_class.bind(i))
		choice.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		choice.focus_entered.connect(func() -> void: _about.text = "Aperte para trocar a classe.")
		_classes.append(choice)
		right.add_child(choice)
		right.add_child(HSeparator.new())
	right.add_child(GameScreen.make_label("A tela é uma só: a câmera se afasta quando vocês se separam.\nQuem anda muito na frente chama o outro para perto.\nSe um cair, o outro levanta ficando 3 segundos ao lado.\nTecla 1, ou direcional para a esquerda: o que faz cada habilidade.\nStart ou Esc: pausar ou voltar para cá.", &"HudLabel"))
	_write_classes()


func _column(page: Control) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(column)
	return column


func _next_class(number: int) -> void:
	var ready_ones: Array[HeroClass] = Session.CLASSES.filter(func(one: HeroClass) -> bool: return one.is_ready)
	Duo.classes[number] = ready_ones[(ready_ones.find(Duo.classes[number]) + 1) % ready_ones.size()]
	_write_classes()


func _write_classes() -> void:
	for i: int in 2:
		_classes[i].text = "Classe do jogador %d:  %s  >" % [i + 1, tr(Duo.classes[i].name_key)]


func _open(world: StringName) -> void:
	Duo.is_on = true
	Duo.world = world
	get_tree().change_scene_to_file(SCENES.get(world, MAIN))
