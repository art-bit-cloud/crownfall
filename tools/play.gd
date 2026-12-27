extends SceneTree
## Runs a script of tools/ that is a node, after the autoloads are ready, so that it may use the whole game.
## Usage: godot --path . -s res://tools/play.gd -- square_film <its own arguments>


func _initialize() -> void:
	(func() -> void: root.add_child((load("res://tools/%s.gd" % OS.get_cmdline_user_args()[0]) as GDScript).new())).call_deferred()
