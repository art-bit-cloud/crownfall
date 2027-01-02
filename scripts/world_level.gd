class_name WorldLevel
extends RefCounted
## How strong the open world is now, and what it pays for it. It goes up by itself with the level of the hero, and never stays below
## what the story asks (QuestLine.enemy_level). So farming always pays: each level brings stronger enemies, more coins and more experience.

## The packs go from one level below the hero to one above him.
const BEHIND: int = 1


static func now() -> int:
	return of(Session.quest.enemy_level(), Session.level)


static func of(story: int, hero_level: int) -> int:
	return clampi(maxi(story, hero_level), 1, Formulas.MAX_LEVEL)


## For who has no level of his own (contracts, secrets, battles, kings): beside what he has when the hero comes out of the castle.
static func health() -> float:
	return Formulas.wild_health(now()) / Formulas.wild_health(QuestLine.FIRST_LEVEL)


static func harm() -> float:
	return Formulas.wild_harm(now()) / Formulas.wild_harm(QuestLine.FIRST_LEVEL)


static func gold(base: int) -> int:
	return roundi(base * Formulas.gold_growth(now()) / Formulas.gold_growth(QuestLine.FIRST_LEVEL))


static func xp(base: int) -> int:
	return roundi(base * Formulas.xp_growth(now()) / Formulas.xp_growth(QuestLine.FIRST_LEVEL))
