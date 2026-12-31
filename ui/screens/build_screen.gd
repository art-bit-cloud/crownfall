class_name BuildScreen
extends GameScreen
## Beside the fire: four paths, and the points of the levels to put in them.

signal changed

var _left: Label = make_label("", &"BodyLabel")
var _columns: Array[BuildColumn] = []
var _undo: MenuOption


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.012, 0.015, 0.022, 0.80)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override(&"separation", 16)
	add_child(box)
	var title: Label = make_label(&"BUILD_TITLE", &"HeadingLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_left.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(_left)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 18)
	box.add_child(row)
	for path: int in Build.KEYS.size():
		var column: BuildColumn = BuildColumn.new(path)
		column.pressed.connect(_add.bind(path))
		_columns.append(column)
		row.add_child(column)
	_undo = make_option(&"", _take_back)
	_undo.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_undo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_undo.add_theme_font_size_override(&"font_size", 24)
	box.add_child(_undo)


func opened() -> void:
	_show_all()


func first_focus() -> Control:
	return _columns[0]


func hints() -> Array[Array]:
	return [[&"ui_accept", &"BUILD_ADD"], [&"ui_cancel", &"HINT_BACK"]]


func _show_all() -> void:
	var left: int = Session.build.left(Session.level)
	_left.text = tr(&"BUILD_LEFT") % left if left != 1 else tr(&"BUILD_LEFT_ONE")
	for column: BuildColumn in _columns:
		column.queue_redraw()
	_undo.text = tr(&"BUILD_UNDO") % Hud.thousands(Session.undo_price())
	_undo.modulate.a = 1.0 if Session.build.spent() > 0 and Session.gold >= Session.undo_price() else 0.45


func _add(path: int) -> void:
	_tell(Session.spend_point(path))


func _take_back() -> void:
	_tell(Session.take_points_back())


func _tell(is_done: bool) -> void:
	if stack != null and stack.effects != null:
		stack.effects.play(&"ui_confirm" if is_done else &"ui_denied")
	if is_done:
		changed.emit()
	_show_all()
