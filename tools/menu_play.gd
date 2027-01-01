extends Node
## Opens the whole game on the menu with a match of its own: three kings down, level 14. With "new", without a match.
## Usage: tools/jogar_menu.ps1

const FOLDER: String = "user://menu_play_saves"


func _ready() -> void:
	Session.store.folder = FOLDER
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for file: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(file))
	Session.reset()
	if not OS.get_cmdline_user_args().has("new"):
		Session.level = 14
		Session.campaign = Campaign.from_before()
		Session.campaign.fell(Campaign.BISHOP)
		Session.campaign.fell(Campaign.JESTER)
		Session.is_saving = true
		Session.save_now()
		Session.finish_saving()
		Session.is_saving = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/main/main.tscn")
