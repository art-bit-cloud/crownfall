class_name GameScreen
extends Control
## One screen of the stack. It says what gets the focus first, which buttons work and where to go back.

var stack: ScreenStack
## Kept by the stack, to give the focus back.
var last_focus: Control


## Called each time the screen opens, before it is seen.
func opened() -> void:
	pass


## Called when a screen above this one closes.
func returned() -> void:
	pass


func first_focus() -> Control:
	return null


func hints() -> Array[Array]:
	return [[&"ui_accept", &"HINT_SELECT"], [&"ui_cancel", &"HINT_BACK"]]


## The screen below stays visible behind this one.
func is_overlay() -> bool:
	return false


func go_back() -> void:
	stack.back()


func _shade_left(share: float = 0.62) -> TextureRect:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	gradient.colors = PackedColorArray([Color(0.02, 0.03, 0.045, 0.97), Color(0.025, 0.04, 0.055, 0.82), Color(0.02, 0.03, 0.045, 0.0)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.height = 4
	var rect: TextureRect = TextureRect.new()
	rect.texture = texture
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.anchor_right = share
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func make_label(text: String, variation: StringName) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = variation
	return label


static func make_option(text: StringName, action: Callable) -> MenuOption:
	var option: MenuOption = MenuOption.new()
	option.text = text
	option.pressed.connect(action)
	return option
