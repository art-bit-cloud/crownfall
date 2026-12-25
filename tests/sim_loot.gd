extends SceneTree
## Simulates thousands of players through the loops of the game with the real loot rules (GDD section 7).
## Usage: godot --headless --path . -s res://tests/sim_loot.gd -- [players]
##
## Same assumptions as the GDD: better items are equipped at once, no crits, abilities or deaths, and
## fights take 0.5 s per blow with 2 enemies hit by each one, 60% of the time striking.
## Every loop has three elites and ends with the boss, which only count for their items.
## Not included yet: chests, gold upgrades and cards (M5 to M7).

const LOOPS: int = 5
const KILLS: Array[int] = [59, 56]
const SECONDS_PER_BLOW: float = 0.5
const TARGETS_PER_BLOW: float = 2.0
const TIME_STRIKING: float = 0.6


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var players: int = int(options[0]) if options.size() > 0 else 4000
	var catalog: ItemCatalog = load("res://data/item_catalog.tres")
	var table: DropTable = load("res://data/loot/common.tres")
	var elite: DropTable = load("res://data/loot/elite.tres")
	var boss: DropTable = load("res://data/loot/boss.tres")
	var stats: Array[Dictionary] = []
	for loop: int in LOOPS:
		stats.append({"items": 0, "better": 0, "wait": [] as Array[float], "level": 0, "minutes": 0.0, "blows": 0.0, "epic": 0, "legendary": 0})
	var longest_dry: int = 0
	for player: int in players:
		var inventory: Inventory = Inventory.new()
		inventory.equipped[ItemData.Slot.WEAPON] = ItemInstance.new(catalog.find(&"sword_balanced"), Rarity.COMMON, 100)
		var roller: LootRoller = LootRoller.new(catalog)
		roller.rng.seed = player + 1
		var level: int = 1
		var xp: int = 0
		for loop: int in LOOPS:
			var danger: int = loop + 1
			var kills: int = KILLS[mini(loop, 1)]
			var wait: float = 0.0
			var worst: float = 0.0
			var dry: int = 0
			for kill: int in kills:
				var third: float = float(kill) / kills
				var stretch: float = 1.0 if third < 0.4 else (1.4 if third < 0.7 else 1.8)
				var attack: float = Formulas.attack(level, inventory.equipped_power(0), inventory.equipped_power(2), 0)
				var blows: int = ceili(300.0 * stretch * Formulas.danger_health(danger) / attack)
				var seconds: float = blows * SECONDS_PER_BLOW / TARGETS_PER_BLOW / TIME_STRIKING
				stats[loop]["blows"] += float(blows) / kills
				stats[loop]["minutes"] += seconds / 60.0
				wait += seconds
				dry += 1
				var drops: Array[ItemInstance] = []
				var item: ItemInstance = roller.roll_kill(table, Formulas.item_level(level, danger), inventory)
				if item != null:
					drops.append(item)
					longest_dry = maxi(longest_dry, dry)
					dry = 0
				xp += 10
				while xp >= Formulas.xp_to_next(level):
					xp -= Formulas.xp_to_next(level)
					if level < Formulas.MAX_LEVEL:
						level += 1
					else:
						drops.append(roller.roll_item(Formulas.item_level(level, danger), inventory))
				if kill in [kills / 3, kills / 2, kills * 4 / 5]:
					drops.append_array(roller.roll_sure(elite, Formulas.item_level(level, danger), inventory))
				if kill == kills - 1:
					if loop == 0:
						roller.count_first_boss()
					drops.append_array(roller.roll_sure(boss, Formulas.item_level(level, danger), inventory))
				for drop: ItemInstance in drops:
					stats[loop]["items"] += 1
					stats[loop]["epic"] += 1 if drop.rarity == Rarity.EPIC else 0
					stats[loop]["legendary"] += 1 if drop.rarity == Rarity.LEGENDARY else 0
					if inventory.gain(drop) > 0:
						stats[loop]["better"] += 1
						worst = maxf(worst, wait)
						wait = 0.0
					inventory.add(drop)
					inventory.equip_best()
			(stats[loop]["wait"] as Array[float]).append(maxf(worst, wait))
			stats[loop]["level"] += level
	print("%d players. Longest run of kills without an item: %d" % [players, longest_dry])
	print("loop | items | better |  epic | legendary | longest wait, median / worst 10%% (s) | blows | level | fight (min)")
	for loop: int in LOOPS:
		var waits: Array[float] = stats[loop]["wait"]
		waits.sort()
		print("%4d | %5.1f | %6.1f | %5.2f | %9.2f | %5.0f / %5.0f | %5.1f | %5.1f | %5.1f" % [loop + 1, float(stats[loop]["items"]) / players,
				float(stats[loop]["better"]) / players, float(stats[loop]["epic"]) / players, float(stats[loop]["legendary"]) / players, waits[players / 2], waits[players * 9 / 10],
				stats[loop]["blows"] / players, float(stats[loop]["level"]) / players, stats[loop]["minutes"] / players])
	quit()
