class_name Build
extends RefCounted
## What the hero became beside the fires: three improvements for each level, in four attributes. Each point gives a little, and at every
## tenth one of an attribute a perk changes the way to play. Who fights only with the body has no mana (HeroClass.has_mana): for him the
## attribute STATUS shortens the wait of the abilities instead.

enum Stat { LIFE, STRENGTH, MAGIC, STATUS }

const KEYS: Array[String] = ["LIFE", "STRENGTH", "MAGIC", "STATUS"]
const PER_LEVEL: int = 3
const MOST: int = 40
## Points between two perks.
const STEP: int = 10
## Coins for each level of the hero, to take all the points back.
const UNDO_GOLD: int = 40

const LIFE_HEALTH: int = 20
const STATUS_HEALTH: int = 5
const DAMAGE: int = 3
const EFFECT: float = 0.01
const STATUS_WAIT: float = 0.005

## Mana: what a hero without points has, what comes back in a second and with a common blow (shares of the whole), and what each key asks.
const MANA: int = 100
const STATUS_MANA: int = 2
const MANA_SECOND: float = 0.01
const MANA_BLOW: float = 0.02
const MANA_COSTS: Array[int] = [25, 35, 40, 80]

const POTION: float = 0.6
const REGAIN_TICKS: int = 180
const REGAIN_SHARE: float = 1.0 / 3.0
const SOFTER: float = 0.10
const SPARED_PART: float = 0.2

const FIRST_CRIT: float = 0.05
const SECOND_CRIT: float = 0.10
const LAST_BLOW: float = 0.3
const LAST_BLOW_MORE: float = 0.6
const LAST_BLOW_PUSH: float = 1.6
## Who dies in the last blow is thrown at whoever is behind him: metres, and damage beside the attack of the hero.
const THROW_REACH: float = 3.5
const THROW_DAMAGE: float = 1.0

const AFTER_SKILL: float = 0.5
const MENDING: float = 1.25
## The ability that comes back sooner and asks no mana: one in each so many. The strongest one never counts.
const FREE_EACH: int = 4
const FREE_WAIT: float = 0.5

const MORE_MANA: float = 1.25
const DODGE_MANA: float = 15.0
const SOONER: float = 0.8
const FULL_PART: float = 0.5
const FULL_BONUS: float = 0.2
## Without mana: ticks that the abilities lose, but not the strongest one.
const BLOW_SOONER: int = 30
const DODGE_SOONER: int = 60

var points: Array[int] = [0, 0, 0, 0]


static func earned(level: int) -> int:
	return (level - 1) * PER_LEVEL


static func sum(picks: Array[int]) -> int:
	var all: int = 0
	for one: int in picks:
		all += one
	return all


func spent() -> int:
	return sum(points)


func left(level: int) -> int:
	return maxi(earned(level) - spent(), 0)


## at: 10, 20, 30 or 40.
func has(stat: Stat, at: int) -> bool:
	return points[stat] >= at


## False, and nothing changes, when one of them has no room.
func add(picks: Array[int]) -> bool:
	for i: int in points.size():
		if picks[i] < 0 or points[i] + picks[i] > MOST:
			return false
	for i: int in points.size():
		points[i] += picks[i]
	return true


func health() -> int:
	return LIFE_HEALTH * points[Stat.LIFE] + STATUS_HEALTH * points[Stat.STATUS]


func damage(is_magic: bool) -> int:
	return DAMAGE * points[Stat.MAGIC if is_magic else Stat.STRENGTH]


func mana() -> int:
	return MANA + STATUS_MANA * points[Stat.STATUS]


## What multiplies how long an ability stuns, marks or strengthens.
func effect() -> float:
	return 1.0 + EFFECT * points[Stat.MAGIC]


## What multiplies the healing and the guards of the abilities.
func mending() -> float:
	return effect() * (MENDING if has(Stat.MAGIC, 30) else 1.0)


func potion(common: float) -> float:
	return POTION if has(Stat.LIFE, 10) else common


## Beside the chance that every hero has.
func crit(is_magic: bool, is_skill: bool, has_mana: bool) -> float:
	var more: float = 0.0
	if has(Stat.MAGIC, 10) and (is_magic or (is_skill and not has_mana)):
		more += FIRST_CRIT
	if not is_magic:
		more += (FIRST_CRIT if has(Stat.STRENGTH, 10) else 0.0) + (SECOND_CRIT if has(Stat.STRENGTH, 30) else 0.0)
	return more


## What multiplies the wait of an ability.
func wait(has_mana: bool) -> float:
	return (1.0 if has_mana else 1.0 - STATUS_WAIT * points[Stat.STATUS]) * (SOONER if has(Stat.STATUS, 30) else 1.0)


## What multiplies a blow. is_last: the one that ends the sequence. is_after_skill: the first common one after an ability.
## full: share of the mana that he has, or of the health for who has no mana.
func power(is_last: bool, is_after_skill: bool, full: float) -> float:
	var more: float = 1.0
	if is_last and has(Stat.STRENGTH, 20):
		more += LAST_BLOW_MORE if has(Stat.STRENGTH, 40) else LAST_BLOW
	if is_after_skill and has(Stat.MAGIC, 20):
		more += AFTER_SKILL
	if full > FULL_PART and has(Stat.STATUS, 40):
		more += FULL_BONUS
	return more


func to_data() -> Array:
	return points.duplicate()


## More points than the level gives, or something that makes no sense: all of them come back to be chosen again.
static func from_data(data: Variant, level: int) -> Build:
	var made: Build = Build.new()
	if data is Array and data.size() == made.points.size():
		for i: int in data.size():
			made.points[i] = clampi(int(data[i]), 0, MOST) if data[i] is float or data[i] is int else 0
	return made if made.spent() <= earned(level) else Build.new()
