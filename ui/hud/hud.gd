class_name Hud
extends Control

const NAME_SECONDS: float = 2.0
const GAIN_SECONDS: float = 1.6
const XP_LIGHT: Color = Color(1.0, 0.93, 0.70)
const BREACH_IN: float = 0.09
const BREACH_OUT: float = 0.14
const SPEECH_SECONDS: float = 3.6
const LEARNED: Color = Color(0.55, 1.0, 0.6, 0.75)
## Places of the cross, from its corner. The controller has the abilities above it, each one where its button is: X, Y, B and A.
const SIDE: Vector2 = Vector2(92.0, 112.0)
const SMALL: Vector2 = Vector2(42.0, 50.0)
const ROW: Vector2 = Vector2(68.0, 80.0)
const FRONT: Array[Vector2] = [Vector2(38.0, 8.0), Vector2(116.0, -54.0), Vector2(194.0, 8.0), Vector2(116.0, 72.0)]
const MESSAGE_SIZE: int = 60
const VOICES: Dictionary[String, StringName] = {"KING": &"BOSS_NAME", "OVERSEER": &"OVERSEER_NAME", "PILGRIM": &"PILGRIM_NAME", "MAGE": &"MAGE_NAME", "INQUISITOR": &"INQUISITOR_NAME"}

var _player: Player
var _arena: Arena
var _notices: Line = Line.new(_write_notice)
var _messages: Line = Line.new(_write_message)
## Whoever owns the bar on the top.
var _king: Enemy
var _speech_time: float = 0.0
var _name_time: float = 0.0
var _item_time: float = 0.0
## The last one used.
var _top_skill: int = -1
var _top_flask: int = -1
var _held: Array[ItemInstance] = []
## In the middle of the four abilities: the button to hold.
var _hold: Label = Label.new()
## What came in the last moment, added up beside the bar.
var _xp_gain: Label = Label.new()
var _xp_sum: int = 0
## How much is left, under the bar.
var _xp_left: Label = Label.new()
var _xp_time: float = 0.0
var _gold_shown: int = -1
var _gold_tween: Tween
## Without fights: only the hero, the gold and what is near.
var _is_calm: bool = false
var _near: PanelContainer = PanelContainer.new()
var _lesson: PanelContainer = PanelContainer.new()
var _near_name: StringName = &""
var _near_ready: bool = false
## Below the health bar of the boss, and under the one of the hero.
var _boss_breach: BreachIcon = BreachIcon.new()
var _buffs: BuffRow = BuffRow.new()

@onready var _console: HudConsole = %Console
@onready var _health_bar: HudBar = %HealthBar
## Blue: the chosen ability comes back. Green: the breath for the next dodge.
@onready var _skill_bar: HudBar = %SkillBar
@onready var _breath_bar: HudBar = %BreathBar
@onready var _cross: Control = %Cross
@onready var _weapon: CooldownIcon = %Weapon
@onready var _amulet: CooldownIcon = %Amulet
@onready var _item_name: Label = %ItemName
## Life, recharge and might, in the order of Player.Flask.
@onready var _flasks: Array[CooldownIcon] = [%Potion, %Surge, %Might]
@onready var _skills: Array[CooldownIcon] = [%Spin, %Skill2, %Skill3, %Skill4]
@onready var _xp_bar: XpBar = %XpBar
@onready var _gold: Label = %Gold
@onready var _objective: Label = %Objective
@onready var _coin: TextureRect = %Coin
@onready var _action_name: Label = %ActionName
@onready var _message: Label = %Message
@onready var _speech: RichTextLabel = %Speech
@onready var _notice: Label = %Notice
@onready var _boss_bar: HudBar = %BossBar
@onready var _boss_name: Label = %BossName
@onready var _breach_text: Label = %BreachText
@onready var _card: ItemCard = %ItemCard


