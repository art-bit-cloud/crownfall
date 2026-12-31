class_name GearPowers
extends RefCounted
## What the weapon, the sets and the amulets of the hero do in the fight (docs/ITENS.md). The hero tells it what happens and asks for
## what changes; the numbers of the attributes stay in Build.

const WARRIOR: StringName = &"warrior"
const SLAM: AttackData = preload("res://data/attacks/stun_slam.tres")
const CROWN: AttackData = preload("res://data/attacks/crown_fall.tres")

const ROSE: StringName = &"sword_rose"
const MOURNING: StringName = &"sword_mourning"
const OATH: StringName = &"sword_legendary"
const KNOT: StringName = &"amulet_knot"
const MEDAL: StringName = &"amulet_medal"
const TEAR: StringName = &"amulet_tear"
const SEAL: StringName = &"amulet_seal"
const HEART: StringName = &"amulet_heart"
const VOW: StringName = &"amulet_vow"
const SUN: StringName = &"amulet_sun"
const SILENCE: StringName = &"amulet_silence"

const THORN_DAMAGE: float = 1.0
const THORN_REACH: float = 2.5
const SPLIT_DAMAGE: float = 0.4
const OATH_TICKS: int = 720
const OATH_BLOWS: int = 3
const ASH_DAMAGE: float = 1.2
const FRESH_TICKS: int = 90
const FRESH_BONUS: float = 0.25
const THROWN_TICKS: int = 50
const THROWN_MOST: int = 3
const STEEL_HEALTH: float = 0.10
const SLAM_SOFTER: float = 0.5
const SLAM_MOST: int = 3
## A blow during the strike keeps the next one away only this long, so that three of them fit in it.
const SLAM_SAFE_TICKS: int = 6
const DRAGON_BONUS: float = 0.10
const EMBER_DAMAGE: float = 1.5
const KNOT_TICKS: int = 420
const ORB_HEAL: float = 0.15
const MEDAL_HEAL: float = 0.22
const TEAR_CRIT: float = 0.25
const MARK_TICKS: int = 240
const MARK_WAIT: int = 600
const VOW_BONUS: float = 0.15
const SUN_REACH: float = 6.0
const SUN_WAIT: int = 480
const SILENCE_HEAL: float = 0.007
const SILENCE_PART: float = 0.5
const STRUCK: StringName = &"was_struck"

const FEATHER: Color = Color(1.0, 0.90, 0.66)

static var _sized: Dictionary[Mesh, Mesh] = {}

## Off for whoever does not wear what is in the inventory.
var works: bool = true
## Blows of ash that are left.
var oath: int = 0
## Blows taken in the preparation of the slam.
var taken: int = 0
## Who has the mark of the heart.
var marked: Enemy

var _hero: Player
var _clock: int = 0
var _used: Array[int] = [-OATH_TICKS, -OATH_TICKS, -OATH_TICKS]
var _fresh_ticks: int = 0
var _fresh_blow: AttackData
var _thrown: Enemy
var _thrown_ticks: int = 0
var _bumped: Array[Enemy] = []
var _mark_ticks: int = 0
var _mark_wait: int = 0
var _mark_look: HeartMark
var _sun_wait: int = 0
var _silent_blow: int = -1
var _fire: OathFire
var _thorns: Array[RoseThorn] = []


func _init(hero: Player) -> void:
	_hero = hero


## The pictures of Vfx have one metre whatever the size of the particle. These ones obey it.
static func sized(particles: CPUParticles3D) -> CPUParticles3D:
	if not _sized.has(particles.mesh):
		var quad: QuadMesh = particles.mesh.duplicate()
		var paint: StandardMaterial3D = quad.material.duplicate()
		paint.billboard_keep_scale = true
		quad.material = paint
		_sized[particles.mesh] = quad
	particles.mesh = _sized[particles.mesh]
	return particles


func wears(id: StringName) -> bool:
	return works and Session.inventory.wears(id)


