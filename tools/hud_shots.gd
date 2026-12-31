extends Node
## Pictures of the HUD in the real game: rest, damage, heal, guard, recharge, boss with the breach, item card, the seven classes, controller and square.
## Usage: godot --path . --windowed --resolution 1920x1080 --fixed-fps 60 -s res://tools/play.gd -- hud_shots --film [only=classes]
## With "--group only=fight": a fight beside an ally, both really striking and being struck.
## With "only=cross": the controller, holding the trigger, an ability, a weapon and an amulet, and the boss.
## With "only=flasks": each flask in the hand, seen from near.
## Pictures go to build/captures/hud_*.png. The numbers come from the game: nothing is written on the HUD by this file.

const GUARD: BuffData = preload("res://data/buffs/guard.tres")
const MIGHT: BuffData = preload("res://data/buffs/might.tres")
const HASTE: BuffData = preload("res://data/buffs/haste.tres")
const MEND: BuffData = preload("res://data/buffs/mend.tres")

var _main: Main


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	Session.is_saving = false
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	add_child(_main)
	_run()


func _run() -> void:
	var arena: Arena = _main.arena
	var player: Player = _main.player
	if _wants("fight"):
		await _fight()
		return
	if _wants("cross"):
		await _cross()
		return
	if _wants("flasks"):
		await _flasks()
		return
	arena.spawns_waves = false
	Session.choose(Session.CLASSES[0])
	Session.add_gold(474)
	while Session.level < 8:
		Session.add_xp(Formulas.xp_to_next(Session.level) - Session.xp)
	await _ticks(260)
	player.health.heal(99999)
	Session.add_xp(floori(Formulas.xp_to_next(Session.level) * 0.35))
	await _ticks(70)
	await _shot("1_exploracao")
	if not _wants("classes"):
		player.health.damage(floori(player.health.max_health * 0.45))
		await _ticks(12)
		await _shot("2_dano")
		await _ticks(90)
		player.status.share(MEND)
		await _ticks(35)
		await _shot("3_cura")
		await _ticks(60)
		for buff: BuffData in [GUARD, MIGHT, HASTE]:
			player.status.share(buff)
		await _ticks(40)
		await _shot("4_escudo")
		var skills: Array[AttackData] = player.hero.skills()
		for i: int in 4:
			player.skill_ticks[i] = floori(skills[i].cooldown_ticks * [0.3, 0.5, 0.8, 0.6][i])
		player.potion_ticks = floori(Player.POTION_COOLDOWN * 0.4)
		await _ticks(3)
		await _shot("5_recarga")
		player.skill_ticks.fill(1)
		await _ticks(6)
		await _shot("6_volta")
		arena.call(&"_spawn_king", player.global_position + _ahead() * 6.0)
		await _ticks(150)
		var king: King = _main.hud._king
		king.health.damage(floori(king.health.max_health * 0.4))
		king.breach.open(player.status, Breach.next_cast())
		_find(Rarity.RARE)
		await _ticks(60)
		await _shot("7_chefe")
		king.breach.close(player.status, Breach.next_cast())
		await _ticks(10)
		await _shot("8_brecha_quebra")
		for rarity: int in 4:
			_main.hud._card.clear()
			_find(rarity)
			await _ticks(40)
			await _shot("9_item_%d" % rarity)
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	for kind: HeroClass in Session.CLASSES:
		Session.choose(kind)
		player.health.heal(99999)
		await _ticks(45)
		await _shot("classe_%s" % kind.id)
	Settings.using_controller = true
	Settings.device_changed.emit()
	await _ticks(3)
	await _shot("controle")
	Settings.using_controller = false
	Settings.device_changed.emit()
	_main.hud.set_calm(true)
	await _ticks(3)
	await _shot("praca")
	get_tree().quit()


func _flasks() -> void:
	var player: Player = _main.player
	_main.arena.spawns_waves = false
	await _ticks(120)
	var eye: Camera3D = Camera3D.new()
	eye.fov = 40.0
	add_child(eye)
	for flask: int in 3:
		player.health.damage(floori(player.health.max_health * 0.3))
		player.skill_ticks.fill(300)
		player.chosen_flask = flask as Player.Flask
		await _tap(JOY_BUTTON_X)
		var front: Vector3 = player.get_facing().rotated(Vector3.UP, 0.5)
		eye.global_position = player.global_position + front * 2.2 + Vector3.UP * 1.6
		eye.look_at(player.global_position + Vector3.UP * 1.4)
		eye.make_current()
		await _ticks(14)
		await _shot("mao_%d" % flask)
		await _ticks(90)
	get_tree().quit()


