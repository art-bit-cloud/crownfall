class_name SquareScreen
extends GameScreen
## What the forge, the merchant and the board have in common: a low dark panel over the square, the gold of the hero, and one row for each thing.

const WIDE: float = 880.0

var effects: Effects
var rows: Array[SquareRow] = []

var _title: Label = make_label("", &"HeadingLabel")
var _gold: Label = make_label("", &"ValueLabel")
var _about: Label = make_label("", &"MutedLabel")
var _lines: VBoxContainer = VBoxContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.025, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = WIDE
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	panel.add_child(box)
	var head: HBoxContainer = HBoxContainer.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(_gold)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for node: Control in [head, _about, HSeparator.new(), _lines] as Array[Control]:
		box.add_child(node)
	for i: int in _count():
		var row: SquareRow = SquareRow.new()
		row.pressed.connect(_press.bind(i))
		_lines.add_child(row)
		rows.append(row)
	_title.text = _name()
	_write()


func opened() -> void:
	_write()


func first_focus() -> Control:
	return rows[0]


func is_overlay() -> bool:
	return true


func _press(index: int) -> void:
	effects.play(_do(index))
	_write()


func _write() -> void:
	_gold.text = tr(&"GOLD_YOURS") % Hud.thousands(Session.gold)
	_fill()


func _name() -> StringName:
	return &""


func _count() -> int:
	return 1


## Does what the row says. The sound of it comes back.
func _do(_index: int) -> StringName:
	return &"ui_denied"


func _fill() -> void:
	pass
