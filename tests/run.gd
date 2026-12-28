extends SceneTree
## Runs every tests/test_*.gd. Exit code 1 on a failed check, an engine error or an empty test.
## Usage: godot --headless --path . -s res://tests/run.gd   (or tests/run.ps1, which imports first)
## With "-- square" at the end, only the files with that word in the name.


class ErrorCounter extends Logger:
	var errors: int = 0
	var _mutex: Mutex = Mutex.new()

	func _log_error(function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		# Noise of the renderer that draws nothing, when a short effect is freed. The real one does not log it.
		if function == "material_get_instance_shader_parameters":
			return
		_mutex.lock()
		errors += 1
		_mutex.unlock()


var _errors: ErrorCounter = ErrorCounter.new()


func _initialize() -> void:
	OS.add_logger(_errors)
	_run.call_deferred()


func _run() -> void:
	# The opening and the choice of the body have their own tests; the others start a match straight in the square.
	load("res://scenes/opening/opening.gd").set("is_on", false)
	load("res://scripts/body_look.gd").set("is_choice_open", true)
	var total: int = 0
	var failed: int = 0
	var wanted: String = "".join(OS.get_cmdline_user_args())
	for file: String in DirAccess.get_files_at("res://tests"):
		if wanted != "" and not wanted in file:
			continue
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			total += 1
			failed += 1
			print("FAIL %s: does not compile" % file)
			continue
		for method: Dictionary in script.get_script_method_list():
			var method_name: String = method["name"]
			if not method_name.begins_with("test_"):
				continue
			total += 1
			var case: TestCase = script.new()
			case.tree = self
			var errors_before: int = _errors.errors
			await case.call(method_name)
			if case.checks == 0:
				case.failures.append("no checks ran")
			if _errors.errors > errors_before:
				case.failures.append("engine errors were logged")
			if case.failures.is_empty():
				print("ok   %s.%s" % [file, method_name])
			else:
				failed += 1
				print("FAIL %s.%s: %s" % [file, method_name, "; ".join(case.failures)])
	print("%d tests, %d failed" % [total, failed])
	quit(1 if failed > 0 or total == 0 or _errors.errors > 0 else 0)
