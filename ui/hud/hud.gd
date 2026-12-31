class_name Hud
extends Control

const NAME_SECONDS: float = 2.0
const GAIN_SECONDS: float = 1.6
const XP_LIGHT: Color = Color(1.0, 0.93, 0.70)
const SPEECH_SECONDS: float = 3.6
const LEARNED: Color = Color(0.55, 1.0, 0.6, 0.75)
const VOICES: Dictionary[String, StringName] = {"KING": &"BOSS_NAME", "OVERSEER": &"OVERSEER_NAME"}

var _player: Player
var _arena: Arena
var _notice_time: float = 0.0
var _message_time: float = 0.0
var _king: King
var _speech_time: float = 0.0
var _name_time: float = 0.0
var _shown_skill: int = 0
## What came in the last moment, added up beside the bar.
var _xp_gain: Label = Label.new()
var _xp_sum: int = 0
var _xp_time: float = 0.0
var _gold_shown: int = -1
var _gold_tween: Tween
## Without fights: only the hero, the gold and what is near.
var _is_calm: bool = false
var _near: PanelContainer = PanelContainer.new()
var _lesson: PanelContainer = PanelContainer.new()
var _near_name: StringName = &""
var _near_ready: bool = false
## Beside the health bar of the boss, and under the one of the hero.
var _boss_breach: BreachIcon = BreachIcon.new()
var _buffs: BuffRow = BuffRow.new()

@onready var _health_bar: HudBar = %HealthBar
@onready var _health_text: Label = %HealthText
@onready var _potion: CooldownIcon = %Potion
@onready var _skills: Array[CooldownIcon] = [%Spin, %Skill2, %Skill3, %Skill4]
@onready var _dodge: CooldownIcon = %Dodge
@onready var _xp_bar: HudBar = %XpBar
@onready var _level: Label = %Level
@onready var _gold: Label = %Gold
@onready var _objective: Label = %Objective
@onready var _coin: TextureRect = %Coin
@onready var _action_name: Label = %ActionName
@onready var _message: Label = %Message
@onready var _speech: RichTextLabel = %Speech
@onready var _notice: Label = %Notice
@onready var _boss_bar: HudBar = %BossBar
@onready var _boss_name: Label = $BossBar/BossName
@onready var _card: ItemCard = %ItemCard


func setup(player: Player, arena: Arena) -> void:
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
	_lesson.offset_top = -170
	_lesson.offset_bottom = -170
	_lesson.add_theme_stylebox_override(&"panel", plate)
	_lesson.hide()
	add_child(_lesson)
	_buffs.position = Vector2(114.0, 118.0)
	add_child(_buffs)
	_buffs.follow(player.status)
	_boss_breach.position = Vector2(854.0, -24.0)
	_boss_breach.size = Vector2(62.0, 62.0)
	_boss_bar.add_child(_boss_breach)
	_xp_bar.gift_color = XP_LIGHT
	_xp_gain.theme_type_variation = &"HudHeading"
	_xp_gain.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_xp_gain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp_gain.add_theme_font_size_override(&"font_size", 26)
	_xp_gain.add_theme_color_override(&"font_color", XP_LIGHT)
	_xp_gain.position = Vector2(550.0, 80.0)
	_xp_gain.modulate.a = 0.0
	add_child(_xp_gain)
	Settings.device_changed.connect(_write_near)
	player.health.changed.connect(_show_health)
	_show_health(player.health.health, player.health.max_health)
	player.status.received.connect(func(buff: BuffData, from: StatusComponent, heals: int) -> void:
		if buff.kind == BuffData.Kind.MEND and heals > 0:
			_health_bar.fill(float(heals) / player.health.max_health, 0.3, buff.look.birth_seconds))
	arena.wave_started.connect(_on_wave_started)
	arena.boss_came.connect(_on_boss_came)
	arena.enemy_spoke.connect(_on_enemy_spoke)
	arena.wave_cleared.connect(func(wave: int) -> void: _say(tr(&"BOSS_CLEARED" if Arena.is_boss_wave(wave) else &"WAVE_CLEARED"), 2.4))
	arena.player_fell.connect(func() -> void: _say(tr(&"FELL"), 2.4))
	arena.place_changed.connect(func(place: StringName, _ambience: StringName) -> void: _say(tr(place), 2.4))
	Session.xp_changed.connect(_show_xp)
	Session.xp_gained.connect(_on_xp_gained)
	Session.gold_changed.connect(_show_gold)
	Session.item_found.connect(_on_item_found)
	Session.item_recycled.connect(_on_item_recycled)
	Session.stats_changed.connect(_drop_stale_card)
	Session.stats_changed.connect(_show_skill)
	_show_skill()
	_show_xp()
	_show_gold()


