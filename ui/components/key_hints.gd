class_name KeyHints
extends HBoxContainer
## The buttons that work on this screen, with the names of the device in use.

var _hints: Array[Array] = []


func _init() -> void:
	add_theme_constant_override(&"separation", 34)


func _ready() -> void:
	Settings.device_changed.connect(_refresh)


## Each hint is an action and the key of its text.
func show_hints(hints: Array[Array]) -> void:
	_hints = hints
	_refresh()


func _refresh() -> void:
	for child: Node in get_children():
		child.queue_free()
	for hint: Array in _hints:
		add_child(make_hint(Settings.prompt(hint[0]), hint[1]))


static func make_hint(button: String, text: StringName) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.add_child(make_key(button))
	var label: Label = Label.new()
	label.theme_type_variation = &"HudLabel"
	label.text = text
	row.add_child(label)
	return row


static func make_key(button: String) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	box.theme_type_variation = &"KeyPanel"
	box.custom_minimum_size = Vector2(40, 0)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label: Label = Label.new()
	label.text = button
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 19)
	label.add_theme_color_override(&"font_color", Color("f4e1bb"))
	box.add_child(label)
	return box
