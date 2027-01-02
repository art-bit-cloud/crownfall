class_name TitleList
extends Control
## The column of choices of the title. One diamond with its line goes to the word that has the focus.

signal chosen(word: TitleWord)

const STEP: float = 68.0
## With more words than this, they come closer and smaller.
const WIDE_PAGE: int = 5
const SMALL_STEP: float = 54.0
const SMALL_LETTERS: int = 29
const FADE_SECONDS: float = 0.15
## The mark goes almost all the way in this time.
const GLIDE_SECONDS: float = 0.17
const LINE: float = 150.0
const GOLD: Color = Color(1.0, 0.76, 0.40)
const HOT: Color = Color(1.0, 0.95, 0.80)
const FIRE: Color = Color(1.0, 0.44, 0.10)

var _words: Array[TitleWord] = []
var _leaving: Array[TitleWord] = []
var _turn: Tween
var _glide: Tween
var _glow: GradientTexture2D = GradientTexture2D.new()
## Middle of the chosen word, and where its letters end.
var _mark_y: float = -1.0
var _mark_x: float = 0.0
var _age: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade: Gradient = Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	fade.colors = PackedColorArray([Color(FIRE, 0.34), Color(FIRE, 0.0)])
	_glow.gradient = fade
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 128
	_glow.height = 128


func words() -> Array[TitleWord]:
	return _words


func is_turning() -> bool:
	return _turn != null and _turn.is_running()


## Height of the page, from the top of the first word to the foot of the last one.
func tall() -> float:
	return _words.size() * (SMALL_STEP if _words.size() > WIDE_PAGE else STEP)


## Other words take the place of these ones.
func cut(new: Array[TitleWord], is_animated: bool, index: int = 0) -> void:
	_finish()
	_leaving = _words
	_words = new
	var step: float = SMALL_STEP if new.size() > WIDE_PAGE else STEP
	for i: int in new.size():
		var one: TitleWord = new[i]
		if new.size() > WIDE_PAGE:
			one.size_of_letters = SMALL_LETTERS
		one.position = Vector2(0.0, i * step)
		one.focus_entered.connect(_on_focus.bind(one))
		add_child(one)
	_join()
	var from: TitleWord = new[clampi(index, 0, new.size() - 1)]
	_go_to(from, false)
	if is_animated and not Settings.reduced_motion and is_inside_tree():
		_turn = create_tween().set_parallel()
		for one: TitleWord in _leaving:
			one.focus_mode = Control.FOCUS_NONE
			_turn.tween_property(one, ^"modulate:a", 0.0, FADE_SECONDS)
		for one: TitleWord in new:
			one.modulate.a = 0.0
			_turn.tween_property(one, ^"modulate:a", 1.0, FADE_SECONDS * 1.4).set_delay(FADE_SECONDS)
		_turn.finished.connect(_finish)
	else:
		_finish()
	if is_visible_in_tree():
		from.grab_focus()


func _finish() -> void:
	if _turn != null:
		_turn.kill()
		_turn = null
	for one: TitleWord in _leaving:
		one.queue_free()
	_leaving = []
	for one: TitleWord in _words:
		one.modulate.a = 1.0


## Up and down go round, and jump who cannot be chosen.
func _join() -> void:
	var open: Array[TitleWord] = _words.filter(func(one: TitleWord) -> bool: return not one.disabled)
	for i: int in open.size():
		var one: TitleWord = open[i]
		var up: NodePath = one.get_path_to(open[posmod(i - 1, open.size())])
		var down: NodePath = one.get_path_to(open[posmod(i + 1, open.size())])
		one.focus_neighbor_top = up
		one.focus_previous = up
		one.focus_neighbor_bottom = down
		one.focus_next = down
		one.focus_neighbor_left = ^"."
		one.focus_neighbor_right = ^"."


func _on_focus(one: TitleWord) -> void:
	_go_to(one, _mark_y >= 0.0)
	chosen.emit(one)


func _go_to(one: TitleWord, is_smooth: bool) -> void:
	var at: float = one.position.y + one.custom_minimum_size.y * 0.5
	if _glide != null:
		_glide.kill()
	if not is_smooth or Settings.reduced_motion or not is_inside_tree():
		_mark_y = at
		_mark_x = one.reach()
		queue_redraw()
		return
	_glide = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_glide.tween_property(self, ^"_mark_y", at, GLIDE_SECONDS)
	_glide.tween_property(self, ^"_mark_x", one.reach(), GLIDE_SECONDS)


func _process(delta: float) -> void:
	_age += delta
	var focus: Control = get_viewport().gui_get_focus_owner()
	if focus is TitleWord and focus in _words and (_glide == null or not _glide.is_running()):
		# its value may get longer
		_mark_x = (focus as TitleWord).reach()
	queue_redraw()


func _draw() -> void:
	if _mark_y < 0.0:
		return
	var beat: float = 1.0 if Settings.reduced_motion else 0.9 + 0.1 * sin(_age * 1.7)
	draw_texture_rect(_glow, Rect2(-90.0, _mark_y - 58.0, minf(_mark_x, 290.0) + 190.0, 116.0), false, Color(1.0, 1.0, 1.0, 0.55 * beat))
	draw_texture_rect(_glow, Rect2(-82.0, _mark_y - 42.0, 84.0, 84.0), false, Color(1.0, 1.0, 1.0, beat))
	var at: Vector2 = Vector2(-40.0, _mark_y)
	for layer: Array in [[15.0, 0.20, GOLD], [9.5, 0.30, HOT]]:
		var star: PackedVector2Array = []
		for i: int in 8:
			star.append(at + Vector2.from_angle(i * PI / 4.0) * float(layer[0]) * (1.0 if i % 2 == 0 else float(layer[1]) + 0.16))
		draw_colored_polygon(star, layer[2])
	var from: float = _mark_x + TitleWord.SHIFT + 22.0
	for line: Array in [[3.0, 0.16, FIRE], [0.9, 0.95, GOLD]]:
		var half: float = line[0]
		draw_polygon([Vector2(from, _mark_y - half), Vector2(from + LINE, _mark_y - half * 0.4), Vector2(from + LINE, _mark_y + half * 0.4), Vector2(from, _mark_y + half)],
				[Color(line[2], line[1]), Color(line[2], 0.0), Color(line[2], 0.0), Color(line[2], line[1])])
