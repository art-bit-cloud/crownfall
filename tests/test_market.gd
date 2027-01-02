extends TestCase
## What the gold is for: the reinforcement of the forge, the merchant, and the board that pays for missions.


func test_the_forge_takes_gold_and_stops_at_the_level() -> void:
	Session.reset()
	check(not Session.reinforce() and Session.forge == 0, "nothing without gold")
	Session.add_gold(150)
	var attack: float = Session.get_attack()
	check(Session.reinforce() and Session.gold == 60 and Session.forge == 1, "the first one costs 90")
	check(absf(Session.get_attack() / attack - 1.03) < 0.001, "3% stronger at level 1")
	Session.add_gold(1000)
	check(not Session.reinforce() and Session.gold == 1060, "one for each level, and no gold is lost")
	Session.level = 2
	check(Session.reinforce() and Session.gold == 930, "the second one costs 130")
	Session.reset()


func test_gold_is_worth_something_up_to_the_last_level() -> void:
	for level: int in range(1, Formulas.MAX_LEVEL):
		check(Formulas.forge_cost(level) > Formulas.forge_cost(level - 1), "each reinforcement costs more")
		check(Market.price(&"might", level + 1) >= Market.price(&"might", level), "and so do the tonics")
	check(Formulas.forge_change(0) == 0 and Formulas.forge_change(20) > 30000, "who paid the old price gets the difference")
	Session.reset()
	Session.from_data({"level": 20, "forge": 20, "gold": 10})
	check(Session.gold == 10 + Formulas.forge_change(20), "when the match is opened")
	var again: Dictionary = JSON.parse_string(JSON.stringify(Session.to_data()))
	var had: int = Session.gold
	Session.from_data(again)
	check(Session.gold == had, "and only once")
	Session.reset()


func test_the_smith_brings_an_old_item_to_the_level() -> void:
	Session.reset()
	Session.level = 10
	Session.add_gold(1000)
	var sword: ItemInstance = Session.inventory.equipped[ItemData.Slot.WEAPON]
	var attack: float = Session.get_attack()
	check(Session.can_revive(sword) and Session.revive(sword), "behind the level")
	check(Session.gold == 600 and sword.power == 136 and Session.get_attack() > attack, "paid, and stronger")
	check(not Session.revive(sword) and Session.gold == 600, "nothing more to do, and nothing is paid")
	Session.reset()


func test_the_closed_relic_is_of_the_level() -> void:
	Session.reset()
	check(not Session.buy(Market.RELIC) and Session.relic == null, "nothing without gold")
	Session.level = 12
	Session.add_gold(100000)
	for i: int in 60:
		var before: int = Session.gold
		check(Session.buy(Market.RELIC) and Session.relic != null, "it can always be bought")
		check(before - Session.gold >= Market.price(Market.RELIC, 12) - 200, "paid")
		if Session.relic.data.slot != ItemData.Slot.AMULET:
			var whole: float = Formulas.item_power(12, Session.relic.rarity, 1.0, ItemData.SHARE[Session.relic.data.slot])
			check(absf(Session.relic.power / whole - 1.0) < 0.07, "of the level of the hero")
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
		screen.rows[2 if screen is BoardScreen else mini(1, screen.rows.size() - 1)].pressed.emit()
		stack.back()
	check(Session.forge == 1 and Session.tonics == ([&"might"] as Array[StringName]), "forge and merchant")
	check(not &"leader" in Session.missions.open and Session.gold == 1000 - 90 - 60 + 80, "board")
	stack.queue_free()
	arena.queue_free()
	await wait_ticks(3)
	Session.reset()
