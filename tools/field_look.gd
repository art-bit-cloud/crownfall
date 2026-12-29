extends Node
## Pictures of the open field alone, without the rest of the game.
## Usage: godot --path . --windowed --position 6000,200 --resolution 1920x1080 -s res://tools/play.gd -- field_look <tag> [view ...]

const VIEWS: Dictionary[String, Array] = {
	"title": [Vector3(-0.86, 1.68, 4.4), Vector3(-0.86, 1.18, 0.0), 38.0],
	"road": [Vector3(4.0, 3.0, -4.0), Vector3(30.0, 0.0, -60.0), 60.0],
	"valley": [Vector3(-30.0, 40.0, 60.0), Vector3(110.0, 5.0, -250.0), 60.0],
	"castle": [Vector3(120.0, 24.0, -262.0), Vector3(212.0, 42.0, -402.0), 50.0],
	"gate": [Vector3(200.0, 1.9, -355.0), Vector3(207.3, 29.5, -383.0), 62.0],
	"stones": [Vector3(204.0, 1.7, -376.5), Vector3(202.2, 24.6, -381.2), 55.0],
	"arch": [Vector3(205.5, 1.7, -375.0), Vector3(207.3, 26.5, -383.0), 70.0],
	"corner": [Vector3(172.0, 2.4, -372.0), Vector3(200.0, 32.0, -392.0), 60.0],
	"yard": [Vector3(208.9, 1.8, -389.5), Vector3(211.5, 31.0, -402.0), 80.0],
	"hill": [Vector3(166.0, 2.2, -322.0), Vector3(210.0, 36.0, -395.0), 45.0],
	"low": [Vector3(6.0, 0.6, 2.0), Vector3(20.0, 1.0, -20.0), 50.0],
}


func _ready() -> void:
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	var words: PackedStringArray = OS.get_cmdline_user_args()
	var field: Field = (load("res://scenes/areas/field.tscn") as PackedScene).instantiate()
	add_child(field)
	var eye: Camera3D = Camera3D.new()
	eye.far = 6000.0
	add_child(eye)
	eye.make_current()
	for view: String in (words.slice(2) if words.size() > 2 else PackedStringArray(VIEWS.keys())):
		eye.fov = VIEWS[view][2]
		var from: Vector3 = VIEWS[view][0]
		eye.look_at_from_position(Vector3(from.x, from.y + field.height(from.x, from.z), from.z), (VIEWS[view][1] as Vector3) + (Vector3.UP * field.height(0.0, 0.0) if view == "title" else Vector3.ZERO))
		for i: int in 50:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/field_%s_%s.jpg" % [words[1], view], 0.93)
	get_tree().quit()