## Without an arena (the room of the bosses) there are no waves and no places to tell.
func setup(player: Player, arena: Arena = null) -> void:
	_player = player
	_arena = arena
	_near.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_near.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_near.offset_top = -250
	_near.offset_bottom = -200
	var plate: StyleBoxFlat = StyleBoxFlat.new()
	plate.bg_color = Color(0.02, 0.03, 0.045, 0.78)
	plate.border_color = Color(0.72, 0.58, 0.36, 0.55)
	plate.border_width_bottom = 1
	plate.border_width_top = 1
	plate.set_content_margin_all(10.0)
	plate.content_margin_left = 26.0
	plate.content_margin_right = 26.0
	_near.add_theme_stylebox_override(&"panel", plate)
	add_child(_near)
	_near.hide()
	_lesson.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_lesson.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_lesson.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_lesson.offset_top = -180
	_lesson.offset_bottom = -180
	_lesson.add_theme_stylebox_override(&"panel", plate)
	_lesson.hide()
	add_child(_lesson)
	_buffs.side = 32.0
	add_child(_buffs)
	_buffs.position = Vector2(156.0, 114.0)
	_buffs.follow(player.status)
	_buffs.wings = player.wing_powers
	_boss_breach.position = Vector2(362.0, 20.0)
	_boss_breach.size = Vector2(28.0, 28.0)
	_boss_bar.add_child(_boss_breach)
	_hold.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_hold.theme_type_variation = &"HudLabel"
	_hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hold.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hold.add_theme_font_size_override(&"font_size", 22)
	_cross.add_child(_hold)
	_hold.position = Vector2(110.0, 30.0)
	_hold.size = Vector2(80.0, 36.0)
	_xp_bar.gift_color = XP_LIGHT
	_xp_gain.theme_type_variation = &"HudHeading"
	_xp_gain.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_xp_gain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_gain.add_theme_font_size_override(&"font_size", 19)
	_xp_gain.add_theme_color_override(&"font_color", XP_LIGHT)
	_xp_gain.modulate.a = 0.0
	add_child(_xp_gain)
	_xp_gain.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_xp_gain.offset_left = -224.0
	_xp_gain.offset_right = -52.0
	_xp_gain.offset_top = -108.0
	_xp_gain.offset_bottom = -80.0
	_xp_gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_xp_left.theme_type_variation = &"HudLabel"
	_xp_left.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_xp_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_left.add_theme_font_size_override(&"font_size", 14)
	_xp_left.add_theme_color_override(&"font_color", Color(0.78, 0.73, 0.62, 0.9))
	add_child(_xp_left)
	_xp_left.position = Vector2(40.0, 168.0)
	Session.leveled_up.connect(_on_leveled_up)
	Settings.device_changed.connect(_write_near)
	Settings.device_changed.connect(_lay_cross)
	player.health.changed.connect(_show_health)
	_show_health(player.health.health, player.health.max_health)
	player.status.received.connect(func(buff: BuffData, from: StatusComponent, heals: int) -> void:
		if buff.kind == BuffData.Kind.MEND and heals > 0:
			_health_bar.fill(float(heals) / player.health.max_health, 0.3, buff.look.birth_seconds))
	if arena != null:
		_listen(arena)
	Session.xp_changed.connect(_show_xp)
	Session.xp_gained.connect(_on_xp_gained)
	Session.gold_changed.connect(_show_gold)
	Session.item_found.connect(_on_item_found)
	Session.item_recycled.connect(_on_item_recycled)
	Session.skin_learned.connect(_on_skin_learned)
	Session.stats_changed.connect(_drop_stale_card)
	Session.stats_changed.connect(_show_skill)
	Session.stats_changed.connect(_show_xp)
	_show_skill()
	_lay_cross()
	_show_xp()
	_show_gold()


func _listen(arena: Arena) -> void:
	arena.wave_started.connect(_on_wave_started)
	arena.boss_came.connect(_on_boss_came)
	arena.enemy_spoke.connect(_on_enemy_spoke)
	arena.wave_cleared.connect(func(wave: int) -> void: _say(tr(&"BOSS_CLEARED" if Arena.is_boss_wave(wave) else &"WAVE_CLEARED"), 2.4))
	arena.player_fell.connect(func() -> void: _say(tr(&"FELL"), 2.4))
	arena.place_changed.connect(func(place: StringName, _ambience: StringName) -> void: _say(tr(place), 2.4))


