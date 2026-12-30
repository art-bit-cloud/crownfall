class_name DuoGuide
extends Control
## What each ability of the two does, side by side. The game waits while it is open.

const DODGE_ICON: Texture2D = preload("res://assets/ui/icons/run.png")
const POTION_ICON: Texture2D = preload("res://assets/ui/icons/potion.png")
const ABOUT: Dictionary[StringName, String] = {
	&"SKILL_SPIN": "Gira a espada em volta do corpo. Acerta todos os que estão perto e empurra.",
	&"SKILL_STUN": "Pancada forte no chão à frente. Deixa os inimigos tontos por uns 2 segundos; chefes, por menos tempo.",
	&"SKILL_IMPALE": "Avança e atravessa um inimigo. Os leves são arremessados. Dá Escudo aos dois.",
	&"SKILL_CROWN": "A mais forte. Salta e esmaga uma área grande. Nada o fere durante o golpe.",
	&"SKILL_QUAKE": "Soco no chão que empurra todos em volta. O chão fica em brasa e dá Força a quem pisar nele.",
	&"SKILL_STONE": "Arranca um pedaço do chão e joga longe. Tirada de chão já quebrado, a pedra é maior e mais forte.",
	&"SKILL_RUSH": "Corre de ombro levando os inimigos leves junto. O impacto dá Escudo aos dois.",
	&"SKILL_WAR_CRY": "A mais forte. Atordoa em volta e dá Força e Pressa aos dois por alguns segundos.",
	&"SKILL_TOLL": "Uma onda de som em linha reta, que fere quem estiver no caminho.",
	&"SKILL_MANTLE": "Um sino de bronze protege os dois. Ele estoura em quem está perto quando quebra.",
	&"SKILL_VIGIL": "Um círculo de velas no chão. Quem fica dentro recupera vida aos poucos.",
	&"SKILL_LAST_TOLL": "A mais forte. Por 5 segundos ninguém morre, e quem estava caído levanta.",
	&"SKILL_DANCE": "Some e corta até 5 inimigos, volta ao lugar de onde saiu e joga todos para longe.",
	&"SKILL_NIGHT": "Fica invisível por 10 segundos. O golpe que sai do véu dá o triplo de dano e acaba com ele.",
	&"SKILL_MOON": "Lança uma lâmina que vai e volta e marca o primeiro atingido. Aperte de novo para aparecer nas costas dele.",
	&"SKILL_SMOKE": "A mais forte. Nuvem de 8 segundos: dentro dela vocês dois correm e batem mais, e os inimigos se perdem.",
	&"SKILL_VEIL": "Atravessa os inimigos como sombra, corta por trás e marca a alma deles.",
	&"SKILL_HOOK": "Uma foice gigante puxa os inimigos até você e marca a alma deles. Os pesados não são puxados.",
	&"SKILL_SOULS": "Arranca as almas marcadas: muito dano em cada marcado, e cura você um pouco por alma.",
	&"SKILL_POSSESSION": "A mais forte. Entra no corpo de um inimigo e explode de dentro dele. Marca quem está perto.",
	&"SKILL_CIRCLE": "Círculo de energia em volta do corpo, e três almas que buscam inimigos.",
	&"SKILL_CORTEGE": "Três esqueletos lutam por você durante 12 segundos. Aperte de novo para eles correrem e explodirem.",
	&"SKILL_SPINE": "Uma coluna de ossos rasga o chão em linha reta e se fecha no último inimigo da fila.",
	&"SKILL_KING": "A mais forte. Um esqueleto gigante sai do chão e esmaga uma área grande.",
	&"SKILL_ABSENT": "Some e reaparece batendo por trás do inimigo.",
	&"SKILL_GATES": "Um punho para cada lado. Empurra todos em volta e dá Escudo aos dois.",
	&"SKILL_RETURN": "Joga o inimigo para cima e o espera do outro lado. Nos pesados, bate pela frente e por trás.",
	&"SKILL_SENTENCE": "A mais forte. Some e cai do alto com um raio, acertando uma área grande. Nada o fere durante o golpe.",
}
## The Cortejo waits for the dead before it comes back, so its own number is not the whole wait.
const WAITS: Dictionary[StringName, int] = {&"SKILL_CORTEGE": 14}

