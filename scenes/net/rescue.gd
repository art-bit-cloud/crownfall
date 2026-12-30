class_name Rescue
extends Node
## In a match, who falls stays on the ground until somebody stands near for a while, or until there is nobody left to fight.
## Only with everybody on the ground the hunt is over. Each computer counts for itself what it sees, and only its own hero stands up by it.

const RISE_TICKS: int = 150
const REACH: float = 2.8
const SHARE: float = 0.5

var company: Company
var arena: Arena

## By the instance, because somebody may leave the match while he is on the ground.
var _parts: Dictionary[int, int] = {}
var _marks: Dictionary[int, FallenMark] = {}


func part_of(who: Player) -> float:
	return minf(float(_parts.get(who.get_instance_id(), 0)) / RISE_TICKS, 1.0)


func _physics_process(_delta: float) -> void:
	var heroes: Array[Player] = _who_is_here()
	var standing: Array[Player] = heroes.filter(func(hero: Player) -> bool: return not hero.is_dead())
	var fallen: Array = heroes.filter(func(hero: Player) -> bool: return hero.is_dead()).map(func(hero: Player) -> int: return hero.get_instance_id())
	for who: int in _parts.keys():
		if not fallen.has(who):
			_forget(who)
	var is_calm: bool = arena.alive_enemies() == 0
	for hero: Player in heroes:
		if hero.is_dead():
			_help(hero, standing, is_calm)
	arena.is_waited_for = _parts.has(arena.player.get_instance_id()) and not standing.is_empty()
	arena.have_all_fallen = standing.is_empty() and heroes.size() > 1
	arena.help_part = part_of(arena.player)
	if arena.is_waited_for and arena.help_part >= 1.0:
		arena.player.rise_again(SHARE)


func _who_is_here() -> Array[Player]:
	var heroes: Array[Player] = []
	if arena.is_away():
		return heroes
	heroes.append(arena.player)
	for guest: GuestHero in company.heroes():
		if HuntHost.is_in_hunt(guest.global_position):
			heroes.append(guest)
	return heroes


func _help(hero: Player, standing: Array[Player], is_calm: bool) -> void:
	var who: int = hero.get_instance_id()
	if not _parts.has(who):
		_parts[who] = 0
		if hero is GuestHero:
			arena.ally_fell.emit((hero as GuestHero).nick)
			_marks[who] = FallenMark.new()
			hero.add_child(_marks[who])
	var is_helped: bool = not standing.is_empty() and (is_calm
			or standing.any(func(other: Player) -> bool: return other.global_position.distance_to(hero.global_position) < REACH))
	_parts[who] = clampi(_parts[who] + (1 if is_helped else -1), 0, RISE_TICKS)
	if _marks.has(who):
		_marks[who].part = part_of(hero)
		_marks[who].visible = not standing.is_empty()


func _forget(who: int) -> void:
	_parts.erase(who)
	if _marks.has(who):
		if is_instance_valid(_marks[who]):
			_marks[who].queue_free()
		_marks.erase(who)
