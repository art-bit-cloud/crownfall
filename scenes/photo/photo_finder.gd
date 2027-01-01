class_name PhotoFinder
extends Control
## What is seen through the camera: thin corners, the lines of the thirds, the buttons, and the photo that has just come out.

const GOLD: Color = Color(0.9, 0.74, 0.45)
const EDGE: float = 0.07
const ARM: float = 54.0
const PAPER: Color = Color(0.86, 0.80, 0.68)
const PRINT_WIDE: float = 380.0
const PRINT_SECONDS: float = 3.4

var _keys: KeyHints = KeyHints.new()
var _word: Label = GameScreen.make_label("", &"HudLabel")
var _lens: Label = GameScreen.make_label("", &"HudLabel")
var _light: ColorRect = ColorRect.new()
var _print: Control
var _word_time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_keys.offset_top = -58.0
	_keys.offset_bottom = -14.0
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_keys)
	_word.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_word.offset_top = 22.0
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_word)
	_lens.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_lens.offset_left = -220.0
	_lens.offset_right = -40.0
	_lens.offset_top = 22.0
	_lens.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lens.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(_lens)
	_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.color = Color(1.0, 0.96, 0.88, 0.0)
	add_child(_light)
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	_word_time -= delta
	_word.modulate.a = clampf(_word_time * 2.0, 0.0, 1.0)


func _draw() -> void:
	var room: Rect2 = Rect2(size * EDGE, size * (1.0 - EDGE * 2.0))
	for part: float in [1.0 / 3.0, 2.0 / 3.0]:
		draw_line(room.position + Vector2(room.size.x * part, 0.0), room.position + Vector2(room.size.x * part, room.size.y), Color(1, 1, 1, 0.1), 1.0)
		draw_line(room.position + Vector2(0.0, room.size.y * part), room.position + Vector2(room.size.x, room.size.y * part), Color(1, 1, 1, 0.1), 1.0)
	for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN, Vector2.ONE]:
		var at: Vector2 = room.position + room.size * corner
		var way: Vector2 = Vector2.ONE - corner * 2.0
		draw_line(at, at + Vector2(way.x * ARM, 0.0), Color(GOLD, 0.85), 2.0)
		draw_line(at, at + Vector2(0.0, way.y * ARM), Color(GOLD, 0.85), 2.0)


func show_keys(is_selfie: bool, has_group: bool) -> void:
	_keys.show_hints([[&"attack", &"PHOTO_TAKE"], [&"interact", &"PHOTO_LEAVE" if has_group else &"PHOTO_CALL"], [&"dodge", &"PHOTO_POSE"],
			[&"equip", &"PHOTO_AHEAD" if is_selfie else &"PHOTO_SELFIE"], [&"photo", &"PHOTO_CLOSE"]] as Array[Array])


func show_lens(times: float) -> void:
	_lens.text = ("%.1fx" % times).replace(".", ",")


func say(text: String, seconds: float = 2.6) -> void:
	_word.text = text
	_word_time = seconds


func flash() -> void:
	_light.color.a = 0.9
	create_tween().tween_property(_light, ^"color:a", 0.0, 0.0 if Settings.reduced_motion else 0.45)


## The photo comes out on paper, rests in the corner and goes away.
func show_print(photo: Texture2D) -> void:
	if _print != null:
		_print.queue_free()
	var picture: Vector2 = Vector2(PRINT_WIDE, PRINT_WIDE * photo.get_height() / maxf(photo.get_width(), 1.0))
	var paper: ColorRect = ColorRect.new()
	paper.color = PAPER
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.size = picture + Vector2(28.0, 70.0)
	paper.pivot_offset = paper.size * 0.5
	var view: TextureRect = TextureRect.new()
	view.texture = photo
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.position = Vector2(14.0, 14.0)
	view.size = picture
	paper.add_child(view)
	add_child(paper)
	_print = paper
	var rest: Vector2 = size - paper.size - Vector2(56.0, 96.0)
	paper.position = rest + Vector2(0.0, paper.size.y + 140.0)
	paper.rotation_degrees = 9.0
	var way: Tween = paper.create_tween()
	way.tween_property(paper, ^"position", rest, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	way.parallel().tween_property(paper, ^"rotation_degrees", -3.0, 0.45)
	way.tween_interval(PRINT_SECONDS)
	way.tween_property(paper, ^"modulate:a", 0.0, 0.4)
	way.tween_callback(paper.queue_free)
	way.tween_callback(func() -> void:
		if _print == paper:
			_print = null)
