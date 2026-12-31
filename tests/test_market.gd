extends TestCase
## What the gold is for: the reinforcement of the forge, the merchant, and the board that pays for missions.


func test_the_forge_takes_gold_and_stops_at_the_level() -> void:
	Session.reset()
	check(not Session.reinforce() and Session.forge == 0, "nothing without gold")
	Session.add_gold(150)
	var attack: float = Session.get_attack()
	check(Session.reinforce() and Session.gold == 70 and Session.forge == 1, "the first one costs 80")
	check(absf(Session.get_attack() / attack - 1.02) < 0.001, "2% stronger at level 1")
	Session.add_gold(1000)
	check(not Session.reinforce() and Session.gold == 1070, "one for each level, and no gold is lost")
	Session.level = 2
	check(Session.reinforce() and Session.gold == 960, "the second one costs 110")
	Session.reset()


func test_an_old_match_gets_back_what_the_forge_asked_too_much() -> void:
	Session.reset()
	Session.level = 10
	Session.forge = 10
	Session.gold = 7
	var now: Dictionary = Session.to_data()
	var old: Dictionary = now.duplicate(true)
	old.erase("forge_price")
	Session.from_data(old)
	check(Session.forge == 10 and Session.gold == 7 + 4258 - 2660, "the difference comes back, got %d" % Session.gold)
	Session.from_data(Session.to_data())
	check(Session.gold == 7 + 4258 - 2660, "and only once")
	Session.from_data(now)
	check(Session.gold == 7, "a match of now gets nothing")
	Session.reset()


func test_the_tonics_last_one_way_out() -> void:
	Session.reset()
	Session.add_gold(500)
	var attack: float = Session.get_attack()
	var life: int = Session.get_max_health()
	check(Session.buy(&"might") and Session.buy(&"vigor") and Session.buy(&"wisdom") and Session.gold == 330, "bought")
	check(not Session.buy(&"might") and Session.gold == 330, "not twice")
	check(Session.get_attack() > attack * 1.11 and Session.get_max_health() > life * 1.14, "they work")
	Session.add_xp(10)
	check(Session.xp == 12, "more experience")
	Session.end_way_out()
	check(Session.get_attack() == attack and Session.get_max_health() == life, "and they go away")
	Session.reset()


func test_no_more_than_three_spare_potions() -> void:
	Session.reset()
	Session.add_gold(500)
	for i: int in 5:
		Session.buy(Market.POTION)
	check(Session.spare_potions == 3 and Session.gold == 410, "three, and only three are paid")
	Session.end_way_out()
	check(Session.spare_potions == 3, "they stay until they are used")
	Session.reset()


func test_a_spare_potion_is_used_while_the_own_recharges() -> void:
	Session.reset()
	Session.spare_potions = 1
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	tree.root.add_child(arena)
	await wait_ticks(5)
	var player: Player = arena.player
	player.health.damage(floori(player.health.max_health * 0.9))
	player._drink()
	check(Session.spare_potions == 1 and player.potion_ticks > 0, "his own goes first")
	player._drink()
	check(Session.spare_potions == 1, "two quick taps do not waste it")
	player.health.damage(floori(player.health.health * 0.5))
	await wait_ticks(Player.SPARE_GAP + 2)
	var before: int = player.health.health
	player._drink()
	check(Session.spare_potions == 0 and player.health.health > before, "then the spare one")
	arena.queue_free()
	await wait_ticks(3)
	Session.reset()


func test_the_board_pays_once_and_brings_another() -> void:
	Session.reset()
	var board: Missions = Session.missions
	check(board.open == ([&"packs", &"leader", &"slay"] as Array[StringName]), "three to begin")
	check(Session.claim_mission(&"leader").is_empty() and Session.gold == 0, "nothing before it is done")
	Session.note_mission(&"leader")
	Session.note_mission(&"leader")
	check(board.is_done(&"leader") and board.done[&"leader"] == 1, "it counts up to what is asked")
	check(Session.claim_mission(&"leader")["gold"] == 80 and Session.gold == 80, "it pays")
	check(board.open.size() == 3 and not &"leader" in board.open and board.open[1] == &"battle", "another one comes")
	check(Session.claim_mission(&"leader").is_empty() and Session.gold == 80, "only once")
	Session.reset()


