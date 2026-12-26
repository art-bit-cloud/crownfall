class_name Hud
extends Control

const SPEECH_SECONDS: float = 3.6
const VOICES: Dictionary[String, StringName] = {"KING": &"BOSS_NAME", "OVERSEER": &"OVERSEER_NAME"}

var _player: Player
var _arena: Arena
var _notice_time: float = 0.0
var _message_time: float = 0.0
var _king: King
var _speech_time: float = 0.0

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _health_text: Label = %HealthText
@onready var _potion: CooldownIcon = %Potion
@onready var _spin: CooldownIcon = %Spin
@onready var _dodge: CooldownIcon = %Dodge
@onready var _xp_bar: ProgressBar = %XpBar
@onready var _level: Label = %Level
@onready var _gold: Label = %Gold
@onready var _objective: Label = %Objective
@onready var _hint: Label = %Hint
@onready var _message: Label = %Message
@onready var _speech: RichTextLabel = %Speech
@onready var _notice: Label = %Notice
@onready var _boss_bar: ProgressBar = %BossBar
@onready var _card: ItemCard = %ItemCard


func setup(player: Player, arena: Arena) -> void:
	_player = player
	_arena = arena
	player.health.changed.connect(_show_health)
	_show_health(player.health.health, player.health.max_health)
	arena.wave_started.connect(_on_wave_started)
	arena.boss_came.connect(_on_boss_came)
	arena.enemy_spoke.connect(_on_enemy_spoke)
	arena.wave_cleared.connect(func(wave: int) -> void: _say(tr(&"BOSS_CLEARED" if Arena.is_boss_wave(wave) else &"WAVE_CLEARED"), 2.4))
	arena.player_fell.connect(func() -> void: _say(tr(&"FELL"), 2.4))
	arena.place_changed.connect(func(place: StringName, _ambience: StringName) -> void: _say(tr(place), 2.4))
	Session.xp_changed.connect(_show_xp)
	Session.gold_changed.connect(_show_gold)
	Session.item_found.connect(_on_item_found)
	Session.item_recycled.connect(_on_item_recycled)
	Session.stats_changed.connect(_drop_stale_card)
	Session.stats_changed.connect(_show_skill)
	Settings.device_changed.connect(_show_hint)
	_show_skill()
	_show_xp()
	_show_gold()
	_show_hint()


func _process(delta: float) -> void:
	if _player == null:
		return
	_potion.set_cooldown(_player.potion_ticks, Player.POTION_COOLDOWN)
	_spin.set_cooldown(_player.spin_ticks, _player.hero.skill.cooldown_ticks)
	_dodge.set_cooldown(_player.get_dodge_cooldown(), Player.DODGE_COOLDOWN)
	_objective.text = _arena.objective()
	_boss_bar.visible = is_instance_valid(_king) and _king.is_alive()
	_notice_time -= delta
	_notice.modulate.a = clampf(_notice_time * 2.0, 0.0, 1.0)
	_speech_time -= delta
	_speech.modulate.a = clampf(_speech_time * 2.0, 0.0, 1.0)
	_message_time -= delta
	_message.modulate.a = clampf(_message_time * 2.0, 0.0, 1.0)


func _show_skill() -> void:
	_spin.label = Session.hero.skill_key
	_spin.queue_redraw()


func equip_card() -> void:
	if _card.item == null:
		return
	var item: ItemInstance = _card.item
	_card.clear()
	Session.equip(item)
	_arena.effects.play(&"equip")
	_show_notice(tr(&"EQUIPPED"), Color(0.5, 1.0, 0.55))


func _show_health(health: int, max_health: int) -> void:
	_health_bar.max_value = max_health
	_health_bar.value = health
	_health_text.text = "%d / %d" % [health, max_health]


func _on_wave_started(wave: int) -> void:
	if not Arena.is_boss_wave(wave):
		_say(tr(&"WAVE") % wave)


func _on_boss_came(king: King) -> void:
	_king = king
	king.health.changed.connect(_show_boss_health)
	_show_boss_health(king.health.health, king.health.max_health)
	_say(tr(&"BOSS_NAME"), 2.8)


func _on_enemy_spoke(voice: String, line: StringName) -> void:
	_speech.text = "[center][color=#ffd966]%s:[/color] %s[/center]" % [tr(VOICES[voice]), tr(line)]
	_speech_time = SPEECH_SECONDS


func _show_boss_health(health: int, max_health: int) -> void:
	_boss_bar.max_value = max_health
	_boss_bar.value = health


func _show_xp() -> void:
	_xp_bar.max_value = Formulas.xp_to_next(Session.level)
	_xp_bar.value = Session.xp
	_level.text = tr(&"LEVEL") % Session.level


func _show_gold() -> void:
	_gold.text = tr(&"GOLD") % Session.gold


func _show_hint() -> void:
	_hint.text = tr(&"HINT_PAD" if Settings.using_controller else &"HINT_KEYS")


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
