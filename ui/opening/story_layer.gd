class_name StoryLayer
extends Control
## What is written over the opening and over the talk with the smith: black, the two bars, the subtitles, the name, the title,
## and the circle that fills while the key of skipping is held.

const BAR: float = 0.105
const WHITE: Color = Color(0.93, 0.90, 0.84)
const GOLD: Color = Color(0.86, 0.72, 0.47)

## 0 shows the picture, 1 is black.
var black: float = 0.0
var bars: float = 0.0
var name_shown: float = 0.0
var title_shown: float = 0.0
## Seconds since the title came: it grows very slowly.
var title_age: float = 0.0
var hint_shown: float = 0.0
var hold: float = 0.0

var _black: ColorRect = _rect(Color.BLACK)
var _top: ColorRect = _rect(Color.BLACK)
var _low: ColorRect = _rect(Color.BLACK)
var _speaker: Label = GameScreen.make_label("", &"CapLabel")
var _line: Label = GameScreen.make_label("", &"BodyLabel")
var _names: VBoxContainer = VBoxContainer.new()
var _name: Label = GameScreen.make_label("", &"TitleLabel")
var _title: Label = GameScreen.make_label("", &"TitleLabel")
var _hint: HBoxContainer = HBoxContainer.new()
var _ring: Ring = Ring.new()
var _next: HBoxContainer = HBoxContainer.new()
var _line_wanted: float = 0.0


## How much of the hold is done.
class Ring:
	extends Control
	var part: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(38, 38)

	func _draw() -> void:
		var middle: Vector2 = size * 0.5
		draw_arc(middle, 15.0, 0.0, TAU, 40, Color(0.93, 0.90, 0.84, 0.25), 3.0, true)
		if part > 0.0:
			draw_arc(middle, 15.0, -PI * 0.5, -PI * 0.5 + TAU * part, 40, GOLD, 4.0, true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	add_child(_top)
	add_child(_low)
	add_child(_black)
	_names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_names.anchor_left = 0.075
	_names.anchor_top = 0.62
	_names.anchor_bottom = 0.84
	_names.alignment = BoxContainer.ALIGNMENT_BEGIN
	_names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_name.add_theme_font_size_override(&"font_size", 46)
	_names.add_child(_name)
	var about: Label = GameScreen.make_label(&"OPENING_RETURNED", &"BodyLabel")
	_names.add_child(about)
	for label: Label in [_name, about] as Array[Label]:
		_shade(label)
	add_child(_names)
	_title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title.text = "  ".join(tr(&"GAME_NAME").to_upper().split(""))
	_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title.anchor_bottom = 0.72
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 104)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade(_title)
	add_child(_title)
	var words: VBoxContainer = VBoxContainer.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Inside the safe area at any size of window; more lines go up, never out of the picture.
	words.anchor_top = 0.80
	words.anchor_bottom = 0.975
	words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	words.anchor_left = 0.12
	words.anchor_right = 0.88
	words.alignment = BoxContainer.ALIGNMENT_END
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speaker.uppercase = true
	_speaker.add_theme_color_override(&"font_color", GOLD)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_font_size_override(&"font_size", 28)
	for label: Label in [_speaker, _line] as Array[Label]:
		_shade(label)
		words.add_child(label)
	add_child(words)
	for row: HBoxContainer in [_hint, _next] as Array[HBoxContainer]:
		row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		row.grow_vertical = Control.GROW_DIRECTION_BEGIN
		row.offset_right = -48
		row.offset_bottom = -30
		row.add_theme_constant_override(&"separation", 14)
		add_child(row)
	Settings.device_changed.connect(_write_keys)
	_write_keys()
	_apply(1.0)


func _process(delta: float) -> void:
	_apply(1.0 - exp(-delta * 9.0))


func _apply(share: float) -> void:
	_black.modulate.a = black
	_black.visible = black > 0.0
	var tall: float = size.y * BAR * bars
	_top.offset_bottom = tall
	_low.offset_top = -tall
	_line.modulate.a = lerpf(_line.modulate.a, _line_wanted, share)
	_speaker.modulate.a = _line.modulate.a
	_names.modulate.a = name_shown
	_names.visible = name_shown > 0.0
	_title.modulate.a = title_shown
	_title.visible = title_shown > 0.0
	_title.pivot_offset = _title.size * 0.5
	_title.scale = Vector2.ONE * (0.965 + title_age * 0.007)
	_hint.modulate.a = lerpf(_hint.modulate.a, maxf(hint_shown, 1.0 if hold > 0.0 else 0.0), share)
	if _ring.part != hold:
		_ring.part = hold
		_ring.queue_redraw()


## One line of the story. who: key of the name of the one that speaks, or empty for the narrator.
func say(text: StringName, who: StringName = &"") -> void:
	_line.text = text
	_speaker.text = who
	_speaker.visible = who != &""
	_line_wanted = 1.0


func hush() -> void:
	_line_wanted = 0.0


func spoken() -> String:
	return _line.text if _line_wanted > 0.0 else ""


func set_hero(hero_name: String) -> void:
	_name.text = hero_name.to_upper()


## The key that goes on in the talk.
func ask_next(does: bool) -> void:
	_next.visible = does


## Everything away, at once.
func clear() -> void:
	black = 0.0
	bars = 0.0
	name_shown = 0.0
	title_shown = 0.0
	hint_shown = 0.0
	hold = 0.0
	_line_wanted = 0.0
	ask_next(false)
	_apply(1.0)


func _write_keys() -> void:
	# this layer is ready before Main is
	Opening.add_action()
	for row: HBoxContainer in [_hint, _next] as Array[HBoxContainer]:
		for child: Node in row.get_children():
			row.remove_child(child)
			if child != _ring:
				child.queue_free()
	_hint.add_child(KeyHints.make_hint(Settings.prompt(Opening.SKIP), &"OPENING_SKIP"))
	_hint.add_child(_ring)
	_next.add_child(KeyHints.make_hint(Settings.prompt(&"interact"), &"TALK_NEXT"))
	_next.visible = false


static func _rect(color: Color) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.color = color
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Letters that are read over a light picture too.
static func _shade(label: Label) -> void:
	label.add_theme_color_override(&"font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	label.add_theme_constant_override(&"shadow_offset_x", 0)
	label.add_theme_constant_override(&"shadow_offset_y", 2)
	label.add_theme_constant_override(&"shadow_outline_size", 10)
