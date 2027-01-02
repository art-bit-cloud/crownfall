extends SceneTree
## How long the farm of the open world takes, with the real formulas, packs, rarities and pay.
## Usage: godot --headless --path . -s res://tests/sim_levels.gd -- [players]
##
## Assumptions, not measures: a weapon that the smith keeps at the level of the hero and a forge that takes the coins as they come, in front of
## the same hero who spends nothing. Fights as in sim_loot.gd (0.5 s per blow of 1.2 on 2 bodies, 60% of the time striking),
## 20 s from one pack to the next, a tenth of the time lost, and a world that goes up with the hero (WorldLevel).

const FIRST_LEVEL: int = 4
const WALK: float = 20.0
const LOST: float = 1.1
const BLOW: float = 1.2 * 2.0 * 0.6 / 0.5


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var players: int = int(options[0]) if options.size() > 0 else 40
	var hours: Array[float] = []
	var gold: Array[float] = []
	var kills: Array[float] = []
	for list: Array[float] in [hours, gold, kills]:
		list.resize(Formulas.MAX_LEVEL + 1)
	var forges: Array[float] = []
	var idle: Array[float] = []
	for list: Array[float] in [forges, idle]:
		list.resize(Formulas.MAX_LEVEL + 1)
	var packs: Array[Array] = []
	for pack: Array in Expedition.PACKS:
		packs.append((pack[2] as Array).map(func(scene: PackedScene) -> EnemyData:
			var enemy: Enemy = scene.instantiate()
			var data: EnemyData = enemy.data
			enemy.free()
			return data))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for player: int in players:
		rng.seed = player + 1
		var level: int = FIRST_LEVEL
		var xp: int = 0
		var turn: int = 0
		var purse: int = 0
		var forge: int = 0
		var weapon: int = 100
		while level < Formulas.MAX_LEVEL:
			var base: int = maxi(3, level - WorldLevel.BEHIND)
			var seconds: float = WALK
			var poor: float = WALK
			for data: EnemyData in packs[turn % packs.size()]:
				var its: int = mini(base + rng.randi_range(0, WorldAreas.SPREAD), Formulas.MAX_LEVEL)
				var rank: int = MobRank.roll(rng)
				var life: float = data.max_health * Formulas.wild_health(its) * MobRank.HEALTH[rank]
				seconds += life / (Formulas.attack(level, weapon, forge) * Formulas.level_edge(level, its) * BLOW)
				poor += life / (Formulas.attack(level, 100, 0) * Formulas.level_edge(level, its) * BLOW)
				xp += Formulas.wild_xp(data.xp, rank, its, level)
				var coins: int = Formulas.wild_gold(data.drops.gold, rank, its)
				gold[level] += coins
				purse += coins
				kills[level] += 1.0
			hours[level] += seconds * LOST / 3600.0
			idle[level] += poor * LOST / 3600.0
			if forge < Formulas.forge_limit(level) and purse >= Formulas.forge_cost(forge):
				purse -= Formulas.forge_cost(forge)
				forge += 1
			var whole: int = Formulas.item_power(level, mini(level / 8, Rarity.EPIC), 1.0)
			if whole >= weapon * 1.05 and purse >= Formulas.revive_cost(level) * 4:
				purse -= Formulas.revive_cost(level) * 4
				weapon = whole
			turn += 1
			while level < Formulas.MAX_LEVEL and xp >= Formulas.xp_to_next(level):
				xp -= Formulas.xp_to_next(level)
				forges[level] += forge
				level += 1
	var sum: float = 0.0
	var coins: float = 0.0
	print("level | minutes to the next | the same without spending | kills | forge | hours so far | gold so far")
	for level: int in range(FIRST_LEVEL, Formulas.MAX_LEVEL):
		sum += hours[level] / players
		coins += gold[level] / players
		print("%5d | %6.1f | %6.1f | %5.0f | %4.1f | %5.2f | %7.0f" % [level, hours[level] * 60.0 / players, idle[level] * 60.0 / players, kills[level] / players, forges[level] / players, sum, coins])
	quit()
