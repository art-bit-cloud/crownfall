extends SceneTree
## Puts pictures side by side. Usage: godot --headless --path . -s res://tools/sheet.gd -- out.jpg a.jpg b.jpg ...


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var rows: int = ceili((args.size() - 1) / 2.0)
	var sheet: Image = Image.create(1600, rows * 450, false, Image.FORMAT_RGB8)
	for i: int in args.size() - 1:
		var one: Image = Image.load_from_file(args[i + 1])
		one.resize(800, 450)
		one.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(one, Rect2i(0, 0, 800, 450), Vector2i((i % 2) * 800, (i / 2) * 450))
	sheet.save_jpg(args[0], 0.85)
	quit()
