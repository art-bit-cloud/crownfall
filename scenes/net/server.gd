extends Node
## The server of a match, without picture or sound.
## Usage: godot --headless --path . res://scenes/net/server.tscn -- --port=24565


func _ready() -> void:
	var port: int = Net.PORT
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--port="):
			port = argument.trim_prefix("--port=").to_int()
	# Nothing is drawn: without a limit it would use a whole core.
	Engine.max_fps = 60
	Session.is_saving = false
	var failed: Error = Net.serve(port)
	if failed != OK:
		printerr("Não deu para abrir a porta %d: %s" % [port, error_string(failed)])
		get_tree().quit(1)
		return
	var host: HuntHost = HuntHost.new()
	host.name = "HuntHost"
	add_child(host)
	print("Servidor do Crownfall aberto na porta %d (UDP), versão %d" % [port, Net.VERSION])
