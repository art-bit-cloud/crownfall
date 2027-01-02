class_name TitleLogo
extends Control
## The name of the game in old gold under the crown that the Fracture split. The same drawing as before (TitleCrown), larger and worn, with the
## energy that goes up the crack. The middle of the crown is the origin.

const LETTERS: int = 112
const CROWN: float = 1.0
const FIRE: Color = Color(1.0, 0.50, 0.12)
const HOT: Color = Color(1.0, 0.93, 0.72)
const GOLD: Color = Color(0.86, 0.68, 0.40)
const SHADE: Color = Color(0.30, 0.20, 0.11)
## The left half, from the crack outwards. The other is its mirror.
const HALF: PackedVector2Array = [Vector2(-6, 26), Vector2(-12, 10), Vector2(-6, -4), Vector2(-15, -24), Vector2(-25, 2), Vector2(-36, -19), Vector2(-46, 4), Vector2(-62, -14), Vector2(-66, 5), Vector2(-94, -40), Vector2(-78, 28)]
const BAND: PackedVector2Array = [Vector2(-10, 15), Vector2(-79, 17)]
const FOOT: PackedVector2Array = [Vector2(-7, 22), Vector2(-78, 24)]
const CRACK: PackedVector2Array = [Vector2(13, -96), Vector2(-2, -66), Vector2(9, -50), Vector2(-6, -18), Vector2(6, -4), Vector2(-5, 22), Vector2(4, 32), Vector2(-4, 60)]
const LEAN: float = 0.11
const LINE_FROM: float = 108.0
const LINE_TO: float = 284.0

var _glow: GradientTexture2D = GradientTexture2D.new()
var _age: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fade: Gradient = Gradient.new()
	fade.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	fade.colors = PackedColorArray([Color(FIRE, 0.26), Color(FIRE, 0.0)])
	_glow.gradient = fade
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	_glow.width = 128
	_glow.height = 128
	var font: FontVariation = FontVariation.new()
	font.base_font = preload("res://assets/fonts/cinzel.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 500}
	font.spacing_glyph = 1
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 21
	noise.frequency = 0.012
	noise.fractal_octaves = 5
	var stains: NoiseTexture2D = NoiseTexture2D.new()
	stains.width = 256
	stains.height = 256
	stains.seamless = true
	stains.noise = noise
	var metal: ShaderMaterial = ShaderMaterial.new()
	metal.shader = preload("res://ui/title/title_gold.gdshader")
	metal.set_shader_parameter(&"noise", stains)
	metal.set_shader_parameter(&"pace", 0.0 if Settings.reduced_motion else 1.0)
	# the shadow and the dark edge stay out of the metal
	for is_metal: bool in [false, true]:
		var name_label: Label = Label.new()
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name_label.text = "CROWNFALL"
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_override(&"font", font)
		name_label.add_theme_font_size_override(&"font_size", LETTERS)
		name_label.add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)
		name_label.add_theme_constant_override(&"outline_size", 0 if is_metal else 12)
		name_label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.5))
		name_label.add_theme_color_override(&"font_color", Color.BLACK)
		name_label.material = metal if is_metal else null
		name_label.position = Vector2(-500.0, 18.0 if is_metal else 21.0)
		name_label.size = Vector2(1000.0, 150.0)
		add_child(name_label)
	metal.set_shader_parameter(&"top", 34.0)
	metal.set_shader_parameter(&"height", 88.0)


func _process(delta: float) -> void:
	if not Settings.reduced_motion:
		_age += delta
		queue_redraw()


func _draw() -> void:
	var beat: float = 0.85 + 0.15 * sin(_age * 0.9) * sin(_age * 2.3)
	draw_texture_rect(_glow, Rect2(-130.0, -140.0, 260.0, 260.0), false, Color(1.0, 1.0, 1.0, beat))
	for side: float in [-1.0, 1.0]:
		draw_polygon([Vector2(side * LINE_FROM, 9.0), Vector2(side * LINE_TO, 9.6), Vector2(side * LINE_TO, 10.2), Vector2(side * LINE_FROM, 11.0)],
				[Color(GOLD, 0.8), Color(GOLD, 0.0), Color(GOLD, 0.0), Color(GOLD, 0.8)])
	for side: float in [-1.0, 1.0]:
		draw_set_transform(Vector2(side * 6.0, 0.0), side * LEAN, Vector2(-side, 1.0) * CROWN)
		_draw_half()
	draw_set_transform(Vector2.ZERO)
	for ring: Array in [[13.0, 0.06], [7.5, 0.14], [4.5, 0.34]]:
		draw_polyline(CRACK, Color(FIRE, ring[1] * beat), ring[0], true)
	_draw_crack()
	# a small light goes up the crack
	var share: float = fposmod(_age * 0.16, 1.6)
	if share < 1.0 and not Settings.reduced_motion:
		var along: float = (1.0 - share) * (CRACK.size() - 1)
		var at: Vector2 = CRACK[int(along)].lerp(CRACK[mini(int(along) + 1, CRACK.size() - 1)], along - floorf(along))
		var strength: float = sin(share * PI) * 0.9
		draw_texture_rect(_glow, Rect2(at - Vector2(20.0, 20.0), Vector2(40.0, 40.0)), false, Color(1.0, 1.0, 1.0, strength))
		draw_circle(at, 1.7, Color(HOT, strength), true, -1.0, true)


func _draw_half() -> void:
	var colors: PackedColorArray = []
	for point: Vector2 in HALF:
		colors.append(GOLD.lerp(SHADE, clampf((point.y + 30.0) / 62.0, 0.0, 1.0)))
	draw_polyline(HALF, Color(0.0, 0.0, 0.0, 0.55), 5.0, true)
	draw_polygon(HALF, colors)
	draw_polyline(HALF, Color(0.98, 0.84, 0.56, 0.7), 1.3, true)
	draw_polyline(BAND, Color(0.11, 0.07, 0.04, 0.9), 2.2, true)
	draw_polyline(FOOT, Color(0.95, 0.80, 0.52, 0.5), 1.0, true)
	# lines cut in the points, and the small stones of the band
	for cut_of: Array in [[Vector2(-15, -16), Vector2(-14, 8)], [Vector2(-36, -11), Vector2(-34, 9)], [Vector2(-61, -6), Vector2(-56, 10)], [Vector2(-87, -28), Vector2(-74, 10)]]:
		draw_line(cut_of[0], cut_of[1], Color(0.14, 0.09, 0.05, 0.55), 1.4, true)
	for i: int in 4:
		var at: Vector2 = Vector2(-22.0 - i * 16.0, 19.0)
		draw_colored_polygon([at + Vector2(0, -3.0), at + Vector2(3.6, 0), at + Vector2(0, 3.0), at + Vector2(-3.6, 0)], Color(0.16, 0.10, 0.06))


## Thick in the middle and a point at each end.
func _draw_crack() -> void:
	var left: PackedVector2Array = []
	var right: PackedVector2Array = []
	for i: int in CRACK.size():
		var half: float = sin(PI * i / (CRACK.size() - 1.0)) * 2.5
		left.append(CRACK[i] - Vector2(half, 0.0))
		right.append(CRACK[i] + Vector2(half, 0.0))
	right.reverse()
	draw_colored_polygon(left + right, HOT)
