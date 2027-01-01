class_name Build
extends RefCounted
## Where the hero put the points of his levels: one for each level, spent beside a fire of the open world.
## Each point gives a little, and the fifth and the tenth of a path change the way to play.

enum Path { EXECUTIONER, RUPTURE, BLOOD, WALL }

const KEYS: Array[String] = ["EXECUTIONER", "RUPTURE", "BLOOD", "WALL"]
const COLORS: Array[Color] = [Color(1.0, 0.72, 0.26), Color(0.55, 0.50, 1.0), Color(0.86, 0.17, 0.17), Color(0.60, 0.72, 0.82)]
const MOST: int = 10
const FIRST_GIFT: int = 5
## Coins for each level of the hero, to take all the points back.
const UNDO_GOLD: int = 40

const CRIT: float = 0.015
const WEAK_PART: float = 0.3
const WEAK_BONUS: float = 0.25
const CRIT_KILL_RECHARGE: float = 0.5
const RECHARGE: float = 0.025
const CLOSE_BONUS: float = 0.25
const RAGE: float = 0.02
const RAGE_PART: float = 0.5
const KILL_HEAL: float = 0.03
const LAST_HEAL: float = 0.25
const LAST_WAIT: int = 5400
const HEALTH: float = 0.03
const SOFTER: float = 0.12
const BLAST_REACH: float = 3.5
## Beside the attack of the hero.
const BLAST: float = 1.0

var points: Array[int] = [0, 0, 0, 0]


static func earned(level: int) -> int:
	return level - 1


func spent() -> int:
	return points[0] + points[1] + points[2] + points[3]


func left(level: int) -> int:
	return maxi(earned(level) - spent(), 0)


func has_first(path: Path) -> bool:
	return points[path] >= FIRST_GIFT


func has_last(path: Path) -> bool:
	return points[path] >= MOST


func add(path: Path, level: int) -> bool:
	if left(level) == 0 or points[path] >= MOST:
		return false
	points[path] += 1
	return true


func crit() -> float:
	return CRIT * points[Path.EXECUTIONER]


## What multiplies a blow. hero and enemy: the share of the health that each one still has.
func power(hero: float, enemy: float, closes: bool) -> float:
	var sum: float = 1.0
	if has_first(Path.EXECUTIONER) and enemy < WEAK_PART:
		sum += WEAK_BONUS
	if has_first(Path.RUPTURE) and closes:
		sum += CLOSE_BONUS
	if hero < RAGE_PART:
		sum += RAGE * points[Path.BLOOD]
	return sum


## What the abilities recharge beyond one tick, in each tick.
func recharge() -> float:
	return RECHARGE * points[Path.RUPTURE]


func health() -> float:
	return HEALTH * points[Path.WALL]


func to_data() -> Array:
	return points.duplicate()


## More points than the level gives, or something that makes no sense: all of them come back to be spent again.
static func from_data(data: Variant, level: int) -> Build:
	var made: Build = Build.new()
	if data is Array and data.size() == made.points.size():
		for i: int in data.size():
			made.points[i] = clampi(int(data[i]), 0, MOST) if data[i] is float or data[i] is int else 0
	return made if made.spent() <= earned(level) else Build.new()