func _process(delta: float) -> void:
	if _player == null:
		return
	for i: int in _flasks.size():
		_flasks[i].set_cooldown(_player.flask_ticks[i], Player.FLASK_COOLDOWNS[i])
	_flasks[Player.Flask.LIFE].count = Session.spare_potions
	if _player.chosen_flask != _top_flask:
		if _top_flask >= 0:
			_item_time = NAME_SECONDS
			_item_name.text = tr(Player.FLASK_NAMES[_player.chosen_flask])
		_top_flask = _player.chosen_flask
		_lay_cross()
	# What was just chosen or used says its name.
	var chosen: int = _player.chosen_skill
	if chosen != _top_skill:
		if _top_skill >= 0:
			_name_time = NAME_SECONDS
		_top_skill = chosen
	var casting: bool = Settings.using_controller and _player.input.is_casting()
	_hold.modulate = CooldownIcon.BRIGHT * 1.25 if casting else Color(1.0, 1.0, 1.0, 0.3 if _is_calm else 0.75)
	var skills: Array[AttackData] = _player.hero.skills()
	for i: int in skills.size():
		_skills[i].set_cooldown(_player.skill_ticks[i], skills[i].cooldown_ticks)
		_skills[i].is_lit = casting and _player.skill_ticks[i] == 0
		if _player.skill_ticks[i] > skills[i].cooldown_ticks - 10:
			_name_time = NAME_SECONDS
	if _player.flask_ticks[_top_flask] > Player.FLASK_COOLDOWNS[_top_flask] - 10:
		_item_time = NAME_SECONDS
		_item_name.text = tr(Player.FLASK_NAMES[_top_flask])
	_name_time -= delta
	_item_time -= delta
	_item_name.modulate.a = clampf(_item_time * 3.0, 0.0, 1.0)
	_action_name.text = tr(Session.hero.key_of(chosen))
	_action_name.modulate.a = clampf(_name_time * 3.0, 0.0, 1.0)
	_health_bar.shield = _player.status.shield_part()
	_skill_bar.part = 1.0 - float(_player.skill_ticks[chosen]) / skills[chosen].cooldown_ticks
	_breath_bar.part = 1.0 - float(_player.get_dodge_cooldown()) / Player.DODGE_COOLDOWN
	_objective.text = _arena.objective() if _arena != null else ""
	_breach_text.modulate.a = move_toward(_breach_text.modulate.a, float(_boss_breach.is_open()), delta / (BREACH_IN if _boss_breach.is_open() else BREACH_OUT))
	_boss_bar.visible = is_instance_valid(_king) and _king.is_alive()
	_notice.modulate.a = _notices.tick(delta)
	_xp_time -= delta
	_xp_gain.modulate.a = clampf(_xp_time * 3.0, 0.0, 1.0) if _xp_time < GAIN_SECONDS else 0.0
	_speech_time -= delta
	_speech.modulate.a = clampf(_speech_time * 2.0, 0.0, 1.0)
	_message.modulate.a = _messages.tick(delta)


## In the square there is nothing to fight: the abilities rest and the objective goes away. In the open field only the objective does.
func set_calm(calm: bool, has_objective: bool = not calm) -> void:
	_is_calm = calm
	for part: Control in [_weapon, _amulet] + _flasks:
		part.modulate.a = 0.3 if calm else 1.0
	_objective.visible = has_objective
	_action_name.visible = not calm
	_king = null
	_speech_time = 0.0
	_show_skill()
	show_near(&"", false)


func say_place(place: StringName) -> void:
	_say(tr(place), 2.4)


func say_text(text: String, seconds: float = 2.4, matters: bool = false) -> void:
	_say(text, seconds, matters)


