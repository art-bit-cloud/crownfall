class_name Formulas
extends RefCounted
## Every number formula of the game (GDD section 5). The only place that turns Power into stats.

const RARITY_MULT: Array[float] = [1.0, 1.12, 1.25, 1.4]
const MAX_LEVEL: int = 30
const POWER_GROWTH: float = 0.04
## What each reinforcement of the forge gives to the Power of all that he wears.
const FORGE_GROWTH: float = 0.02
## The health of a hero without armor, and how much each point of Power of the armor gives.
const BORN_HEALTH: float = 300.0
const ARMOR_HEALTH: float = 2.0
## The most that the sets and the attributes together take from a blow.
const MOST_RESIST: float = 0.30
## What the smith asks for each level of the hero to bring an old item to it.
const REVIVE_PRICE: int = 40
## How far beyond the hero an item may come from a strong enemy.
const ITEM_ABOVE: int = 2


static func item_level(hero_level: int, danger: int) -> int:
	return hero_level + 2 * (danger - 1)


## Of what an enemy with a level leaves.
static func spoil_level(hero_level: int, enemy_level: int) -> int:
	return clampi(enemy_level, 1, hero_level + ITEM_ABOVE)


static func revive_cost(level: int) -> int:
	return REVIVE_PRICE * level


## Grows by a share of the first level, and not on top of itself: with 30 levels the wild enemies would be left behind.
## share: the part of a whole item that this piece is.
static func item_power(level: int, rarity: int, quality: float, share: float = 1.0) -> int:
	return roundi(100.0 * (1.0 + POWER_GROWTH * (level - 1)) * RARITY_MULT[rarity] * quality * share)


## A level alone gives little: most of it is what was chosen beside the fire.
## trained: what the attributes give, see Build.
static func attack(level: int, weapon: int, forge: int, bonus: float = 0.0, trained: int = 0) -> float:
	return (2.0 * (level - 1) + trained + weapon * (1.0 + FORGE_GROWTH * forge)) * (1.0 + bonus)


static func max_health(level: int, armor: int, forge: int, bonus: float = 0.0, trained: int = 0) -> int:
	return roundi((BORN_HEALTH + 20.0 * (level - 1) + trained + ARMOR_HEALTH * armor * (1.0 + FORGE_GROWTH * forge)) * (1.0 + bonus))


## What an enemy of this level of the open world has beside one of the first level. It goes with a hero whose gear is of his level:
## the same number of blows from the first level to the last (docs/estudos/balanceamento.md, sums in tools/balance_sum.js).
static func wild_health(level: int) -> float:
	return (1.0 + 0.115 * (level - 1)) * pow(1.012, level - 1)


static func wild_harm(level: int) -> float:
	return (1.0 + 0.095 * (level - 1)) * pow(1.005, level - 1)


## A great boss of this level: about two minutes for a hero whose gear is of his level. After the twelfth, he also has what the attributes
## of the hero give at 10, 20 and 30.
static func boss_health(level: int) -> float:
	return 19000.0 * wild_health(level) * (1.0 + 0.016 * maxi(level - 12, 0))


## The heaviest blow of him: a third of the health of that same hero.
static func boss_harm(level: int) -> float:
	return 172.0 * wild_harm(level)


static func danger_health(danger: int) -> float:
	return 1.0 if danger <= 1 else 2.2 * pow(1.22, danger - 2)


static func danger_damage(danger: int) -> float:
	return 1.0 if danger <= 1 else 1.5 * pow(1.17, danger - 2)


static func xp_to_next(level: int) -> int:
	var step: int = mini(level, MAX_LEVEL) - 1
	return roundi((40.0 + 30.0 * step + 40.0 * step * step + 1.3 * step * step * step) / 10.0) * 10


## Between two of different levels, what multiplies the damage of the first one on the second.
static func level_edge(from: int, to: int) -> float:
	return clampf(1.0 + 0.04 * (from - to), 0.4, 1.6)


## A wild enemy much below the hero gives almost nothing, so that he has to go on to the next part of the world.
static func wild_xp(base: int, rank: int, level: int, hero_level: int) -> int:
	var over: int = hero_level - level
	var share: float = maxf(1.0 - 0.2 * (over - 2), 0.05) if over > 2 else 1.0 + 0.05 * clampi(-over, 0, 5)
	return maxi(roundi(base * MobRank.XP[rank] * (1.0 + 0.15 * (level - 1)) * share), 1)


static func wild_gold(base: int, rank: int, level: int) -> int:
	return maxi(roundi(base * MobRank.GOLD[rank] * (1.0 + 0.1 * (level - 1))), 1)


## The price of the next reinforcement, for who already has these.
static func forge_cost(forge: int) -> int:
	var next: int = forge + 1
	return roundi((60.0 + 22.0 * next + 2.2 * next * next) / 10.0) * 10


## What he paid beyond the price of now for the reinforcements of before the new prices: 100, and 30% more each time.
static func forge_change(forge: int) -> int:
	var change: int = 0
	for i: int in forge:
		change += floori(100.0 * pow(1.3, i)) - forge_cost(i)
	return change


## Coins alone never make a hero strong: one reinforcement for each level.
static func forge_limit(level: int) -> int:
	return level
