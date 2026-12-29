extends "res://tools/brazier_look.gd"
## The corners of the court that have props of tools/place_props.gd.
## Usage: godot --path . --windowed --resolution 1920x1080 --fixed-fps 60 -s res://tools/play.gd -- dress_look <tag> [bare]

const CORNERS: Array[Array] = [
	["landing", Vector3(3.0, 5.6, 22.5), Vector3(3.0, 4.6, 34.0)], ["landing_east", Vector3(6.0, 5.4, 25.0), Vector3(15.5, 4.2, 31.0)], ["landing_west", Vector3(0.5, 5.4, 25.0), Vector3(-9.0, 4.4, 28.5)],
	["stairs", Vector3(8.5, 3.0, 5.0), Vector3(8.5, 4.4, -12.0)], ["portal", Vector3(8.5, 10.4, -22.0), Vector3(8.5, 10.0, -33.0)],
	["west", Vector3(-13.0, 3.0, 13.0), Vector3(-26.0, 1.6, 5.0)], ["east", Vector3(9.0, 3.0, 8.0), Vector3(22.0, 1.8, 2.0)], ["foot", Vector3(-2.0, 2.8, -4.6), Vector3(-6.0, 1.2, -10.0)], ["pair", Vector3(3.0, 6.2, 33.0), Vector3(3.0, 4.6, 20.0)],
]


func _run() -> void:
	_corners = CORNERS
	_hides_props = OS.get_cmdline_user_args().has("bare")
	await super()
