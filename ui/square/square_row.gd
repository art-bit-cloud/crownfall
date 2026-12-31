class_name SquareRow
extends MenuOption
## One thing to do at the shops of the square: its name, a line about it, and on the right what it costs or gives.

const TALL: float = 84.0
const QUIET: Color = Color(1.0, 1.0, 1.0, 0.45)

var _title: Label = GameScreen.make_label("", &"BodyLabel")
var _about: Label = GameScreen.make_label("", &"MutedLabel")
var _side: Label = GameScreen.make_label("", &"ValueLabel")


func _init() -> void:
	super()
	custom_minimum_size.y = TALL
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 24.0
	row.offset_right = -14.0
	row.add_theme_constant_override(&"separation", 24)
	add_child(row)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", 0)
	words.add_child(_title)
	words.add_child(_about)
	row.add_child(words)
	row.add_child(_side)
	_side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for part: Control in [row, words, _title, _about, _side] as Array[Control]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE


## can: pressing it does something now. in_course: not yet, but nothing is missing either, so only the right side is quiet.
func tell(title: String, about: String, side: String, can: bool, in_course: bool = false) -> void:
	_title.text = title
	_about.text = about
	_about.visible = about != ""
	_side.text = side
	_title.modulate = Color.WHITE if can or in_course else QUIET
	_side.modulate = Color.WHITE if can else QUIET
