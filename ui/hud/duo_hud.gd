class_name DuoHud
extends CanvasLayer
## A card for each of the two: who, health, and the abilities with their waits. In the game the first one already has the common screen.
## It also opens the page that explains the abilities (DuoGuide).

const SLOT: float = 74.0
const GAP: float = 8.0
const WIDTH: float = SLOT * 6.0 + GAP * 5.0
const SKILL_KEYS: Array[Array] = [["RT", "RB", "LT", "Y"], ["Q", "E", "F", "R"]]
const POTION_KEYS: Array[String] = ["LB", "2"]
const DODGE_KEYS: Array[String] = ["B", "Espaço"]
const DEVICES: Array[String] = ["controle", "teclado"]

var _cards: Array[Control] = []
var _bars: Array[HudBar] = []
var _names: Array[Label] = []
var _lives: Array[Label] = []
var _states: Array[Label] = []
var _slots: Array[Array] = []
var _buffs: Array[BuffRow] = []
var _guide: DuoGuide = DuoGuide.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i: int in 2:
		var card: Control = Control.new()
		add_child(card)
		_cards.append(card)
		card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT if i == 0 else Control.PRESET_BOTTOM_RIGHT)
		card.offset_left = 60.0 if i == 0 else -60.0 - WIDTH
		card.offset_right = 60.0 + WIDTH if i == 0 else -60.0
		card.offset_top = -256.0
		card.offset_bottom = -104.0
		var plate: ColorRect = ColorRect.new()
		plate.color = Color(0.02, 0.03, 0.045, 0.62)
		plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		plate.offset_left = -14.0
		plate.offset_right = 14.0
		plate.offset_top = -8.0
		plate.offset_bottom = 10.0
		card.add_child(plate)
		var title: Label = _label(card, 24, -4.0)
		title.modulate = Duo.COLORS[i]
		_names.append(title)
		var life: Label = _label(card, 24, -4.0)
		life.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		life.size.x = WIDTH
		_lives.append(life)
		var bar: HudBar = HudBar.new()
		card.add_child(bar)
		bar.position = Vector2(0.0, 34.0)
		bar.size = Vector2(WIDTH, 26.0)
		_bars.append(bar)
		_states.append(_label(card, 24, 88.0))
		var row: Array[CooldownIcon] = []
		for k: int in 6:
			var slot: CooldownIcon = CooldownIcon.new()
			card.add_child(slot)
			slot.position = Vector2(k * (SLOT + GAP), 72.0)
			slot.size = Vector2(SLOT, SLOT)
			slot.own_key = SKILL_KEYS[i][k] if k < 4 else (POTION_KEYS[i] if k == 4 else ["B", "Esp"][i])
			row.append(slot)
		row[4].icon = DuoGuide.POTION_ICON
		row[5].icon = DuoGuide.DODGE_ICON
		_slots.append(row)
		var buffs: BuffRow = BuffRow.new()
		buffs.position = Vector2(0.0, -66.0)
		card.add_child(buffs)
		_buffs.append(buffs)
	# over every other screen of the game
	var top: CanvasLayer = CanvasLayer.new()
	top.layer = 90
	add_child(top)
	top.add_child(_guide)


func _label(card: Control, size: int, top: float) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = &"HudLabel"
	label.add_theme_font_size_override(&"font_size", size)
	label.position.y = top
	card.add_child(label)
	return label


func _input(event: InputEvent) -> void:
	if not Duo.is_here():
		return
	if event.is_action_pressed(Duo.GUIDE):
		if _guide.visible:
			_guide.close()
		elif _is_playing():
			_guide.open()
		else:
			return
		get_viewport().set_input_as_handled()
	elif _guide.visible and event.is_pressed() and (event.is_action(&"pause") or event.is_action(&"ui_cancel")):
		_guide.close()
		get_viewport().set_input_as_handled()


func _is_playing() -> bool:
	return not get_tree().paused and Duo.lead.has_controls and Duo.lead.is_physics_processing()


func _process(_delta: float) -> void:
	if not Duo.is_here():
		return
	if _guide.visible and not get_tree().paused:
		_guide.hide()
	var is_playing: bool = _is_playing()
	for i: int in 2:
		# in the game the corner of the first one is of the common screen
		_cards[i].visible = is_playing and (i == 1 or not Duo.lead.get_parent() is Arena)
		var who: Player = Duo.heroes(Duo.lead)[i]
		if _buffs[i].status != who.status:
			_buffs[i].follow(who.status)
		_names[i].text = "%d  %s  (%s)" % [i + 1, tr(who.hero.name_key), DEVICES[i]]
		_lives[i].text = "%d / %d" % [who.health.health, who.health.max_health]
		_bars[i].part = float(who.health.health) / who.health.max_health
		_states[i].visible = who.is_dead()
		_states[i].text = "Caído. Fique perto para levantar: %d%%" % roundi(Duo.rising(who) * 100.0)
		var has_slots: bool = not who.is_dead() and not who.input.is_peaceful
		var skills: Array[AttackData] = who.hero.skills()
		for k: int in 6:
			var slot: CooldownIcon = _slots[i][k]
			slot.visible = has_slots and (k >= 4 or k < skills.size())
			if not slot.visible:
				continue
			match k:
				4:
					slot.set_cooldown(who.potion_ticks, Player.POTION_COOLDOWN)
				5:
					slot.set_cooldown(who.get_dodge_cooldown(), Player.DODGE_COOLDOWN)
				_:
					if slot.icon != who.hero.icon_of(k):
						slot.icon = who.hero.icon_of(k)
					slot.set_cooldown(who.skill_ticks[k], skills[k].cooldown_ticks)
