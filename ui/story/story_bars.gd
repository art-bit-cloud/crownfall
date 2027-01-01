class_name StoryBars
extends Control
## What is written over a scene that is watched: black, the two bars, the title, and the circle that fills while the key of skipping is held.

const SKIP: StringName = &"skip_story"
const BAR: float = 0.105
const LIGHT: Color = Color(0.93, 0.90, 0.84)
const GOLD: Color = Color(0.86, 0.72, 0.47)

## 0 shows the picture, 1 is black.
var black: float = 0.0
var bars: float = 0.0
var title_shown: float = 0.0
## Seconds since the title came: it grows very slowly.
var title_age: float = 0.0
var hint_shown: float = 0.0
var hold: float = 0.0

var _black: ColorRect = _rect()
var _top: ColorRect = _rect()
var _low: ColorRect = _rect()
var _title: Label = GameScreen.make_label("", &"TitleLabel")
var _line: Label = GameScreen.make_label("", &"HudHeading")
var _hint: HBoxContainer = HBoxContainer.new()
var _ring: Ring = Ring.new()


## How much of the hold is done.
class Ring:
	extends Control
	var part: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(38, 38)

	func _draw() -> void:
		var middle: Vector2 = size * 0.5
		draw_arc(middle, 15.0, 0.0, TAU, 40, Color(LIGHT, 0.25), 3.0, true)
		if part > 0.0:
			draw_arc(middle, 15.0, -PI * 0.5, -PI * 0.5 + TAU * part, 40, GOLD, 4.0, true)


## Holding Space, or A on the controller, skips.
static func add_action() -> void:
	if InputMap.has_action(SKIP):
		return
	InputMap.add_action(SKIP)
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.device = -1
	InputMap.action_add_event(SKIP, key)
	var button: InputEventJoypadButton = InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	button.device = -1
	InputMap.action_add_event(SKIP, button)


func _ready() -> void:
	add_action()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	add_child(_black)
	add_child(_top)
	add_child(_low)
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 112)
	_title.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	_title.add_theme_constant_override(&"shadow_offset_x", 0)
	_title.add_theme_constant_override(&"shadow_offset_y", 2)
	_title.add_theme_constant_override(&"shadow_outline_size", 12)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_title)
	_line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_theme_font_size_override(&"font_size", 40)
	add_child(_line)
	# low, so that neither the face nor the blade is behind it
	write(tr(&"GAME_NAME"), "")
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = -48
	_hint.offset_bottom = -30
	_hint.add_theme_constant_override(&"separation", 14)
	add_child(_hint)
	Settings.device_changed.connect(_write_keys)
	_write_keys()
	_process(0.0)


## The name of the game, or of the place that the scene shows, and a line under it.
## high: in the sky, for a scene that has the land below.
func write(title: String, line: String, high: bool = false) -> void:
	_title.anchor_top = 0.16 if high else 0.56
	_title.anchor_bottom = 0.44 if high else 0.90
	_line.anchor_top = 0.41 if high else 0.80
	_line.anchor_bottom = 0.49 if high else 0.88
	_title.text = "  ".join(title.to_upper().split(""))
	_line.text = line


func _process(_delta: float) -> void:
	_black.modulate.a = black
	_black.visible = black > 0.0
	var tall: float = size.y * BAR * bars
	_top.offset_bottom = tall
	_low.offset_top = -tall
	_title.modulate.a = title_shown
	_title.visible = title_shown > 0.0
	_line.modulate.a = title_shown
	_line.visible = title_shown > 0.0
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2.ONE * (0.965 + title_age * 0.012)
	_hint.modulate.a = maxf(hint_shown, 1.0 if hold > 0.0 else 0.0)
	if _ring.part != hold:
		_ring.part = hold
		_ring.queue_redraw()


func _write_keys() -> void:
	for child: Node in _hint.get_children():
		_hint.remove_child(child)
		if child != _ring:
			child.queue_free()
	_hint.add_child(KeyHints.make_hint(Settings.prompt(SKIP), &"STORY_SKIP"))
	_hint.add_child(_ring)


static func _rect() -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.color = Color.BLACK
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
