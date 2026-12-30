class_name FallenPanel
extends VBoxContainer
## Over the bar of the hero while he is on the ground: what he waits for, and how much is left.

const WIDTH: float = 260.0

var _text: Label = GameScreen.make_label("", &"HudLabel")
var _bar: HudBar = HudBar.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 8)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -190.0
	offset_top = -250.0
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_text)
	_bar.color = Color(0.78, 0.52, 0.24)
	_bar.custom_minimum_size = Vector2(WIDTH, 10.0)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_bar)
	hide()


func show_wait(is_on: bool, part: float) -> void:
	visible = is_on
	_bar.part = part
	_bar.modulate.a = 1.0 if part > 0.0 else 0.35
	_text.text = tr(&"NET_STANDING_UP" if part > 0.0 else &"NET_WAIT_HELP")
