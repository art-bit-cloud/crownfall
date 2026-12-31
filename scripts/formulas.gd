class_name Formulas
extends RefCounted
## Every number formula of the game (GDD section 5). The only place that turns Power into stats.

const RARITY_MULT: Array[float] = [1.0, 1.12, 1.25, 1.4]
const MAX_LEVEL: int = 10


static func item_level(hero_level: int, danger: int) -> int:
	return hero_level + 2 * (danger - 1)


static func item_power(level: int, rarity: int, quality: float) -> int:
	return roundi(100.0 * pow(1.10, level - 1) * RARITY_MULT[rarity] * quality)


static func attack(level: int, weapon: int, amulet: int, forge: int, bonus: float = 0.0) -> float:
	return (5.0 * (level - 1) + (weapon + 0.5 * amulet) * (1.0 + 0.03 * forge)) * (1.0 + bonus)


static func max_health(level: int, armor: int, amulet: int, forge: int, bonus: float = 0.0) -> int:
	return roundi((400.0 + 40.0 * (level - 1) + (armor + 0.5 * amulet) * (1.0 + 0.03 * forge)) * (1.0 + bonus))


## What an enemy of this level of the open world has beside one of the first level. The same as in the branch "niveis".
static func wild_health(level: int) -> float:
	return (1.0 + 0.05 * (level - 1)) * pow(1.02, level - 1)


static func wild_harm(level: int) -> float:
	return (1.0 + 0.07 * (level - 1)) * pow(1.01, level - 1)


static func danger_health(danger: int) -> float:
	return 1.0 if danger <= 1 else 2.2 * pow(1.22, danger - 2)


static func danger_damage(danger: int) -> float:
	return 1.0 if danger <= 1 else 1.5 * pow(1.17, danger - 2)


static func xp_to_next(level: int) -> int:
	return 40 + 30 * (level - 1) if level < MAX_LEVEL else 250


static func forge_cost(forge: int) -> int:
	return floori(100.0 * pow(1.3, forge))


## Coins alone never make a hero strong: one reinforcement for each level.
static func forge_limit(level: int) -> int:
	return level
