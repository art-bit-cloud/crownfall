class_name PauseMenu
extends GameScreen
## The fight stops behind it. Every other screen of a match opens from here.

signal resumed
signal menu_wanted

var confirm: ConfirmScreen
var inventory: GameScreen
var arena: Arena

var _where: Label = make_label("", &"CapLabel")
var _continue: MenuOption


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
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	_where.uppercase = true
	_continue = make_option(&"CONTINUE", resumed.emit)
	for node: Control in [_where, make_label(&"PAUSED", &"TitleLabel"), HSeparator.new(), _continue,
			make_option(&"INVENTORY", func() -> void: stack.open(inventory)),
			make_option(&"QUIT_TO_MENU", _ask_to_leave)] as Array[Control]:
		box.add_child(node)


func opened() -> void:
	_where.text = tr(&"PAUSE_WHERE") % [arena.wave, Session.level]


func first_focus() -> Control:
	return _continue


func _ask_to_leave() -> void:
	stack.open(confirm.ask(&"LEAVE_TITLE", tr(&"LEAVE_BODY"), &"QUIT_TO_MENU", menu_wanted.emit))