func has_two(armor_set: ItemData.ArmorSet) -> bool:
	return works and Session.inventory.pieces_of(armor_set) >= 2


## The third piece changes an ability, and only the warrior has them.
func has_three(armor_set: ItemData.ArmorSet) -> bool:
	return works and _hero.hero.id == WARRIOR and Session.inventory.pieces_of(armor_set) >= 3


func holds_sword(id: StringName) -> bool:
	return _hero.hero.id == WARRIOR and wears(id)


func forget() -> void:
	oath = 0
	taken = 0
	_used.fill(_clock - OATH_TICKS)
	_fresh_ticks = 0
	_fresh_blow = null
	_thrown = null
	_mark_wait = 0
	_sun_wait = 0
	_unmark()
	_put_out()
	for thorn: Variant in _thorns:
		if is_instance_valid(thorn):
			(thorn as RoseThorn).queue_free()
	_thorns.clear()


## One tick of the hero.
func tick() -> void:
	_clock += 1
	_fresh_ticks = maxi(_fresh_ticks - 1, 0)
	_mark_wait = maxi(_mark_wait - 1, 0)
	_sun_wait = maxi(_sun_wait - 1, 0)
	if oath > 0 and not holds_sword(OATH):
		oath = 0
		_put_out()
	if _mark_ticks > 0:
		_mark_ticks -= 1
		if _mark_ticks <= 0 or not is_instance_valid(marked) or not marked.is_alive():
			_unmark()
	if _thrown_ticks > 0:
		_thrown_ticks -= 1
		_bump()


## The dodge began: what comes after it may be harder.
func dodged() -> void:
	_fresh_ticks = Player.DODGE_TICKS + FRESH_TICKS


func began(attack: AttackData) -> void:
	taken = 0
	_fresh_blow = attack if _fresh_ticks > 0 and has_two(ItemData.ArmorSet.EAGLE) else null
	_fresh_ticks = 0
	var index: int = _hero.hero.skill_index(attack)
	if index < 0 or index >= _used.size() or not holds_sword(OATH):
		return
	_used[index] = _clock
	if _used.all(func(when: int) -> bool: return _clock - when < OATH_TICKS):
		_used.fill(_clock - OATH_TICKS)
		oath = OATH_BLOWS
		_put_out()
		_fire = OathFire.new(_hero)
		_hero.effects.add_child(_fire)


## The tick in which a blow starts to count, even on nobody.
func came_out(attack: AttackData, way: Vector3) -> void:
	var is_blow: bool = _hero.hero.combo.has(attack)
	if is_blow and attack == _hero.hero.combo.back() and holds_sword(MOURNING):
		MourningSplit.open(self, _hero, way)
	if is_blow and oath > 0:
		oath -= 1
		AshCut.throw(self, _hero, way, oath % 2 == 0)
		if oath == 0:
			_put_out()
		elif is_instance_valid(_fire):
			_fire.weaken(float(oath) / OATH_BLOWS)
	if attack == CROWN and has_three(ItemData.ArmorSet.DRAGON):
		CrownEmbers.open(self, _hero, way)
	if attack == SLAM and taken > 0:
		SteelAnswer.strike(_hero, _hero.global_position + way * attack.ahead, attack.radius, taken)


## Points of chance beside the ones of the build.
func crit(struck: Enemy) -> float:
	return TEAR_CRIT if struck != null and not struck.has_meta(STRUCK) and wears(TEAR) else 0.0


## An ability on who has the mark.
func is_certain(struck: Enemy, attack: AttackData) -> bool:
	return struck != null and struck == marked and _is_skill(attack)


## Beside the damage of the attack.
func more_damage(attack: AttackData) -> float:
	return float(taken) if attack == SLAM else 0.0


func power(attack: AttackData) -> float:
	var sum: float = 1.0
	if attack == _fresh_blow:
		sum += FRESH_BONUS
	if _is_skill(attack) and has_two(ItemData.ArmorSet.DRAGON):
		sum += DRAGON_BONUS
	if _hero.status.has(BuffData.Kind.GUARD) and wears(VOW):
		sum += VOW_BONUS
	return sum