var _page: HBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()


func open() -> void:
	if _page != null:
		_page.get_parent().queue_free()
	var back: ColorRect = ColorRect.new()
	back.color = Color(0.015, 0.022, 0.032, 0.93)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	_page = HBoxContainer.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.offset_left = 90.0
	_page.offset_right = -90.0
	_page.offset_top = 60.0
	_page.offset_bottom = -90.0
	_page.add_theme_constant_override(&"separation", 80)
	back.add_child(_page)
	for i: int in 2:
		_write(Duo.heroes(Duo.lead)[i], i)
	var foot: Label = GameScreen.make_label("1 no teclado ou direcional para a esquerda no controle: fechar     |     Um abre a Brecha e o outro fecha: o golpe dá 50% mais dano", &"HudLabel")
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -70.0
	foot.offset_bottom = -30.0
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	back.add_child(foot)
	show()
	get_tree().paused = true


func close() -> void:
	if not visible:
		return
	hide()
	get_tree().paused = false
	Duo.lead.hush()


func _write(who: Player, number: int) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 1.0
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override(&"separation", 16)
	_page.add_child(column)
	var title: Label = GameScreen.make_label("Jogador %d: %s" % [number + 1, tr(who.hero.name_key)], &"HudHeading")
	title.add_theme_font_size_override(&"font_size", 40)
	title.modulate = Duo.COLORS[number]
	column.add_child(title)
	column.add_child(HSeparator.new())
	write_skills(column, who.hero, number)
	_row(column, DODGE_ICON, tr(&"SKILL_DODGE"), DuoHud.DODGE_KEYS[number], 0, "Rola para o lado em que está andando. Durante a esquiva nenhum golpe acerta.", number)
	_row(column, POTION_ICON, tr(&"SKILL_POTION"), DuoHud.POTION_KEYS[number], roundi(Player.POTION_COOLDOWN / 60.0), "Recupera metade da vida.", number)


## The four abilities of a class, with the keys of this player.
static func write_skills(column: Control, hero: HeroClass, number: int) -> void:
	var skills: Array[AttackData] = hero.skills()
	for i: int in skills.size():
		var key: StringName = hero.key_of(i)
		_row(column, hero.icon_of(i), TranslationServer.translate(key), DuoHud.SKILL_KEYS[number][i], WAITS.get(key, roundi(skills[i].cooldown_ticks / 60.0)), ABOUT.get(key, "") + _breach(skills[i]), number)


## Brecha: the ability of one opens it, and the ability of the other closes it with more damage.
static func _breach(skill: AttackData) -> String:
	var use: AttackData.BreachUse = skill.breach
	if use == AttackData.BreachUse.NONE and skill.follow != null:
		use = skill.follow.breach
	return ["", " Abre Brecha.", " Fecha Brecha."][use]


static func _row(column: Control, icon: Texture2D, title: String, key: String, wait: int, about: String, number: int) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 22)
	column.add_child(row)
	var slot: CooldownIcon = CooldownIcon.new()
	slot.icon = icon
	slot.own_key = key
	slot.custom_minimum_size = Vector2(88.0, 88.0)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slot)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	var head: Label = GameScreen.make_label(title + ("   recarga %d s" % wait if wait > 0 else ""), &"HudLabel")
	head.add_theme_font_size_override(&"font_size", 25)
	head.modulate = Duo.COLORS[number]
	words.add_child(head)
	var text: Label = GameScreen.make_label(about, &"HudLabel")
	text.add_theme_font_size_override(&"font_size", 22)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(text)
