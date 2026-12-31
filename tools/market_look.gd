extends Node
## Pictures of the forge, the merchant and the board, and of the missions beside the small map. Nothing is saved.
## Usage: tools/small.sh -s res://tools/play.gd -- market_look <tag> --film
## Pictures: build/captures/market_<tag>_<name>.jpg

var _main: Main
var _tag: String


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(75.0).timeout.connect(get_tree().quit)
	_tag = OS.get_cmdline_user_args()[1]
	Session.store.folder = "user://look_saves"
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_main)
	await _wait(0.5)
	Session.reset()
	Session.choose(Session.CLASSES[0])
	Session.campaign.fell(Campaign.FIRST_KING)
	Session.campaign.light(Campaign.FIRST_KING)
	_main._begin()
	await _until(func() -> bool: return _main.is_in_square and not _main._is_moving and not _main._curtain.visible)
	Session.level = 4
	Session.add_gold(430)
	Session.reinforce()
	Session.collect(ItemInstance.new(Session.CATALOG.items.filter(func(one: ItemData) -> bool: return one.slot == ItemData.Slot.ARMOR)[0], Rarity.RARE, 130))
	Session.equip_best()
	Session.buy(&"potion")
	Session.buy(&"might")
	Session.note_mission(&"packs")
	Session.note_mission(&"leader")
	for id: StringName in [&"forge", &"merchant", &"board"] as Array[StringName]:
		_main.player.respawn(_main.square.spot_point(id))
		_main.camera_rig.look_to_open(-_main.square.spot_view(id), Main.FIELD_PITCH)
		await _wait(1.2)
		if id == &"forge":
			await _shot("near")
		_main._use_spot()
		await _wait(1.6)
		await _shot(id)
		_main.screens.close_all()
	Session.quest.step = QuestLine.STEPS.size()
	Session.quest.go_dark(2)
	_main._ask_hunting()
	await _wait(0.8)
	await _shot("portal")
	_main.screens.close_all()
	Session.quest.go_dark(0)
	if OS.get_cmdline_user_args().has("--shops"):
		get_tree().quit()
		return
	_main._go_hunting()
	await _until(func() -> bool: return not _main._is_moving)
	await _wait(2.0)
	await _shot("world")
	var world: OpenWorld = _main.field
	for place: Array in [["leader", 5], ["east", 6], ["guardian", 8], ["deep", 9]]:
		var home: Vector2 = Expedition.PACKS[place[1]][0]
		world.prepare(home)
		_main.player.health.setup(1000000)
		_main.player.respawn(world.ground_point(home.x - 9.0, home.y))
		_main.camera_rig.look_to_open(Vector3.RIGHT, Main.FIELD_PITCH)
		await _wait(3.0)
		await _shot(place[0])
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(done: Callable) -> void:
	while not done.call():
		await get_tree().process_frame


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/market_%s_%s.jpg" % [_tag, title], 0.9)
