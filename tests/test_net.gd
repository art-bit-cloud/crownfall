extends TestCase
## The match on the net: what the server accepts, who sees whom, and how the hero of somebody else moves. The lines are real, on this computer.

const PORT: int = 24599
const NET: GDScript = preload("res://scripts/net.gd")

var _made: Array[Node] = []


## Another computer: the same rules, with a line of its own.
func _computer(title: String) -> Node:
	var root: Node = Node.new()
	root.name = title
	tree.root.add_child(root)
	tree.set_multiplayer(SceneMultiplayer.new(), root.get_path())
	var net: Node = NET.new()
	net.name = "Net"
	root.add_child(net)
	_made.append(root)
	return net


func _close() -> void:
	for root: Node in _made:
		root.get_node(^"Net").leave()
		var path: NodePath = root.get_path()
		root.queue_free()
		await tree.process_frame
		tree.set_multiplayer(null, path)
	_made.clear()


## In real time: the line does not follow the clock of the tests.
func _until(done: Callable) -> bool:
	var ends: int = Time.get_ticks_msec() + 4000
	while not done.call():
		if Time.get_ticks_msec() > ends:
			return false
		OS.delay_msec(4)
		await tree.process_frame
	return true


func _sheet(index: int) -> HeroSheet:
	return Session.sheet(Session.CLASSES[index])


func test_nicks() -> void:
	check(NET.clean_nick("  João  da Silva ") == "João da Silva", "accents and single spaces stay")
	check(NET.clean_nick("é") == "é", "one letter is enough")
	check(NET.clean_nick(" -_ ") == "", "only marks is no name")
	check(NET.clean_nick("[b]Rei\n\t") == "bRei", "marks leave: %s" % NET.clean_nick("[b]Rei\n\t"))
	check(NET.clean_nick("a".repeat(900)).length() == NET.NICK_MAX, "too long is cut")


func test_addresses() -> void:
	check(NET.read_address(" jogo.exemplo.com ") == ["jogo.exemplo.com", NET.PORT], "without a port")
	check(NET.read_address("10.0.0.2:7000") == ["10.0.0.2", 7000], "with a port")
	for bad: String in ["", "a b", "x:0", "x:99999", "x:y", "a:1:2"]:
		check(NET.read_address(bad)[1] == 0, "refuses '%s'" % bad)


func test_only_good_sheets_and_moments_pass() -> void:
	Session.reset()
	for index: int in Session.CLASSES.size():
		var data: Dictionary = _sheet(index).to_data()
		check(NET.clean_sheet(data) == data, "the sheet of %s passes whole" % Session.CLASSES[index].id)
	check(NET.clean_sheet({"level": []}).is_empty(), "a list as level")
	check(NET.clean_sheet({"weapon": {"rarity": "x"}}).is_empty(), "a word as rarity")
	check(NET.clean_sheet({"class": "a".repeat(9000)}).is_empty(), "too big")
	check(NET.clean_sheet({"class": "?", "weapon": null})["weapon"] != null, "nobody has empty hands")
	check(NET.is_good_moment(PackedFloat32Array([1, 0, 0, 1000, 0, 1, 0, 0, 1])), "a good moment")
	check(not NET.is_good_moment(PackedFloat32Array([1, NAN, 0, 0, 0, 1, 0, 0, 1])), "not a number")
	check(not NET.is_good_moment(PackedFloat32Array([1, 9e9, 0, 0, 0, 1, 0, 0, 1])), "too far")
	check(not NET.is_good_moment(PackedFloat32Array([1, 0])), "too short")
	check(NET.is_good_deed(PackedFloat32Array([1, 12, 0.5, -1])), "a good deed")
	for bad: Array in [[1, 12, 0.5], [1, NAN, 0, 0], [1, 31, 0, 0], [1, -1, 0, 0], [1, 0, 0, 900]]:
		check(not NET.is_good_deed(PackedFloat32Array(bad)), "refuses %s" % [bad])


