extends TestCase
## Import and export stay silent about a broken script, so every game file is loaded here.


func test_every_script_and_scene_loads() -> void:
	for folder: String in ["res://scenes", "res://scripts", "res://ui"]:
		_check_folder(folder)


func _check_folder(folder: String) -> void:
	for file: String in DirAccess.get_files_at(folder):
		var path: String = folder.path_join(file)
		if file.ends_with(".gd"):
			var script: GDScript = load(path)
			check(script != null and script.can_instantiate(), "%s compiles" % path)
		elif file.ends_with(".tscn"):
			var scene: PackedScene = load(path)
			check(scene != null and scene.can_instantiate(), "%s loads" % path)
	for child: String in DirAccess.get_directories_at(folder):
		_check_folder(folder.path_join(child))


## Without them in the .exe, each new computer makes the shaders in the middle of the match and stops for whole seconds.
func test_every_export_takes_the_shaders_ready() -> void:
	var presets: ConfigFile = ConfigFile.new()
	check(presets.load("res://export_presets.cfg") == OK, "the presets are there")
	for section: String in presets.get_sections():
		if section.ends_with(".options"):
			check(presets.get_value(section, "shader_baker/enabled", false), "%s leaves the shaders out" % section)
