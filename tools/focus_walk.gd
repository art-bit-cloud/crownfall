extends Node
## Presses the arrow down in the menus and writes who has the focus after each one.
## Usage: godot --headless --fixed-fps 60 --path . -s res://tools/play.gd -- focus_walk

const PRESSES: int = 9

var _main: Main


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	Session.store.folder = "user://focus_saves"
	Session.reset()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(40)
	await _walk("menu without a save")
	await _open(_main.class_screen.ask(Session.hero, func(_hero: HeroClass) -> void: pass), "classes")
	await _open(_main.body_screen.ask(Session.body_look, -1, &"BODY_SAVE", func(_look: BodyLook) -> void: pass), "body")
	Session.save_now()
	Session.finish_saving()
	_main.main_menu.opened()
	await _walk("menu with a save")
	_main.call(&"_begin")
	await _wait(40)
	_main.screens.open(_main.pause_menu)
	await _wait(5)
	await _walk("pause")
	await _open(_main.inventory_screen, "inventory, empty bag")
	for i: int in 9:
		Session.inventory.bag.append(ItemInstance.new(Session.CATALOG.items[i % Session.CATALOG.items.size()], i % 4, 3))
	await _open(_main.inventory_screen, "inventory, nine items")
	get_tree().quit()


func _open(screen: GameScreen, title: String) -> void:
	_main.screens.open(screen)
	await _wait(5)
	await _walk(title)
	_main.screens.back()
	await _wait(5)


func _walk(where: String) -> void:
	print("== ", where)
	_say("start")
	for i: int in PRESSES:
		await _tap(KEY_DOWN)
		_say("down %d" % (i + 1))
	for i: int in PRESSES:
		await _tap(KEY_UP)
		_say("up %d" % (i + 1))


func _say(what: String) -> void:
	var who: Control = get_viewport().gui_get_focus_owner()
	print("F ", what, ": ", "nobody" if who == null else "%s %s %s" % [who.get_class(), who.name if String(who.get("text")) == "" else who.get("text"), who.get_global_rect()])


func _tap(code: Key) -> void:
	for down: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await _wait(3)


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
