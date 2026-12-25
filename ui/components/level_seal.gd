class_name LevelSeal
extends TextureRect
## The brass seal with the level of the hero.

const SEAL: Texture2D = preload("res://assets/ui/seal.svg")

var level: int = 1:
	set(value):
		level = value
		_number.text = str(value)

var _number: Label = Label.new()


func _init(side: float = 104.0) -> void:
	texture = SEAL
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_number.theme_type_variation = &"HeadingLabel"
	_number.add_theme_color_override(&"font_color", Color("f9d59e"))
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_number.text = "1"
	add_child(_number)
