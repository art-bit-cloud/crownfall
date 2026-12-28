class_name NameScreen
extends GameScreen
## The name of a new hero. It starts filled, so that a controller only has to confirm.

const LONGEST: int = 16

var _edit: LineEdit = LineEdit.new()
var _go: MenuOption
var _action: Callable


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade_left())
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 116
	box.offset_right = 760
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	box.add_child(make_label(&"NAME_TITLE", &"TitleLabel"))
	box.add_child(HSeparator.new())
	_edit.max_length = LONGEST
	_edit.custom_minimum_size.y = 64
	_edit.add_theme_font_size_override(&"font_size", 34)
	_edit.context_menu_enabled = false
	_edit.select_all_on_focus = true
	_edit.text_submitted.connect(func(_text: String) -> void: _finish())
	box.add_child(_edit)
	box.add_child(make_label(&"NAME_ABOUT", &"BodyLabel"))
	_go = make_option(&"NAME_YES", _finish)
	box.add_child(_go)
	box.add_child(make_option(&"HINT_BACK", func() -> void: stack.back()))


## The action gets the name.
func ask(action: Callable) -> NameScreen:
	_action = action
	return self


func opened() -> void:
	_edit.text = tr(&"NAME_DEFAULT")


func first_focus() -> Control:
	return _go if Settings.using_controller else _edit


func _finish() -> void:
	_action.call(clean(_edit.text))


## One line, without spaces around it, and never empty.
static func clean(text: String) -> String:
	var out: String = ""
	for letter: String in text.strip_edges():
		if letter.unicode_at(0) >= 32:
			out += letter
	out = out.left(LONGEST).strip_edges()
	return out if out != "" else TranslationServer.translate(&"NAME_DEFAULT")
