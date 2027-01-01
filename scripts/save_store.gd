class_name SaveStore
extends RefCounted
## Writes and reads the save. A write never leaves the player without a good file,
## a broken file is put aside, never deleted, and a file from a newer version is never touched.

## 2: the campaign of the kings. 3: the sets and the two amulets. An older game does not write over it, because it would lose them.
const VERSION: int = 3

var folder: String = "user://saves"
## A newer version of the game wrote the file: this one only looks.
var is_from_the_future: bool = false


func _path(ending: String) -> String:
	return folder.path_join("hero" + ending)


## Empty when there is nothing good to load.
func read() -> Dictionary:
	is_from_the_future = false
	for ending: String in [".json", ".bak"]:
		if not FileAccess.file_exists(_path(ending)):
			continue
		var data: Dictionary = _parse(_path(ending))
		if data.is_empty():
			_put_aside(_path(ending))
			continue
		if int(data["version"]) > VERSION:
			is_from_the_future = true
			return {}
		return data
	return {}


func write(data: Dictionary) -> bool:
	var before: Dictionary = _parse(_path(".json"))
	is_from_the_future = is_from_the_future or int(before.get("version", 0)) > VERSION
	if is_from_the_future:
		return false
	DirAccess.make_dir_recursive_absolute(folder)
	data["version"] = VERSION
	var file: FileAccess = FileAccess.open(_path(".tmp"), FileAccess.WRITE)
	if file == null:
		push_warning("The save could not be written: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if _parse(_path(".tmp")).is_empty():
		return false
	_keep_old(before)
	if not before.is_empty():
		DirAccess.rename_absolute(_path(".json"), _path(".bak"))
	elif FileAccess.file_exists(_path(".json")):
		_put_aside(_path(".json"))
	return DirAccess.rename_absolute(_path(".tmp"), _path(".json")) == OK


## The last file of an older version stays beside the new one, once.
func _keep_old(before: Dictionary) -> void:
	if before.is_empty() or int(before["version"]) >= VERSION:
		return
	var kept: String = _path(".v%d.json" % int(before["version"]))
	if not FileAccess.file_exists(kept):
		DirAccess.copy_absolute(_path(".json"), kept)


func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	return data if data.get("version") is float and data.has("level") else {}


## Puts here the progress that came from the account, as it came. The one that was here becomes the spare copy.
func take(data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	var file: FileAccess = FileAccess.open(_path(".tmp"), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if _parse(_path(".tmp")).is_empty():
		return false
	if FileAccess.file_exists(_path(".json")):
		DirAccess.rename_absolute(_path(".json"), _path(".bak"))
	return DirAccess.rename_absolute(_path(".tmp"), _path(".json")) == OK


func _put_aside(path: String) -> void:
	DirAccess.rename_absolute(path, "%s.broken_%d" % [path, int(Time.get_unix_time_from_system())])
