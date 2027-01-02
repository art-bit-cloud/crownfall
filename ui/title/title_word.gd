class_name TitleWord
extends BaseButton
## A word of the title, alone over the dark stone. The chosen one goes a little to the side and takes the light of the fire; TitleList draws its mark.
## With can_turn, left and right change its value.

## +1 or -1.
signal turned(way: int)

const IVORY: Color = Color(0.86, 0.81, 0.70)
const LIT: Color = Color(1.0, 0.87, 0.60)
const WARM: Color = Color(1.0, 0.52, 0.14)
const WARM_SECONDS: float = 0.17
const SHIFT: float = 12.0
const VALUE_AT: float = 330.0
const PAD: float = 14.0

var text: StringName
## What is said below the list while this one is chosen.
var about: String = ""
var value: String = "":
	set(new):
		value = new
		_measure()
var size_of_letters: int = 37
var can_turn: bool = false

var _font: FontVariation = FontVariation.new()
var _plain: FontVariation = FontVariation.new()
var _heat: float = 0.0


func _init() -> void:
	_font.base_font = preload("res://assets/fonts/cinzel.ttf")
	_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 520}
	_font.spacing_glyph = 2
	_plain.base_font = preload("res://assets/fonts/alegreya.ttf")
	_plain.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
	_plain.opentype_features = {"lnum": 1}
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	if disabled:
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_ARROW
	_measure()


func _process(delta: float) -> void:
	var wanted: float = 1.0 if has_focus() else 0.0
	if _heat != wanted:
		_heat = wanted if Settings.reduced_motion else move_toward(_heat, wanted, delta / WARM_SECONDS)
		queue_redraw()


func turn(way: int) -> void:
	if can_turn:
		turned.emit(way)


## Where the words end, for the line of the mark.
func reach() -> float:
	var words: float = _font.get_string_size(_said(), HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters).x
	return words if value == "" else VALUE_AT + _plain.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters).x + (36.0 if can_turn else 0.0)


func _said() -> String:
	return tr(text).to_upper()


func _gui_input(event: InputEvent) -> void:
	# only the mouse that moves chooses: a new page may put a word under one that rests
	if event is InputEventMouseMotion and not has_focus() and not disabled:
		grab_focus()
	if not can_turn:
		return
	var way: int = 0
	if event.is_action_pressed(&"ui_right", true):
		way = 1
	elif event.is_action_pressed(&"ui_left", true):
		way = -1
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				way = 1
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_RIGHT:
				way = -1
	if way != 0:
		turn(way)
		accept_event()


func _measure() -> void:
	custom_minimum_size = Vector2(reach() + SHIFT + PAD * 2.0, _font.get_height(size_of_letters) + 8.0)
	size = custom_minimum_size
	queue_redraw()


func _draw() -> void:
	var ease_of: float = _heat * _heat * (3.0 - 2.0 * _heat)
	var base: float = 4.0 + _font.get_ascent(size_of_letters)
	var at: Vector2 = Vector2(SHIFT * ease_of, base)
	var ink: Color = IVORY.lerp(LIT, ease_of)
	if disabled:
		ink = Color(IVORY, 0.26)
	_write(_font, at, _said(), ink, ease_of)
	if value == "":
		return
	var from: float = VALUE_AT + SHIFT * ease_of
	_write(_plain, Vector2(from, base), value, ink, ease_of)
	if can_turn and ease_of > 0.0:
		var wide: float = _plain.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters).x
		var middle: float = base - size_of_letters * 0.32
		for side: float in [-1.0, 1.0]:
			var tip: Vector2 = Vector2(from + (-26.0 if side < 0.0 else wide + 26.0), middle)
			draw_colored_polygon([tip, tip + Vector2(-side * 9.0, -7.0), tip + Vector2(-side * 9.0, 7.0)], Color(LIT, ease_of * 0.9))


func _write(font: Font, at: Vector2, words: String, ink: Color, heat: float) -> void:
	draw_string_outline(font, at + Vector2(0.0, 2.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters, 8, Color(0.0, 0.0, 0.0, 0.42))
	if heat > 0.0:
		for ring: Array in [[22, 0.035], [14, 0.055], [7, 0.09]]:
			draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters, ring[0], Color(WARM, heat * float(ring[1])))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters, ink)