func test_two_people_meet_and_part() -> void:
	Session.reset()
	var server: Node = _computer("Server")
	var ana: Node = _computer("Ana")
	var bia: Node = _computer("Bia")
	check(server.serve(PORT) == OK, "the door opens")
	ana.call_server("127.0.0.1", PORT, "Ana")
	check(await _until(ana.is_on), "Ana is in")
	ana.show_sheet(_sheet(0))
	bia.call_server("127.0.0.1", PORT, "Bia")
	check(await _until(bia.is_on), "Bia is in")
	check(ana.seat != bia.seat, "each one is born in a place")
	await _until(func() -> bool: return not server.guests.values()[0].sheet.is_empty())
	check(ana.guests.is_empty() and bia.guests.is_empty(), "nobody is seen before being in the square")
	bia.show_sheet(_sheet(2))
	check(await _until(func() -> bool: return ana.guests.size() == 1 and bia.guests.size() == 1), "they see each other")
	if ana.guests.size() == 1 and bia.guests.size() == 1:
		check(ana.guests.values()[0].nick == "Bia" and bia.guests.values()[0].nick == "Ana", "with the names")
		check(ana.guests.values()[0].sheet["class"] == String(Session.CLASSES[2].id), "with the class")
	var heard: Array[PackedFloat32Array] = []
	var own: Array[int] = []
	bia.guest_moved.connect(func(_number: int, moment: PackedFloat32Array) -> void: heard.append(moment))
	ana.guest_moved.connect(func(number: int, _moment: PackedFloat32Array) -> void: own.append(number))
	var sent: PackedFloat32Array = PackedFloat32Array([1.5, 3, 0, 1007, 0.5, 1, 0, 2, 0.5])
	check(await _until(func() -> bool:
		ana.tell(sent)
		return not heard.is_empty()), "the moments arrive")
	check(not heard.is_empty() and heard[0] == sent, "as they were sent")
	check(own.is_empty(), "and nobody hears himself")
	var deeds: Array[PackedFloat32Array] = []
	bia.guest_acted.connect(func(_number: int, deed: PackedFloat32Array) -> void: deeds.append(deed))
	ana.tell_deed(PackedFloat32Array([1, 99, 0, 0]))
	var blow: PackedFloat32Array = PackedFloat32Array([1.5, 11, 0.5, 4])
	for i: int in NET.MOST_DEEDS * 3:
		ana.tell_deed(blow)
	check(await _until(func() -> bool: return deeds.size() >= NET.MOST_DEEDS - 1), "the blows arrive")
	check(not deeds.is_empty() and deeds[0] == blow and deeds.size() <= NET.MOST_DEEDS, "only the good ones, and not without end: %d" % deeds.size())
	ana.leave()
	check(await _until(func() -> bool: return bia.guests.is_empty()), "who leaves disappears")
	check(await _until(func() -> bool: return server.guests.size() == 1), "and gives the place back")
	await _close()


func test_who_does_not_fit_hears_why() -> void:
	var server: Node = _computer("Server")
	server.serve(PORT)
	var first: Node = _computer("First")
	first.call_server("127.0.0.1", PORT, "Rei")
	await _until(first.is_on)
	var whys: Array[StringName] = []
	var second: Node = _computer("Second")
	second.lost.connect(func(why: StringName) -> void: whys.append(why))
	second.call_server("127.0.0.1", PORT, "rei")
	await _until(func() -> bool: return whys.size() == 1)
	second.call_server("127.0.0.1", PORT, "x")
	await _until(func() -> bool: return whys.size() == 2)
	for i: int in NET.MOST_PLAYERS - 1:
		var more: Node = _computer("More%d" % i)
		more.call_server("127.0.0.1", PORT, "Mais %d" % i)
		check(await _until(more.is_on), "number %d fits" % (i + 2))
	second.call_server("127.0.0.1", PORT, "Sobra")
	await _until(func() -> bool: return whys.size() == 3)
	check(whys == [&"NET_NICK_TAKEN", &"NET_BAD_NICK", &"NET_FULL"], "the reasons: %s" % [whys])
	first.lost.connect(func(why: StringName) -> void: whys.append(why))
	server.leave()
	await _until(func() -> bool: return whys.size() == 4)
	check(whys.back() == &"NET_FELL" and not first.is_on(), "when the server ends, everybody knows")
	await _close()


