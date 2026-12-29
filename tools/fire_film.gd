extends "res://tools/brazier_look.gd"
## The fire of the court moving: 120 frames from near and 90 from the lens of the game, in build/captures/film.
## Usage: godot --path . --windowed --resolution 1280x720 --fixed-fps 30 -s res://tools/play.gd -- fire_film <tag>

const FRAMES: String = "res://build/captures/film/"


func _take(title: String) -> void:
	if title != "near" and title != "play":
		return
	DirAccess.make_dir_recursive_absolute(FRAMES)
	for i: int in 120 if title == "near" else 90:
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_jpg(FRAMES + "%s_%04d.jpg" % [_tag, _shot], 0.95)
		_shot += 1
