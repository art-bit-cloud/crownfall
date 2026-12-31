extends SceneTree
## Simulates thousands of players beating bosses, leaders and chests with the real loot rules (docs/ITENS.md).
## Usage: godot --headless --path . -s res://tests/sim_loot.gd -- [players]
## Each outing has one boss, four leaders and one chest, and gives one level.

const OUTINGS: int = 20
const LEADERS: int = 4


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var players: int = int(options[0]) if options.size() > 0 else 2000
	var catalog: ItemCatalog = load("res://data/item_catalog.tres")
	var elite: DropTable = load("res://data/loot/elite.tres")
	var boss: DropTable = load("res://data/loot/boss.tres")
	var chest: DropTable = load("res://data/loot/chest.tres")
	var better: Array[float] = []
	var kinds: Array[float] = []
	var sets: Array[float] = []
	for list: Array[float] in [better, kinds, sets]:
		list.resize(OUTINGS)
	var first_epic: Array[int] = []
	for player: int in players:
		var inventory: Inventory = Inventory.new()
		var roller: LootRoller = LootRoller.new(catalog)
		roller.rng.seed = player + 1
		var found: Dictionary[StringName, bool] = {}
		var epic_at: int = 0
		for outing: int in OUTINGS:
			var drops: Array[ItemInstance] = roller.roll(chest, outing + 1, inventory)
			for i: int in LEADERS:
				drops.append_array(roller.roll(elite, outing + 1, inventory))
			drops.append_array(roller.roll(boss, outing + 1, inventory))
			for drop: ItemInstance in drops:
				better[outing] += float(inventory.gain(drop) > 0 or not found.has(drop.data.id)) / players
				found[drop.data.id] = true
				if drop.rarity == Rarity.EPIC and epic_at == 0:
					epic_at = outing + 1
				inventory.add(drop)
				inventory.equip_best()
			kinds[outing] += float(found.size()) / players
			for armor_set: int in ItemData.ArmorSet.size():
				sets[outing] += float(ItemData.PIECES.all(func(slot: int) -> bool: return found.has(catalog.piece(armor_set, slot).id))) / players
		first_epic.append(epic_at if epic_at > 0 else OUTINGS + 1)
	first_epic.sort()
	print("%d players. First epic, median / worst 10%%: outing %d / %d" % [players, first_epic[players / 2], first_epic[players * 9 / 10]])
	print("outing | better or new | kinds found of %d | sets closed" % catalog.items.size())
	for outing: int in OUTINGS:
		print("%6d | %13.2f | %17.1f | %11.2f" % [outing + 1, better[outing], kinds[outing], sets[outing]])
	quit()