func _process(delta: float) -> void:
	if _player == null:
		return
	_potion.set_cooldown(_player.potion_ticks, Player.POTION_COOLDOWN)
	_potion.count = Session.spare_potions
	# The potion keeps the name on the screen. The skill borrows it when used.
	var skills: Array[AttackData] = _player.hero.skills()
	for i: int in skills.size():
		_skills[i].set_cooldown(_player.skill_ticks[i], skills[i].cooldown_ticks)
		if _player.skill_ticks[i] > skills[i].cooldown_ticks - 10:
			_name_time = NAME_SECONDS
			_shown_skill = i
	_name_time -= delta
	_action_name.text = tr(Session.hero.key_of(mini(_shown_skill, skills.size() - 1)) if _name_time > 0.0 else &"POTION_NAME")
	_health_bar.shield = _player.status.shield_part()
	_dodge.set_cooldown(_player.get_dodge_cooldown(), Player.DODGE_COOLDOWN)
	_objective.text = _arena.objective()
	_boss_bar.visible = is_instance_valid(_king) and _king.is_alive()
	_notice_time -= delta
	_notice.modulate.a = clampf(_notice_time * 2.0, 0.0, 1.0)
	_xp_time -= delta
	_xp_gain.modulate.a = clampf(_xp_time * 3.0, 0.0, 1.0) if _xp_time < GAIN_SECONDS else 0.0
	_speech_time -= delta
	_speech.modulate.a = clampf(_speech_time * 2.0, 0.0, 1.0)
	_message_time -= delta
	_message.modulate.a = clampf(_message_time * 2.0, 0.0, 1.0)


## In the square there is nothing to fight, so the abilities and the objective go away. In the open field only the objective does.
func set_calm(calm: bool, has_objective: bool = not calm) -> void:
	_is_calm = calm
	for part: Control in [_potion, _dodge, _action_name]:
		part.visible = not calm
	_objective.visible = has_objective
	$ObjectiveLine.visible = has_objective
	_king = null
	_speech_time = 0.0
	_show_skill()
	show_near(&"", false)


func say_place(place: StringName) -> void:
	_say(tr(place), 2.4)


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
	_near.reset_size()
	_near.visible = _near_name != &""
	if _near_name == &"":
		return
	if _near_ready:
		_near.add_child(KeyHints.make_hint(Settings.prompt(&"interact"), _near_name))
	else:
		var label: Label = GameScreen.make_label("%s  ·  %s" % [tr(_near_name), tr(&"SQUARE_SOON")], &"HudLabel")
		_near.add_child(label)


func _show_skill() -> void:
	for i: int in _skills.size():
		_skills[i].visible = not _is_calm and i < Session.hero.skills().size()
		if i < Session.hero.skills().size():
			_skills[i].icon = Session.hero.icon_of(i)
	_action_name.offset_left = 268.0 + 106.0 * (Session.hero.skills().size() - 1)
	_action_name.offset_right = _action_name.offset_left + 372.0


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
	_health_text.text = "%d / %d" % [health, max_health]


func _on_wave_started(wave: int) -> void:
	if not Arena.is_boss_wave(wave):
		_say(tr(&"WAVE") % wave)


func _on_boss_came(king: King) -> void:
	_king = king
	king.health.changed.connect(_show_boss_health)
	_show_boss_health(king.health.health, king.health.max_health)
	_boss_breach.follow(king.breach)
	_boss_name.text = king.title
	if king.title != &"":
		_say(tr(king.title), 2.8)


func _on_enemy_spoke(voice: String, line: StringName) -> void:
	_speech.text = "[center][color=#ffd966]%s:[/color] %s[/center]" % [tr(VOICES[voice]), tr(line)]
	_speech_time = SPEECH_SECONDS


func _show_boss_health(health: int, max_health: int) -> void:
	_boss_bar.part = float(health) / max_health


func _show_xp() -> void:
	_xp_bar.part = float(Session.xp) / Formulas.xp_to_next(Session.level)
	_level.text = tr(&"LEVEL_SHORT") % Session.level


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
	_coin.offset_right = _gold.offset_right - wide - 18.0
	_coin.offset_left = _coin.offset_right - 34.0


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


func _show_notice(text: String, color: Color) -> void:
	_notice.text = text
	_notice.modulate = color
	_notice_time = 2.0


func _say(text: String, seconds: float = 1.8) -> void:
	_message.text = text
	_message_time = seconds