## Every class: walks behind the news, dodges once for each dodge, draws the weapon and stops when the news stop.
func test_the_hero_of_somebody_else() -> void:
	Session.reset()
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	tree.root.add_child(arena)
	for index: int in Session.CLASSES.size():
		var tag: String = Session.CLASSES[index].id
		var guest: GuestHero = GuestHero.make("Ana", _sheet(index), arena.effects)
		arena.add_child(guest)
		check(guest.hero == Session.CLASSES[index], "%s has the class of the sheet" % tag)
		var dodged: int = 0
		var before: Player.State = guest.state
		var most: float = 0.0
		var last: Vector3 = Vector3.INF
		for tick: int in 180:
			var time: float = tick / 60.0
			if tick % 3 == 0 and tick < 120:
				guest.hear(PackedFloat32Array([time, time * 6.0, 0.05, 6.0, -PI * 0.5, 1.0, 1.0 if tick > 90 else 0.0, 1.0 if tick >= 30 else 0.0, 1]))
			await wait_ticks(1)
			if last != Vector3.INF:
				most = maxf(most, last.distance_to(guest.global_position))
			last = guest.global_position
			if guest.state == Player.State.DODGE and before != guest.state:
				dodged += 1
			before = guest.state
			if tick == 100:
				check(absf(guest.global_position.x - (time - GuestHero.BEHIND) * 6.0) < 0.6, "%s is a moment behind: %.2f at %.2f" % [tag, guest.global_position.x, time * 6.0])
		check(dodged == 1, "%s dodges once, not %d" % [tag, dodged])
		check(most < 0.25, "%s goes without jumps: %.2f in a tick" % [tag, most])
		check(guest.is_armed, "%s draws" % tag)
		check(guest.visual.visible and is_zero_approx(guest.visual.position.y), "%s is seen after the dodge" % tag)
		check(guest.velocity.length() < 0.1, "%s stops with the news" % tag)
		guest.queue_free()
	arena.queue_free()
	await tree.process_frame


## Every blow, ability and second part of every class happens here as a picture: it ends, leaves him whole and in sight, and hurts nobody.
func test_the_blows_of_somebody_else_hurt_nobody() -> void:
	Session.reset()
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	tree.root.add_child(arena)
	var enemy: Enemy = arena.spawn_enemy(Vector3(0, 0.05, 3.0))
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	for index: int in Session.CLASSES.size():
		var hero: HeroClass = Session.CLASSES[index]
		var guest: GuestHero = GuestHero.make("Ana", _sheet(index), arena.effects)
		arena.add_child(guest)
		var codes: Array[int] = [Net.POTION]
		for blow: AttackData in hero.combo + hero.skills():
			codes.append(GuestHero.code_of(hero, blow))
			check(GuestHero.attack_of(hero, codes.back()) == blow, "%s: the number says which blow" % hero.id)
			if blow.second != null:
				codes.append(GuestHero.code_of(hero, blow.second))
				check(GuestHero.attack_of(hero, codes.back()) == blow.second, "%s: also the second part" % hero.id)
		check(GuestHero.attack_of(hero, 9) == null and GuestHero.attack_of(hero, 19) == null, "%s: a blow that is not there" % hero.id)
		var tick: int = 0
		for code: int in codes:
			var begins: int = tick + 6
			var began: bool = false
			var is_over: bool = false
			while tick < begins + 260 and not is_over:
				var time: float = tick / 60.0
				if tick % 3 == 0:
					guest.hear(PackedFloat32Array([time, 0.0, 0.05, 5.0, 0.0, 0.0, 1.0, 0.0, 1]))
				if tick == begins:
					guest.hear_deed(PackedFloat32Array([time, code, 0.0, 2.0]))
				await wait_ticks(1)
				tick += 1
				began = began or guest.state == Player.State.ATTACK
				is_over = tick > begins + 30 and guest.state == Player.State.MOVE
			check(began == (code != Net.POTION) and is_over, "%s: blow %d begins and ends" % [hero.id, code])
			check(guest.visual.visible and guest.global_position.distance_to(Vector3(0, 0.05, 5)) < 0.1, "%s: seen in his place after blow %d" % [hero.id, code])
		guest.queue_free()
		await wait_ticks(2)
	check(enemy.health.health == enemy.health.max_health, "nobody is hurt by a picture")
	arena.queue_free()
	await tree.process_frame


