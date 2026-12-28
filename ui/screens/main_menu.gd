class_name MainMenu
extends GameScreen
## The first screen, over the throne hall. Continue only works with a valid save.

signal continued
signal new_game
signal class_wanted
signal body_wanted
signal quit_wanted

var confirm: ConfirmScreen

var _seal: LevelSeal = LevelSeal.new()
var _class: Label = make_label(&"CLASS_WARRIOR", &"CapLabel")
var _where: Label = make_label("", &"HeadingLabel")
var _continue: MenuOption
var _new: MenuOption
var _change: MenuOption
var _body: MenuOption


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade_left())
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 116
	box.offset_right = 700
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	var title: Label = make_label(&"GAME_NAME", &"TitleLabel")
	title.uppercase = true
	title.add_theme_font_size_override(&"font_size", 84)
	box.add_child(title)
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = 28.0
	box.add_child(gap)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_child(_seal)
	var names: VBoxContainer = VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	_class.uppercase = true
	names.add_child(_class)
	names.add_child(_where)
	row.add_child(names)
	box.add_child(row)
	box.add_child(HSeparator.new())
	_continue = make_option(&"CONTINUE", continued.emit)
	_new = make_option(&"NEW_GAME", new_game.emit)
	box.add_child(_continue)
	box.add_child(_new)
	_change = make_option(&"CLASS_CHANGE", class_wanted.emit)
	box.add_child(_change)
	_body = make_option(&"BODY_CHANGE", body_wanted.emit)
	box.add_child(_body)
	box.add_child(VolumeOption.new())
	box.add_child(make_option(&"QUIT_SHORT", _ask_to_quit))


func opened() -> void:
	var has_save: bool = Session.has_save()
	_continue.disabled = not has_save
	_continue.focus_mode = Control.FOCUS_ALL if has_save else Control.FOCUS_NONE
	_change.visible = has_save
	_body.visible = has_save and Session.hero.has_body_choice and BodyLook.is_choice_open
	_class.text = Session.hero.name_key if Session.hero_name == "" else "%s  ·  %s" % [Session.hero_name, tr(Session.hero.name_key)]
	_seal.level = Session.level
	_seal.visible = has_save
	_class.visible = has_save
	_where.text = tr(&"MENU_WHERE") % [tr(&"WORLD_KINGDOM"), Session.danger] if has_save else tr(&"MENU_NO_SAVE")


func returned() -> void:
	opened()


func first_focus() -> Control:
	return _new if _continue.disabled else _continue


func hints() -> Array[Array]:
	return [[&"ui_accept", &"HINT_SELECT"]]


func go_back() -> void:
	_ask_to_quit()


func _ask_to_quit() -> void:
	stack.open(confirm.ask(&"QUIT_TITLE", tr(&"QUIT_BODY_MENU"), &"QUIT_SHORT", quit_wanted.emit))