## What is in front of the hero: with the key when it works, or "soon". Empty takes it off.
func show_near(place: StringName, is_ready: bool) -> void:
	_near_name = place
	_near_ready = is_ready
	_write_near()


## A lesson of the first map, that stays until it is done. Each hint: what is written on the button, the text, and if it was done.
func show_lesson(title: StringName, hints: Array[Array], about: StringName, is_new: bool) -> void:
	for child: Node in _lesson.get_children():
		_lesson.remove_child(child)
		child.queue_free()
	_lesson.hide()
	if hints.is_empty():
		return
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override(&"separation", 8)
	_lesson.add_child(lines)
	if title != &"":
		var head: Label = GameScreen.make_label(title, &"CapLabel")
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(head)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 30)
	lines.add_child(row)
	for hint: Array in hints:
		var part: Control = KeyHints.make_hint(hint[0], hint[1]) if hint[0] != "" else GameScreen.make_label(hint[1], &"HudLabel")
		if hint[2]:
			part.modulate = LEARNED
		row.add_child(part)
	if about != &"":
		var text: Label = GameScreen.make_label(about, &"HudLabel")
		text.add_theme_font_size_override(&"font_size", 20)
		text.modulate = Color(1.0, 1.0, 1.0, 0.82)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lines.add_child(text)
	_lesson.show()
	_lesson.reset_size()
	if is_new:
		_lesson.modulate.a = 0.0
		create_tween().tween_property(_lesson, ^"modulate:a", 1.0, 0.35)


## A better item is waiting on the card for the key.
func has_card() -> bool:
	return _card.item != null


func _write_near() -> void:
	for child: Node in _near.get_children():
		_near.remove_child(child)
		child.queue_free()
	_near.visible = _near_name != &""
	if _near_name == &"":
		return
	if _near_ready:
		_near.add_child(KeyHints.make_hint(Settings.prompt(&"interact"), _near_name))
	else:
		var label: Label = GameScreen.make_label("%s  ·  %s" % [tr(_near_name), tr(&"SQUARE_SOON")], &"HudLabel")
		_near.add_child(label)
	# only now: with the same text as before the panel would not hear that it has to grow again
	_near.reset_size()


## The portrait, what is worn and the drawings of the abilities follow the class.
func _show_skill() -> void:
	_console.portrait = HudArt.portrait(Session.hero)
	_show_held()
	for i: int in _skills.size():
		_skills[i].visible = i < Session.hero.skills().size()
		_skills[i].modulate.a = 0.3 if _is_calm else 1.0
		if i < Session.hero.skills().size():
			_skills[i].icon = HudArt.skill(Session.hero, i)


## The weapon to the right and the amulet to the left. The button only shows when there is another one to change to.
func _show_held() -> void:
	var now: Array[ItemInstance] = [Session.inventory.equipped[ItemData.Slot.WEAPON], Session.inventory.equipped[ItemData.Slot.AMULET]]
	for i: int in 2:
		if not _held.is_empty() and now[i] != null and now[i] != _held[i]:
			_item_name.text = tr(now[i].name_key())
			_item_time = NAME_SECONDS
	_held = now
	_weapon.item = now[0]
	_amulet.item = now[1]
	_weapon.shows_key = not Session.inventory.belt_of(ItemData.Slot.WEAPON).is_empty()
	_amulet.shows_key = not Session.inventory.belt_of(ItemData.Slot.AMULET).is_empty()


