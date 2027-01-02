extends Node
## Writes a saved match that waits in the lobby with the first contract of the bishop on the board: the first king fell, level 4, and what he and the road give.
## Only for tools/jogar_bispo.ps1, which gives it a folder of its own. It refuses to write over a match.
## Usage: godot --headless --path . -s res://tools/play.gd -- quest_seed   (with another APPDATA)
## With "circus" after it, the match is after the bishop: level 14, with his part of the crown lit and the circus on the portal (tools/jogar_circo_no_jogo.ps1).
## With "haunt" after it, level 16, beside the last fire of the valley, where the fog of the haunted wood is open (tools/jogar_mata.ps1).
## With quest=church, inquisitor, catacomb or guard after it, the match waits at that part of the chapter of the bishop (tools/jogar_capitulo2.ps1).
## With "check" after it, opens that match, takes two pictures (build/captures/seed_menu.jpg, seed_lobby.jpg) and quits.


func _ready() -> void:
	if OS.get_cmdline_user_args().has("check"):
		_check()
		return
	if Session.has_save():
		print("SEED there is a match already")
		get_tree().quit()
		return
	Session.reset()
	Session.level = 4
	Session.gold = 150
	Session.campaign = Campaign.from_before()
	for gift: ItemInstance in [ItemInstance.make(Session.CATALOG.find(&"sword_light"), Rarity.UNCOMMON, 4), ItemInstance.make(Session.CATALOG.find(&"chest_steel"), Rarity.RARE, 6)]:
		Session.inventory.equipped[gift.data.slot] = gift
	var is_haunt: bool = OS.get_cmdline_user_args().has("haunt")
	if is_haunt or OS.get_cmdline_user_args().has("circus"):
		Session.level = HauntWalk.LEVEL if is_haunt else 14
		Session.gold = 1500
		Session.spare_potions = 2
		Session.campaign.fell(Campaign.BISHOP)
		Session.campaign.light(Campaign.BISHOP)
		Session.quest.step = QuestLine.STEPS.size()
		for id: StringName in [&"sword_light", &"chest_steel"]:
			var item: ItemInstance = ItemInstance.make(Session.CATALOG.find(id), Rarity.RARE, Session.level)
			Session.inventory.equipped[item.data.slot] = item
	if is_haunt:
		Session.campaign.rest_at = Vector2(28.0, 982.0) + Vector2(2.6, 1.6)
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("quest="):
			Session.quest.step = QuestLine.index_of(StringName(word.get_slice("=", 1)))
			Session.level = 5 + Session.quest.raised()
			Session.gold = 400
			for id: StringName in [&"sword_light", &"chest_steel"]:
				var item: ItemInstance = ItemInstance.make(Session.CATALOG.find(id), Rarity.RARE, Session.level)
				Session.inventory.equipped[item.data.slot] = item
	Session.is_saving = true
	Session.save_now()
	Session.finish_saving()
	Session.is_saving = false
	print("SEED written ", Session.has_save(), " attack ", Session.get_attack(), " life ", Session.get_max_health())
	get_tree().quit()


func _check() -> void:
	get_window().unfocusable = true
	get_tree().create_timer(60.0).timeout.connect(get_tree().quit)
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().create_timer(4.0).timeout
	await _shot("menu")
	Session.load_save()
	main._continue()
	while not main.is_in_square or main._curtain.visible:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	print("SEED level ", Session.level, " quest ", Session.quest.id(), " life ", main.player.health.max_health)
	await _shot("lobby")
	Session.is_saving = false
	get_tree().quit()


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/seed_%s.jpg" % title, 0.9)