func _cross() -> void:
	var arena: Arena = _main.arena
	var player: Player = _main.player
	arena.spawns_waves = false
	Session.add_gold(1474)
	for found: Array in [[&"sword_broad", Rarity.RARE, 180], [&"sword_light", Rarity.EPIC, 240], [&"amulet_heart", Rarity.RARE, 180], [&"amulet_medal", Rarity.EPIC, 220]]:
		var item: ItemInstance = ItemInstance.new(Session.CATALOG.find(found[0]), found[1], found[2])
		Session.collect(item)
		Session.equip(item)
	await _ticks(260)
	_main.hud._card.clear()
	await _shot("cruz_teclado")
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	await _ticks(70)
	await _shot("cruz_1_parado")
	await _pull(1.0)
	await _ticks(20)
	await _shot("cruz_2_segura")
	await _pull(0.0)
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	await _ticks(20)
	await _shot("cruz_3_arma")
	player.health.damage(floori(player.health.max_health * 0.45))
	for buff: BuffData in [GUARD, MIGHT]:
		player.status.share(buff)
	arena.call(&"_spawn_king", player.global_position + _ahead() * 6.0)
	await _ticks(60)
	await _pull(1.0)
	await _tap(JOY_BUTTON_Y)
	await _ticks(24)
	await _shot("cruz_4_usa")
	await _pull(0.0)
	await _tap(JOY_BUTTON_X)
	for flask: int in [1, 2]:
		await _ticks(50)
		await _tap(JOY_BUTTON_DPAD_DOWN)
		await _tap(JOY_BUTTON_X)
		await _ticks(24)
		await _shot("frasco_%d" % flask)
	await _ticks(60)
	await _tap(JOY_BUTTON_B)
	await _ticks(20)
	_find(Rarity.EPIC)
	await _ticks(30)
	await _shot("cruz_5_chefe")
	_main.screens.open(_main.pause_menu)
	for i: int in 60:
		await get_tree().process_frame
	await _shot("cruz_6_pausa")
	get_tree().quit()


func _pull(amount: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_TRIGGER_LEFT
	event.axis_value = amount
	Input.parse_input_event(event)
	await _ticks(3)


func _tap(button: JoyButton) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = is_pressed
		Input.parse_input_event(event)
		await _ticks(2)


func _fight() -> void:
	await _ticks(100)
	var player: Player = _main.player
	(_main.find_children("*", "GroupTrial", true, false)[0] as GroupTrial)._list.hide()
	for i: int in 14:
		_main.camera_rig.set(&"_yaw", deg_to_rad(-90.0))
		for is_pressed: bool in [true, false]:
			var event: InputEventAction = InputEventAction.new()
			event.action = [&"attack", &"attack", &"spin", &"attack", &"skill_2", &"attack", &"skill_4"][i % 7]
			event.pressed = is_pressed
			Input.parse_input_event(event)
			await _ticks(2)
		if i == 5:
			player.status.share(GUARD)
		await _ticks(26)
		await _shot("luta_%02d" % i)
	get_tree().quit()


func _wants(word: String) -> bool:
	return OS.get_cmdline_user_args().has("only=" + word)


func _ahead() -> Vector3:
	var way: Vector3 = -get_viewport().get_camera_3d().global_basis.z
	return Vector3(way.x, 0.0, way.z).normalized()


func _find(rarity: int) -> void:
	var data: ItemData = Session.CATALOG.options([ItemData.Slot.WEAPON, ItemData.Slot.ARMOR][rarity % 2], rarity)[0]
	var item: ItemInstance = ItemInstance.new(data, rarity, 200 + 60 * rarity)
	Session.inventory.bag.append(item)
	Session.item_found.emit(item, Session.inventory.gain(item))


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/captures/hud_%s.png" % title)


func _ticks(amount: int) -> void:
	for i: int in amount:
		await get_tree().physics_frame
		get_tree().paused = false
