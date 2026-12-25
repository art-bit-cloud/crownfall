class_name ConfirmScreen
extends GameScreen
## One question, two answers. The safe one starts with the focus.

var _title: Label = make_label("", &"HeadingLabel")
var _body: Label = make_label("", &"BodyLabel")
var _yes: MenuOption
var _no: MenuOption
var _action: Callable


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.025, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	panel.add_child(box)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_no = make_option(&"CANCEL", func() -> void: stack.back())
	_yes = make_option(&"", _on_yes)
	for node: Control in [_title, _body, HSeparator.new(), _no, _yes] as Array[Control]:
		box.add_child(node)


func ask(title: StringName, body: String, yes: StringName, action: Callable) -> ConfirmScreen:
	_title.text = title
	_body.text = body
	_yes.text = yes
	_action = action
	return self


func first_focus() -> Control:
	return _no


func is_overlay() -> bool:
	return true


func _on_yes() -> void:
	stack.back()
	_action.call()