## The controller: the four abilities as the buttons of the front, above the cross. The keyboard: all four in a row.
func _lay_cross() -> void:
	var pad: bool = Settings.using_controller
	_hold.visible = pad
	_hold.text = Settings.prompt(&"use_skill")
	for i: int in _skills.size():
		_skills[i].action = HeroInput.PAD_SKILLS[Player.SKILLS[i]] if pad else Player.SKILLS[i]
		_skills[i].letters = 22 if pad else 0
		_skills[i].position = FRONT[i] if pad else Vector2(i * (ROW.x + 9.0), 64.0)
		_skills[i].size = ROW
		_skills[i].queue_redraw()
	for i: int in _flasks.size():
		var turn: int = posmod(i - maxi(_top_flask, 0), _flasks.size())
		var small: Vector2 = Vector2((212.0 if pad else 318.0) + (turn - 1) * (SMALL.x + 7.0), 222.0)
		_flasks[i].icon = HudArt.flask(i)
		_flasks[i].shows_key = turn == 0
		_flasks[i].position = Vector2(104.0, 160.0) if turn == 0 else small
		_flasks[i].size = SIDE if turn == 0 else SMALL
	_amulet.position = Vector2(0.0, 98.0 if pad else 160.0)
	_weapon.position = Vector2(208.0, 98.0 if pad else 160.0)
	_action_name.position.y = -94.0 if pad else 28.0


func equip_card() -> void:
	if _card.item == null:
		return
	var item: ItemInstance = _card.item
	_card.clear()
	Session.equip(item)
	_arena.effects.play(&"equip")
	_show_notice(tr(&"EQUIPPED"), Color(0.5, 1.0, 0.55))


func _show_health(health: int, max_health: int) -> void:
	_health_bar.part = float(health) / max_health


func _on_wave_started(wave: int) -> void:
	if not Arena.is_boss_wave(wave):
		_say(tr(&"WAVE") % wave)


func _on_boss_came(king: King) -> void:
	show_boss(king, king.title)


func show_boss(boss: Enemy, title: StringName) -> void:
	_king = boss
	Grade.watch(boss)
	_boss_name.text = title
	boss.health.changed.connect(_show_boss_health)
	_show_boss_health(boss.health.health, boss.health.max_health)
	_boss_breach.follow(boss.breach)
	if title != &"":
		_say(tr(title), 2.8)


func _on_enemy_spoke(voice: String, line: StringName) -> void:
	_speech.text = "[center][color=#ffd966]%s:[/color] %s[/center]" % [tr(VOICES[voice]), tr(line)]
	_speech_time = SPEECH_SECONDS


func _show_boss_health(health: int, max_health: int) -> void:
	_boss_bar.part = float(health) / max_health


func _show_xp() -> void:
	var need: int = Formulas.xp_to_next(Session.level)
	_xp_bar.is_full = Session.level >= Formulas.MAX_LEVEL
	_xp_bar.next_level = mini(Session.level + 1, Formulas.MAX_LEVEL)
	_xp_bar.part = float(Session.xp) / need
	_xp_left.text = tr(&"XP_TOP") if _xp_bar.is_full else tr(&"XP_LEFT") % [thousands(need - Session.xp), Session.level + 1]
	var points: int = Session.build.left(Session.level)
	if points > 0:
		_xp_left.text = "%s   ·   %s" % [_xp_left.text, tr(&"XP_POINTS") % points if points > 1 else tr(&"XP_POINT")]
	_console.level = Session.level


## The bar fills when the light reaches the hero.
func _on_xp_gained(amount: int) -> void:
	var late: float = XpWisps.FIRST_SECONDS if Settings.shows_effects else 0.0
	_xp_bar.gather(float(amount) / Formulas.xp_to_next(Session.level), late, 0.35)
	_xp_sum = _xp_sum + amount if _xp_time > 0.0 else amount
	_xp_gain.text = "+%d XP" % _xp_sum
	# Already on the screen: it only adds up.
	_xp_time = GAIN_SECONDS + late if _xp_time <= 0.0 else maxf(_xp_time, GAIN_SECONDS)


func _show_gold() -> void:
	_gold.text = thousands(Session.gold)
	if _gold_shown >= 0 and Session.gold > _gold_shown:
		_shine_gold()
	_gold_shown = Session.gold
	var wide: float = _gold.get_theme_font(&"font").get_string_size(_gold.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _gold.get_theme_font_size(&"font_size")).x
	_coin.offset_right = _gold.offset_right - wide - 8.0
	_coin.offset_left = _coin.offset_right - 24.0