## The whole game against a server: the menu, the square with somebody else, a pause that stops nobody, the hunt together and the fall of the server.
func test_the_game_in_a_match() -> void:
	var folder: String = "user://test_net_saves"
	DirAccess.make_dir_recursive_absolute(folder)
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	var folder_before: String = Session.store.folder
	var options_before: String = Settings.file
	Session.store.folder = folder
	Settings.file = folder.path_join("options.cfg")
	var server: Node = _computer("Server")
	server.serve(PORT)
	var bia: Node = _computer("Bia")
	bia.call_server("127.0.0.1", PORT, "Bia")
	await _until(bia.is_on)
	bia.show_sheet(_sheet(2))
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(main)
	await wait_ticks(10)
	var screen: OnlineScreen = main.online_screen
	main.screens.open(screen)
	screen._nick.text = "-"
	screen._address.text = "127.0.0.1:%d" % PORT
	screen._call()
	check(Net.phase == Net.Phase.OFF, "a bad nick does not even call")
	screen._nick.text = "bia"
	screen._call()
	await _until(func() -> bool: return Net.phase == Net.Phase.OFF)
	check(screen._news.text == "NET_NICK_TAKEN" and not screen._enter.disabled, "the screen says why and lets try again")
	screen._nick.text = "Ana"
	screen._call()
	check(await _until(Net.is_on), "Ana is in")
	check(main.screens.top() == main.class_screen, "without a save, she chooses a hero")
	main._begin_new(Session.CLASSES[1], BodyLook.new())
	check(await _until(func() -> bool: return main.is_in_square and not main._curtain.visible), "she is in the square")
	check(await _until(func() -> bool: return bia.guests.size() == 1 and Net.guests.size() == 1), "both know it")
	var guest: GuestHero = main._company.hero_of(Net.guests.keys()[0])
	bia.tell(PackedFloat32Array([1, 2, 0, 1008, 0, 0, 0, 0, 1]))
	check(await _until(func() -> bool: return guest.global_position.distance_to(Vector3(2, 0, 1008)) < 0.1), "Bia is where she says")
	main.screens.open(main.pause_menu)
	check(not tree.paused and not main.player.has_controls, "the pause stops only the own hero")
	main.screens.close_all()
	check(main.player.has_controls, "and gives it back")
	var hunt: int = Session.wave
	main._go_hunting()
	check(await _until(func() -> bool: return not main.is_in_square and not main._is_moving), "through the portal")
	check(not main.arena.spawns_waves and main.arena.alive_enemies() == 0 and Session.wave == hunt, "the place of the group, without packs, and the own hunt is the same")
	await wait_ticks(3)
	check(not guest.visible, "who stayed in the square is not seen")
	var near: Vector3 = main.player.global_position + Vector3(2, 0, 0)
	for i: int in 3:
		bia.tell(PackedFloat32Array([2 + i * 0.05, near.x, near.y, near.z, 0, 0, 1, 0, 1]))
		await _until(func() -> bool: return guest._moments.back()[0] >= 2 + i * 0.05 - 0.001)
	check(await _until(func() -> bool: return guest.visible and guest.global_position.distance_to(near) < 0.1), "who comes after is by her side")
	var heard: Array[PackedFloat32Array] = []
	bia.guest_acted.connect(func(_number: int, deed: PackedFloat32Array) -> void: heard.append(deed))
	main.player._start_attack(main.player.hero.skill, Vector3.RIGHT)
	check(await _until(func() -> bool: return heard.size() == 1), "her ability is told")
	check(not heard.is_empty() and int(heard[0][1]) == Net.SKILL and absf(heard[0][2] - ViewMath.facing_yaw(Vector3.RIGHT)) < 0.01, "which one and the way")
	main.screens.open(main.pause_menu)
	check(main.pause_menu._back.visible, "the pause has the way back")
	main.pause_menu.square_wanted.emit()
	check(await _until(func() -> bool: return main.is_in_square and not main._is_moving), "back in the square")
	main._go_hunting()
	check(await _until(func() -> bool: return not main.is_in_square and not main._is_moving), "out again")
	server.leave()
	check(await _until(func() -> bool: return main._company == null), "the server fell: the others are gone")
	check(await _until(func() -> bool: return main.is_in_square and not main._is_moving), "she is brought back to the square")
	check(not Net.is_on() and main.player.has_controls, "and she goes on alone")
	main.screens.open(main.pause_menu)
	check(tree.paused, "alone, the pause stops again")
	Session.is_saving = false
	Session.finish_saving()
	tree.paused = false
	main.queue_free()
	await tree.process_frame
	await _close()
	Net.leave()
	Session.reset()
	Session.store.folder = folder_before
	Settings.file = options_before
	Settings.nick = ""
	Settings.match_address = ""


func test_the_launcher_hands_over_the_nick() -> void:
	var file_before: String = Settings.file
	var nick_before: String = Settings.nick
	Settings.file = "user://launcher_nick_test.cfg"
	Settings.nick = "Antigo"
	Settings.take_nick(["--lab", "--nick=João da  Silva"])
	var saved: ConfigFile = ConfigFile.new()
	check(saved.load(Settings.file) == OK and saved.get_value("net", "nick") == "João da Silva", "the nick of the launcher is kept")
	Settings.take_nick(["--nick=a", "--nick="])
	check(Settings.nick == "João da Silva", "one that is no good changes nothing")
	DirAccess.remove_absolute(Settings.file)
	Settings.file = file_before
	Settings.nick = nick_before