func breach_ticks() -> int:
	return KNOT_TICKS if wears(KNOT) else Breach.OPEN_TICKS


func orb_heal() -> float:
	return MEDAL_HEAL if wears(MEDAL) else ORB_HEAL


func drank() -> void:
	if wears(SEAL):
		_hero.status.take(Player.OWN_GUARD, _hero.status, true)


## A blow that counted on somebody, dead or alive.
func landed(struck: Enemy, attack: AttackData, critical: bool, closed: bool, order: int) -> void:
	if struck == null:
		return
	var is_first: bool = not struck.has_meta(STRUCK)
	struck.set_meta(STRUCK, true)
	var where: Vector3 = struck.breast()
	if is_first and critical and wears(TEAR):
		_shards(where, Color(0.42, 0.20, 0.08), 16, 4.0)
	if attack == _fresh_blow and order < 3:
		_shards(where, FEATHER, 26, 5.0)
		_hero.effects.lamp(where, FEATHER, 2.2, 4.0, 0.2)
	if _is_skill(attack):
		if struck == marked:
			_hero.effects.play_at(&"guard_break", where)
			_shards(where, HeartMark.TINT, 34, 5.5)
			_unmark()
		_burst_thorn(struck)
	else:
		if attack == _hero.hero.combo.back() and struck.is_alive() and (struck == _hero.aimed_at() or (order == 0 and _hero.aimed_at() == null)) and holds_sword(ROSE):
			_plant(struck)
		if wears(SILENCE) and _silent_blow != _hero.blow_count and not _hero.is_dead() and _hero.health.health < _hero.health.max_health * SILENCE_PART:
			_silent_blow = _hero.blow_count
			_hero.heal(SILENCE_HEAL)
	if critical and _mark_wait == 0 and struck.is_alive() and wears(HEART):
		_mark(struck)
	if closed and _sun_wait == 0 and wears(SUN):
		_pass_breach(struck)


## The blade let go of this body, and it flies.
func threw(enemy: Enemy) -> void:
	if not has_three(ItemData.ArmorSet.EAGLE):
		return
	_thrown = enemy
	_thrown_ticks = THROWN_TICKS
	_bumped.clear()


func _is_preparing() -> bool:
	return _hero.is_preparing(SLAM) and has_three(ItemData.ArmorSet.STEEL)


## Before the damage counts. True when it belongs to the strike that is coming.
func softens(hit: Hit) -> bool:
	if not _is_preparing():
		return false
	hit.damage = roundi(hit.damage * SLAM_SOFTER)
	if taken < SLAM_MOST:
		taken += 1
		SteelAnswer.take(_hero, taken)
	return true


## A heavy blow that does not take him from his feet.
func stands(hit: Hit) -> bool:
	if _is_preparing():
		return true
	if not (hit.is_common and _hero.status.has(BuffData.Kind.GUARD) and wears(VOW)):
		return false
	_shards(_hero.global_position + Vector3.UP * 1.2, Color(0.30, 0.31, 0.38), 30, 4.5)
	return true


## A blow of an item: it comes from no attack, so it begins nothing else.
func hurt(enemy: Enemy, share: float, from: Vector3, push: float = 3.0) -> void:
	var way: Vector3 = Vector3(enemy.global_position.x - from.x, 0.0, enemy.global_position.z - from.z)
	way = way.normalized() if way.length() > 0.05 else _hero.get_facing()
	var edge: float = Formulas.level_edge(Session.level, enemy.fight_level) if enemy.fight_level > 0 else 1.0
	enemy.hurtbox.take(Hit.new(roundi(Session.get_attack() * share * _hero.status.power() * edge), way, push))