func _shine_gold() -> void:
	if _gold_tween != null:
		_gold_tween.kill()
	_gold.modulate = Color(1.9, 1.6, 0.9)
	_coin.pivot_offset = _coin.size / 2.0
	_coin.scale = Vector2.ONE * (1.0 if Settings.reduced_motion else 1.35)
	_gold_tween = create_tween().set_parallel()
	_gold_tween.tween_property(_gold, ^"modulate", Color.WHITE, 0.35)
	_gold_tween.tween_property(_coin, ^"scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## 1272 becomes 1.272.
static func thousands(value: int) -> String:
	var digits: String = str(value)
	for at: int in range(digits.length() - 3, 0, -3):
		digits = digits.insert(at, ".")
	return digits


func _on_item_found(item: ItemInstance, gain: int) -> void:
	# A weaker find does not hide a better one still on the card.
	if _card.item != null and Session.inventory.gain(_card.item) > gain:
		return
	_card.show_item(item, gain)


func _drop_stale_card() -> void:
	if _card.item != null and not Session.inventory.bag.has(_card.item):
		_card.clear()


func _on_item_recycled(gold: int) -> void:
	_show_notice(tr(&"RECYCLED") % gold, Color(1.0, 0.85, 0.4))


func _on_skin_learned(skin: GearSkin) -> void:
	_show_notice(tr(&"SKIN_LEARNED") % tr(skin.name_key()), Color(0.86, 0.8, 1.0))


## What the level gave, in numbers.
func _on_leveled_up(level: int) -> void:
	_xp_bar.rise()
	_show_notice(tr(&"LEVEL_GAVE") % [level, roundi(Formulas.attack(level, 0, 0) - Formulas.attack(level - 1, 0, 0)),
			Formulas.max_health(level, 0, 0) - Formulas.max_health(level - 1, 0, 0)], XP_LIGHT, 4.0, true)


## Under the coins and the items that come.
func say_notice(text: String, matters: bool = false) -> void:
	_show_notice(text, Color(0.95, 0.80, 0.45), 3.0 if matters else 2.0, matters)


func _show_notice(text: String, color: Color, seconds: float = 2.0, matters: bool = false) -> void:
	_notices.say(text, color, seconds, matters)


func _write_notice(text: String, color: Color) -> void:
	_notice.text = text
	_notice.modulate = color


func _say(text: String, seconds: float = 1.8, matters: bool = false) -> void:
	_messages.say(text, Color.WHITE, seconds, matters)


func _write_message(text: String, _color: Color) -> void:
	_message.text = text
	# a long one is written smaller, and never cut
	var wide: float = _message.get_theme_font(&"font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, MESSAGE_SIZE).x
	_message.add_theme_font_size_override(&"font_size", floori(MESSAGE_SIZE * minf(1.0, _message.size.x * 0.94 / maxf(wide, 1.0))))


## One line of the screen. What matters is read before another takes its place: the others wait behind it, and a common one gives its turn to the next.
class Line:
	const HOLD: float = 2.4

	var _write: Callable
	var _left: float = 0.0
	var _hold: float = 0.0
	var _waiting: Array[Dictionary] = []

	func _init(write: Callable) -> void:
		_write = write

	func say(text: String, color: Color, seconds: float, matters: bool) -> void:
		if not _waiting.is_empty() and not _waiting[-1]["matters"]:
			_waiting.pop_back()
		_waiting.append({"text": text, "color": color, "seconds": seconds, "matters": matters})
		if _hold <= 0.0 and _waiting.size() == 1:
			_next()

	## How much of the line is seen.
	func tick(delta: float) -> float:
		_left -= delta
		_hold -= delta
		if _hold <= 0.0 and not _waiting.is_empty():
			_next()
		return clampf(_left * 2.0, 0.0, 1.0)

	func _next() -> void:
		var line: Dictionary = _waiting.pop_front()
		_left = line["seconds"]
		_hold = minf(_left, HOLD) if line["matters"] else 0.0
		_write.call(line["text"], line["color"])
