class_name PauseMenu
extends GameScreen
## The fight stops behind it. Every other screen of a match opens from here.

signal resumed
signal menu_wanted

var confirm: ConfirmScreen
var inventory: GameScreen
var arena: Arena
## Name of the place without packs where the hero is. Empty in the hunt.
var calm_place: StringName = &""

var _where: Label = make_label("", &"CapLabel")
var _keys: Label = make_label("", &"HudLabel")
var _continue: MenuOption
var _quality: MenuOption
var _graphics: MenuOption
var _mist: MenuOption
var _shake: MenuOption
var _rumble: MenuOption


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.045, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	add_child(_shade_left())
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 102
	box.offset_right = 714
	# the last one stays above the line of the buttons
	box.offset_bottom = -44
	box.add_theme_constant_override(&"separation", 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	_where.uppercase = true
	_keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_keys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys.offset_right = -60
	_keys.offset_bottom = -60
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_keys)
	Settings.device_changed.connect(_write_keys)
	_quality = make_option(&"OPTION_EFFECTS", _change_quality)
	_graphics = make_option(&"OPTION_GRAPHICS", _change_graphics)
	_mist = make_option(&"OPTION_MIST", _change_mist)
	_shake = make_option(&"OPTION_SHAKE", _change_shake)
	_rumble = make_option(&"OPTION_RUMBLE", _change_rumble)
	_continue = make_option(&"CONTINUE", resumed.emit)
	for node: Control in [_where, make_label(&"PAUSED", &"TitleLabel"), HSeparator.new(), _continue,
			make_option(&"INVENTORY", func() -> void: stack.open(inventory)),
			_graphics, _quality, _mist, _shake, _rumble, VolumeOption.new(),
			make_option(&"QUIT_TO_MENU", _ask_to_leave)] as Array[Control]:
		box.add_child(node)


func opened() -> void:
	_where.text = tr(&"PAUSE_WHERE") % [arena.wave, Session.level] if calm_place == &"" else tr(&"PAUSE_CALM") % [tr(calm_place), Session.level]
	_write_options()
	_write_keys()


func _write_keys() -> void:
	_keys.text = Settings.with_prompts(tr(&"HINT_PAD" if Settings.using_controller else &"HINT_KEYS"))


func _write_options() -> void:
	_quality.text = tr(&"OPTION_EFFECTS") % tr(StringName("QUALITY_%d" % Settings.effects_quality))
	_graphics.text = tr(&"OPTION_GRAPHICS") % tr(StringName("QUALITY_%d" % Settings.graphics_quality))
	_mist.text = tr(&"OPTION_MIST") % roundi(Settings.mist * 100.0)
	_shake.text = tr(&"OPTION_SHAKE") % roundi(Settings.shake * 100.0)
	_rumble.text = tr(&"OPTION_RUMBLE") % roundi(Settings.rumble * 100.0)


func _change_quality() -> void:
	Settings.effects_quality = (Settings.effects_quality + 1) % 4
	Settings.save()
	_write_options()


func _change_graphics() -> void:
	Settings.graphics_quality = (Settings.graphics_quality + 1) % 4
	Settings.graphics_changed.emit()
	Settings.save()
	_write_options()


func _change_mist() -> void:
	Settings.mist = 0.5 if Settings.mist > 0.75 else (0.0 if Settings.mist > 0.25 else 1.0)
	Settings.graphics_changed.emit()
	Settings.save()
	_write_options()


func _change_shake() -> void:
	Settings.shake = fmod(Settings.shake + 0.5, 1.5)
	Settings.save()
	_write_options()


## It vibrates at once, to be felt.
func _change_rumble() -> void:
	Settings.rumble = fmod(Settings.rumble + 0.5, 1.5)
	Rumble.play(Rumble.Kind.HEAVY)
	Settings.save()
	_write_options()


func first_focus() -> Control:
	return _continue


func _ask_to_leave() -> void:
	stack.open(confirm.ask(&"LEAVE_TITLE", tr(&"LEAVE_BODY"), &"QUIT_TO_MENU", menu_wanted.emit))