func enemies(near: Vector3, reach: float) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node: Node in _hero.get_tree().get_nodes_in_group(&"enemies"):
		var enemy: Enemy = node as Enemy
		if enemy != null and enemy.is_alive() and _flat(enemy.global_position, near) <= reach + enemy.hurtbox.body_radius and absf(enemy.global_position.y - near.y) < 2.5:
			found.append(enemy)
	return found


func _is_skill(attack: AttackData) -> bool:
	return not _hero.hero.combo.has(attack)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _plant(enemy: Enemy) -> void:
	_thorns.assign(_thorns.filter(func(old: Variant) -> bool: return is_instance_valid(old)))
	for old: RoseThorn in _thorns:
		if old.host == enemy:
			old.renew()
			return
	var thorn: RoseThorn = RoseThorn.new(enemy, _hero.effects, _hero.get_facing())
	_hero.effects.add_child(thorn)
	_thorns.append(thorn)


func _burst_thorn(enemy: Enemy) -> void:
	for thorn: Variant in _thorns:
		if not is_instance_valid(thorn) or (thorn as RoseThorn).host != enemy or not (thorn as RoseThorn).is_ready():
			continue
		_thorns.erase(thorn)
		var place: Vector3 = enemy.global_position
		(thorn as RoseThorn).burst(THORN_REACH)
		for other: Enemy in enemies(place, THORN_REACH):
			hurt(other, THORN_DAMAGE, place)
		return


## The first ones that the flying body touches get a breach.
func _bump() -> void:
	if not is_instance_valid(_thrown) or _bumped.size() >= THROWN_MOST:
		_thrown_ticks = 0
		_thrown = null
		return
	var body: Vector3 = _thrown.breast()
	for enemy: Enemy in enemies(Vector3(body.x, _thrown.global_position.y, body.z), 1.0):
		if enemy == _thrown or _bumped.has(enemy) or _bumped.size() >= THROWN_MOST or not _hero.open_breach(enemy):
			continue
		_bumped.append(enemy)
		_hero.effects.play_at(&"hit_heavy", body)
		_hero.effects.dust(enemy.global_position, enemy.global_position - _hero.global_position, 10)
		_hero.effects.shake(0.08)
		_shards(enemy.breast(), FEATHER, 22, 5.0)


func _mark(enemy: Enemy) -> void:
	_unmark()
	marked = enemy
	_mark_ticks = MARK_TICKS
	_mark_wait = MARK_WAIT
	_mark_look = HeartMark.new(enemy, MARK_TICKS / 60.0)
	_hero.effects.add_child(_mark_look)
	_hero.effects.play_at(&"might_land", enemy.breast())


func _unmark() -> void:
	marked = null
	_mark_ticks = 0
	if is_instance_valid(_mark_look):
		_mark_look.leave()
	_mark_look = null


func _pass_breach(from: Enemy) -> void:
	var best: Enemy = null
	for enemy: Enemy in enemies(from.global_position, SUN_REACH):
		if enemy == from or enemy.breach.is_open() or enemy.breach.rest_ticks > 0 or _flat(enemy.global_position, from.global_position) > SUN_REACH:
			continue
		if best == null or _flat(enemy.global_position, from.global_position) < _flat(best.global_position, from.global_position):
			best = enemy
	if best == null or not _hero.open_breach(best):
		return
	_sun_wait = SUN_WAIT
	BreachBurst.link(_hero.effects, from.breast(), best.breast())
	_hero.effects.lamp(best.breast(), Vfx.GOLD, 3.0, 5.0, 0.35)
	_shards(best.breast(), Vfx.GOLD, 24, 4.5)


func _put_out() -> void:
	if is_instance_valid(_fire):
		_fire.leave()
	_fire = null


func _shards(where: Vector3, tint: Color, amount: int, speed: float) -> void:
	var pieces: ShardBurst = ShardBurst.new(ShardBurst.splinters(Settings.amount(amount), Vector3(0.3, 0.4, 0.3), 0.22), Vector3.ZERO, 0.7, speed, 8.0, tint, false)
	_hero.effects.add_child(pieces)
	pieces.global_position = where
