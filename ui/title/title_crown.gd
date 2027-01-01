class_name TitleCrown
extends Control
## The name of the game, under a crown split by the lightning of the Fracture.

const LETTERS: int = 104
const GOLD: Color = Color(0.93, 0.74, 0.46)
const SHADE: Color = Color(0.34, 0.21, 0.12)
const FIRE: Color = Color(1.0, 0.45, 0.08)
const HOT: Color = Color(1.0, 0.93, 0.72)
## The left half, from the crack outwards. The other is its mirror, and each one leans away.
const HALF: PackedVector2Array = [Vector2(-5, 24), Vector2(-11, 8), Vector2(-6, -4), Vector2(-16, -17), Vector2(-24, 3), Vector2(-33, -13), Vector2(-44, 4), Vector2(-58, -7), Vector2(-62, 6), Vector2(-92, -32), Vector2(-76, 26)]
const BAND: PackedVector2Array = [Vector2(-8, 16), Vector2(-77, 18)]
const CRACK: PackedVector2Array = [Vector2(6, -92), Vector2(-9, -52), Vector2(8, -38), Vector2(-5, -8), Vector2(7, 4), Vector2(-4, 30), Vector2(3, 56)]
const LEAN: float = 0.10
const LINE_FROM: float = 104.0
const LINE_TO: float = 264.0

var _glow: GradientTexture2D = GradientTexture2D.new()
## Keeps the name readable over pale wings.
var _shade: GradientTexture2D
var _age: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade: Gradient = Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	fade.colors = PackedColorArray([Color(FIRE, 0.55), Color(FIRE, 0.0)])
	_glow.gradient = fade
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 128
	_glow.height = 128
	_shade = _glow.duplicate()
	var dark: Gradient = Gradient.new()
	dark.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	dark.colors = PackedColorArray([Color(0.016, 0.02, 0.027, 0.88), Color(0.016, 0.02, 0.027, 0.72), Color(0.016, 0.02, 0.027, 0.0)])
	_shade.gradient = dark
	var font: FontVariation = FontVariation.new()
	font.base_font = preload("res://assets/fonts/cinzel.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	font.spacing_glyph = 3
	var metal: ShaderMaterial = ShaderMaterial.new()
	metal.shader = preload("res://ui/title/title_letters.gdshader")
	# its shadow stays out of the metal
	for is_metal: bool in [false, true]:
		var name_label: Label = Label.new()
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name_label.text = "CROWNFALL"
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_override(&"font", font)
		name_label.add_theme_font_size_override(&"font_size", LETTERS)
		name_label.add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)
		name_label.add_theme_constant_override(&"outline_size", 0 if is_metal else 18)
		name_label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.4))
		name_label.add_theme_color_override(&"font_color", Color.BLACK)
		name_label.material = metal if is_metal else null
		name_label.position = Vector2(-450.0, 24.0)
		name_label.size = Vector2(900.0, 140.0)
		add_child(name_label)


func _process(delta: float) -> void:
	if not Settings.reduced_motion:
		_age += delta
		queue_redraw()


## The middle of the crown is the origin.
func _draw() -> void:
	var beat: float = 0.85 + 0.15 * sin(_age * 2.1) * sin(_age * 5.3)
	draw_texture_rect(_shade, Rect2(-520.0, -150.0, 1040.0, 390.0), false)
	draw_texture_rect(_glow, Rect2(-120.0, -130.0, 240.0, 240.0), false, Color(1.0, 1.0, 1.0, beat))
	for side: float in [-1.0, 1.0]:
		draw_polygon([Vector2(side * LINE_FROM, 6.0), Vector2(side * LINE_TO, 6.0), Vector2(side * LINE_TO, 8.0), Vector2(side * LINE_FROM, 8.0)],
				[Color(GOLD, 0.75), Color(GOLD, 0.0), Color(GOLD, 0.0), Color(GOLD, 0.75)])
	for side: float in [-1.0, 1.0]:
		draw_set_transform(Vector2(side * 5.0, 0.0), side * LEAN, Vector2(-side, 1.0))
		_draw_half()
	draw_set_transform(Vector2.ZERO)
	for ring: Array in [[15.0, 0.10], [9.0, 0.22], [5.5, 0.5]]:
		draw_polyline(CRACK, Color(FIRE, ring[1] * beat), ring[0], true)
	_draw_crack()


func _draw_half() -> void:
	var colors: PackedColorArray = []
	for point: Vector2 in HALF:
		colors.append(GOLD.lerp(SHADE, clampf((point.y + 26.0) / 56.0, 0.0, 1.0)))
	draw_polygon(HALF, colors)
	draw_polyline(HALF, Color(1.0, 0.88, 0.62, 0.75), 1.6, true)
	draw_polyline(BAND, Color(0.12, 0.07, 0.04, 0.9), 2.6, true)
	for i: int in 4:
		var at: Vector2 = Vector2(-20.0 - i * 16.0, 10.0)
		draw_colored_polygon([at + Vector2(0, -3.5), at + Vector2(3.5, 0), at + Vector2(0, 3.5), at + Vector2(-3.5, 0)], Color(0.16, 0.09, 0.05))


## Thick in the middle and a point at each end.
func _draw_crack() -> void:
	var left: PackedVector2Array = []
	var right: PackedVector2Array = []
	for i: int in CRACK.size():
		var half: float = sin(PI * i / (CRACK.size() - 1.0)) * 3.4
		left.append(CRACK[i] - Vector2(half, 0.0))
		right.append(CRACK[i] + Vector2(half, 0.0))
	right.reverse()
	draw_colored_polygon(left + right, HOT)
