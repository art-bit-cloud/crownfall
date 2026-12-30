extends Node
## Pictures of the open world with the whole game around.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1920x1080 -s res://tools/play.gd -- world_look <tag> --mundo --film [view=name ...]

## Where the eye is (height over the ground), what it looks at (height over the ground), and the angle of the lens. "hero": the camera of the game.
const VIEWS: Dictionary[String, Array] = {
	"seam": [Vector3(26, 9, 486), Vector3(-10, 0, 560), 62.0],
	"start": [Vector3(4, 0, 497), Vector3(3, 0, 540), 0.0],
	"entry": [Vector3(-3, 0, 545), Vector3(-24, 0, 590), 0.0],
	"camp": [Vector3(-30, 0, 626), Vector3(-20, 0, 645), 0.0],
	"ford": [Vector3(9, 0, 700), Vector3(12, 0, 730), 0.0],
	"stream": [Vector3(34, 1.6, 722), Vector3(80, 0, 722), 62.0],
	"wood": [Vector3(-26, 0, 768), Vector3(-22, 0, 800), 0.0],
	"ruin": [Vector3(20, 0, 838), Vector3(40, 0, 862), 0.0],
	"ruin_side": [Vector3(66, 5, 846), Vector3(40, 2, 864), 60.0],
	"cliff": [Vector3(-70, 6, 640), Vector3(-150, 14, 660), 62.0],
	"above": [Vector3(-10, 70, 520), Vector3(10, 0, 720), 60.0],
	"far": [Vector3(30, 26, 930), Vector3(0, 0, 640), 60.0],
}


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	var world: OpenWorld = main.field
	main.expedition.beaten.fill(true)
	main.is_playing = false
	main._update_mouse()
	var eye: Camera3D = Camera3D.new()
	eye.far = Main.FIELD_SIGHT
	add_child(eye)
	var wanted: Array = Array(words).filter(func(word: String) -> bool: return word.begins_with("view=")).map(func(word: String) -> String: return word.trim_prefix("view="))
	for view: String in VIEWS:
		if not wanted.is_empty() and not view in wanted:
			continue
		var from: Vector3 = VIEWS[view][0]
		var to: Vector3 = VIEWS[view][1]
		world.prepare(Vector2(from.x, from.z))
		var ahead: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
		main._put_hero(world.ground_point(from.x, from.z) + Vector3.UP * 0.05, ahead, false)
		main.hud.visible = VIEWS[view][2] == 0.0
		if VIEWS[view][2] == 0.0:
			main.camera.make_current()
		else:
			eye.fov = VIEWS[view][2]
			eye.look_at_from_position(world.ground_point(from.x, from.z) + Vector3.UP * from.y, world.ground_point(to.x, to.z) + Vector3.UP * to.y)
			eye.make_current()
			main.player.visual.hide()
		for i: int in 150:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/world_%s_%s.jpg" % [words[1], view], 0.92)
		main.player.visual.show()
	print("WORLD_LOOK done")
	get_tree().quit()
