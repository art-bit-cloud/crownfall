extends SceneTree
## Makes the three tonics of the merchant from the drawing of the potion, by turning the red of it into another color, and a sheet of the drawings.
## Usage: godot --headless --path . -s res://tools/market_art.gd

const FROM: String = "res://assets/ui/icons/potion.png"
const TO: String = "res://assets/ui/market/"
const HUES: Dictionary[String, float] = {"might": 0.075, "vigor": 0.36, "wisdom": 0.60}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(TO)
	for id: String in HUES:
		var image: Image = Image.load_from_file(FROM)
		image.convert(Image.FORMAT_RGBA8)
		for y: int in image.get_height():
			for x: int in image.get_width():
				var dot: Color = image.get_pixel(x, y)
				var is_red: bool = dot.s > 0.35 and (dot.h < 0.045 or dot.h > 0.93)
				if is_red:
					image.set_pixel(x, y, Color.from_hsv(HUES[id], dot.s * 0.85, minf(dot.v * 1.1, 1.0), dot.a))
		image.save_png(TO + id + ".png")
	var names: Array = ["potion", "chest", "skull", "helmet", "gates", "sword", "crown_fall", "bow", "brazier", "shield", "coins", "key", "coin", "chalice"]
	var sheet: Image = Image.create(7 * 160, 3 * 160, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.35, 0.3, 0.25))
	for i: int in names.size() + 3:
		var one: Image = Image.load_from_file("res://assets/ui/icons/%s.png" % names[i]) if i < names.size() else Image.load_from_file(TO + HUES.keys()[i - names.size()] + ".png")
		one.convert(Image.FORMAT_RGBA8)
		one.resize(156, 156)
		sheet.blend_rect(one, Rect2i(0, 0, 156, 156), Vector2i(i % 7, i / 7) * 160)
	sheet.save_png("res://build/captures/icons.png")
	quit()
