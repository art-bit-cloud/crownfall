extends SceneTree
## Films the combo, the skill at half speed, the dodge and a fall of each class in the test hall.
## Usage: godot --path . --fixed-fps 60 --write-movie out.avi --windowed --resolution 1280x720 -s res://tools/lab_film.gd

var _lab: Node


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_lab = (load("res://scenes/lab/class_lab.tscn") as PackedScene).instantiate()
	root.add_child(_lab)
	_lab.call("panel", false)
	var layer: CanvasLayer = CanvasLayer.new()
	root.add_child(layer)
	var title: Label = Label.new()
	title.position = Vector2(48.0, 36.0)
	title.add_theme_font_size_override("font_size", 40)
	layer.add_child(title)
	for hero: Resource in root.get_node("Session").get("CLASSES"):
		title.text = TranslationServer.translate(hero.get("name_key"))
		_lab.call("take", hero)
		_lab.call("place_dummies", 3)
		_view(-62.0, 12.0, 6.2)
		await _wait(40)
		_lab.call("combo")
		await _wait(150)
		_view(-35.0, 16.0, 7.0)
		Engine.time_scale = 0.5
		_lab.call("strike", hero.get("skill"))
		await _wait(150)
		Engine.time_scale = 1.0
		_lab.call("place_dummies", 0)
		_view(-70.0, 8.0, 4.4)
		_lab.call("show_move", &"dodge")
		await _wait(62)
		_lab.call("place_dummies", 3)
		_view(-62.0, 16.0, 9.0)
		await _wait(20)
		_lab.call("weaken")
		await _wait(110)
	quit()


func _view(yaw: float, height: float, distance: float) -> void:
	_lab.set("orbit", Vector2(deg_to_rad(yaw), deg_to_rad(-height)))
	_lab.set("distance", distance)


func _wait(frames: int) -> void:
	for i: int in frames:
		await physics_frame