func test_everything_is_in_the_save() -> void:
	Session.reset()
	Session.add_gold(400)
	Session.reinforce()
	Session.buy(&"vigor")
	Session.buy(Market.POTION)
	Session.note_mission(&"packs")
	var data: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	Session.reset()
	Session.from_data(data)
	check(Session.forge == 1 and Session.tonics == ([&"vigor"] as Array[StringName]) and Session.spare_potions == 1, "what was bought")
	check(Session.missions.done.get(&"packs", 0) == 1 and Session.missions.open.size() == 3, "and the missions")
	Session.from_data({"level": 3, "forge": 99, "tonics": ["x", 4], "spare_potions": 50, "missions": {"open": ["x", "slay", "slay"], "done": {"slay": 900}}})
	check(Session.forge == 3 and Session.tonics.is_empty() and Session.spare_potions == 3, "nonsense is brought back to the limits")
	check(Session.missions.open.size() == 3 and Session.missions.is_done(&"slay"), "and the board is always full")
	Session.reset()


func test_the_smith_revives_what_was_left_behind() -> void:
	Session.reset()
	Session.choose(Session.CLASSES[0])
	var sword: ItemInstance = Session.inventory.equipped[ItemData.Slot.WEAPON]
	check(not Session.can_revive(sword), "nothing to do in what is of his level")
	Session.level = 10
	var before: int = sword.power
	check(Session.can_revive(sword) and not Session.revive(sword) and sword.power == before, "without coins, nothing")
	Session.gold = 500
	check(Session.revive(sword) and Session.gold == 100, "forty for each level")
	check(sword.power == Formulas.item_power(10, sword.rarity, 1.0) and sword.power > before, "the Power of his level")
	check(not Session.can_revive(sword) and not Session.revive(sword) and Session.gold == 100, "only once")
	var strong: ItemInstance = ItemInstance.new(sword.data, sword.rarity, 5000)
	check(not Session.can_revive(strong) and strong.revived_power(10) == 5000, "it never takes Power away")
	var screen: ForgeScreen = ForgeScreen.new()
	tree.root.add_child(screen)
	screen.opened()
	check(screen.rows.size() == 4, "the reinforcement and the three pieces of armor, got %d" % screen.rows.size())
	Session.gold = 400
	screen._do(2)
	check(Session.gold == 0 and not Session.can_revive(Session.inventory.equipped[ItemData.Slot.HELM]) and Session.can_revive(Session.inventory.equipped[ItemData.Slot.ARMOR]), "each row is of its piece")
	screen.queue_free()
	await wait_ticks(1)
	Session.reset()


func test_the_screens_do_what_they_say() -> void:
	Session.reset()
	Session.add_gold(1000)
	Session.note_mission(&"leader")
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	tree.root.add_child(arena)
	var stack: ScreenStack = ScreenStack.new()
	stack.effects = arena.effects
	tree.root.add_child(stack)
	for screen: SquareScreen in [ForgeScreen.new(), MarketScreen.new(), BoardScreen.new()] as Array[SquareScreen]:
		screen.effects = arena.effects
		stack.add_child(screen)
		stack.open(screen)
		await wait_ticks(2)
		check(stack.get_viewport().gui_get_focus_owner() == screen.rows[0], "the first row has the focus")
		# on the board, after the contract of the bishop and the first mission
		screen.rows[2 if screen is BoardScreen else int(screen is MarketScreen)].pressed.emit()
		stack.back()
	check(Session.forge == 1 and Session.tonics == ([&"might"] as Array[StringName]), "forge and merchant")
	check(not &"leader" in Session.missions.open and Session.gold == 1000 - 80 - 60 + 80, "board")
	stack.queue_free()
	arena.queue_free()
	await wait_ticks(3)
	Session.reset()
