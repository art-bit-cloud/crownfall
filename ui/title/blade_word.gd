class_name BladeWord
extends BaseButton
## A word cut in the blade of the title. The chosen one burns. With a value below it, up and down change it.

## +1 or -1.
signal turned(way: int)

const GOLD: Color = Color(0.90, 0.83, 0.69)
const CUT: Color = Color(0.03, 0.018, 0.012, 0.85)
const MOLTEN: Color = Color(1.0, 0.96, 0.82)
const FIRE: Color = Color(1.0, 0.36, 0.06)
const WARM_SECONDS: float = 0.16
const MARGIN: Vector2 = Vector2(3.0, 20.0)
const GAP: float = 2.0

var text: StringName
## What is said under the sword while this one is chosen.
var about: String = ""
var value: String = "":
	set(new):
		value = new
		_measure()
var size_of_letters: int = 33
var can_turn: bool = false

var _font: FontVariation = FontVariation.new()
var _plain: FontVariation = FontVariation.new()
var _heat: float = 0.0


func _init() -> void:
	_font.base_font = preload("res://assets/fonts/cinzel.ttf")
	var weight: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	_font.variation_opentype = {weight: 650}
	_plain.base_font = preload("res://assets/fonts/alegreya.ttf")
	_plain.variation_opentype = {weight: 500}
	_plain.opentype_features = {"lnum": 1}
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _ready() -> void:
	_measure()


func _process(delta: float) -> void:
	var wanted: float = 1.0 if has_focus() else 0.0
	if _heat != wanted:
		_heat = wanted if Settings.reduced_motion else move_toward(_heat, wanted, delta / WARM_SECONDS)
		queue_redraw()


func turn(way: int) -> void:
	if can_turn:
		turned.emit(way)


func _gui_input(event: InputEvent) -> void:
	# Only the mouse that moves chooses: when the sword turns, a word may come under one that rests.
	if event is InputEventMouseMotion and not has_focus():
		grab_focus()
	if not can_turn:
		return
	var way: int = 0
	if event.is_action_pressed(&"ui_up", true):
		way = 1
	elif event.is_action_pressed(&"ui_down", true):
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
	var box: Vector2 = _font.get_string_size(tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters)
	if value != "":
		var under: Vector2 = _plain.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters)
		box = Vector2(maxf(box.x, under.x), box.y + under.y + GAP)
	custom_minimum_size = box + MARGIN * 2.0
	queue_redraw()


func _draw() -> void:
	var base: float = MARGIN.y + _font.get_ascent(size_of_letters)
	_cut(_font, tr(text), base, GOLD)
	if value != "":
		_cut(_plain, value, MARGIN.y + _font.get_height(size_of_letters) + GAP + _plain.get_ascent(size_of_letters), GOLD.lightened(0.25))


func _cut(font: Font, words: String, base: float, color: Color) -> void:
	var wide: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters).x
	var at: Vector2 = Vector2((size.x - wide) * 0.5, base)
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters, 7, Color(CUT, CUT.a * (1.0 - _heat)))
	if _heat > 0.0:
		for ring: int in [26, 19, 13, 8, 4]:
			draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters, ring, Color(FIRE, _heat * (0.07 if ring > 8 else 0.22)))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of_letters, color.lerp(MOLTEN, _heat))
