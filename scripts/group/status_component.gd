class_name StatusComponent
extends Node
## The buffs of one hero, and his place among the allies. The same buff never adds up: the strongest stays and the time starts again.
## It knows nothing about who plays: the hero of another person has one too.

## heals: only for MEND, the points that it gave.
signal received(buff: BuffData, from: StatusComponent, heals: int)
## is_broken: the damage finished it, not the time.
signal ended(buff: BuffData, is_broken: bool)
## left: share of the guard that is still there.
signal absorbed(points: int, left: float)
## Closed a breach together: this share of what is left of each recharge goes away.
signal rallied(share: float)

const GROUP: StringName = &"allies"
## The allies up to here get the buff too, without aiming.
const REACH: float = 12.0

@export var health: HealthComponent

## What multiplies how long his abilities strengthen, and what multiplies their healing and guards. See Build.
var effect: float = 1.0
var mending: float = 1.0

var _slots: Dictionary[BuffData.Kind, Slot] = {}
var _rests: Dictionary[BuffData.Kind, int] = {}
## What was healed lately: each one is [ticks left, share].
var _mended: Array[Array] = []
var _spare: float = 0.0


class Slot:
	var buff: BuffData
	var amount: float
	var pace: float
	var ticks: int
	var total: int
	## Only GUARD: points that it still takes, and how many it had.
	var points: int
	var full_points: int


func _ready() -> void:
	add_to_group(GROUP)
	if health != null:
		health.guard = _absorb


func _physics_process(_delta: float) -> void:
	if not HitStop.is_active():
		advance()


## One tick.
func advance() -> void:
	for kind: BuffData.Kind in _rests.keys():
		_rests[kind] -= 1
		if _rests[kind] <= 0:
			_rests.erase(kind)
	for i: int in range(_mended.size() - 1, -1, -1):
		_mended[i][0] -= 1
		if _mended[i][0] <= 0:
			_mended.remove_at(i)
	for kind: BuffData.Kind in _slots.keys():
		_slots[kind].ticks -= 1
		if _slots[kind].ticks <= 0:
			_end(kind, false)


func body() -> Node3D:
	return get_parent() as Node3D


func is_alive() -> bool:
	return health != null and not health.is_dead()


## The living ones around, this one first.
func allies_near(reach: float = REACH) -> Array[StatusComponent]:
	var near: Array[StatusComponent] = [self]
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var ally: StatusComponent = node as StatusComponent
		if ally != self and ally.is_alive() and ally.body().global_position.distance_to(body().global_position) <= reach:
			near.append(ally)
	return near


## The ones around that fell and are still there.
func fallen_near(reach: float = REACH) -> Array[StatusComponent]:
	var near: Array[StatusComponent] = []
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var ally: StatusComponent = node as StatusComponent
		if ally != self and not ally.is_alive() and ally.body().global_position.distance_to(body().global_position) <= reach:
			near.append(ally)
	return near


## To this one and to every ally around.
func share(buff: BuffData) -> void:
	for ally: StatusComponent in allies_near():
		ally.take(buff, self)


## False when it is not accepted. is_plain: from a flask or an item, so the attributes of who gives it do not count.
func take(buff: BuffData, from: StatusComponent, is_plain: bool = false) -> bool:
	if not is_alive() or _rests.has(buff.kind):
		return false
	if buff.kind == BuffData.Kind.MEND:
		return _mend(buff, from, 1.0 if is_plain else from.mending)
	var amount: float = buff.amount * (from.mending if buff.kind == BuffData.Kind.GUARD and not is_plain else 1.0)
	var ticks: int = roundi(buff.ticks * (1.0 if is_plain or buff.kind == BuffData.Kind.GUARD else from.effect))
	var slot: Slot = _slots.get(buff.kind)
	if slot == null:
		slot = Slot.new()
		_slots[buff.kind] = slot
	if slot.buff == null or amount >= slot.amount:
		slot.buff = buff
	slot.amount = maxf(slot.amount, amount)
	slot.pace = maxf(slot.pace, buff.pace)
	slot.ticks = maxi(slot.ticks, ticks)
	slot.total = slot.ticks
	if buff.kind == BuffData.Kind.GUARD:
		slot.points = maxi(slot.points, roundi(health.max_health * amount))
		slot.full_points = maxi(slot.points, 1)
	elif buff.kind == BuffData.Kind.WARD:
		health.least = 1
	received.emit(buff, from, 0)
	return true


func has(kind: BuffData.Kind) -> bool:
	return _slots.has(kind)


func slot_of(kind: BuffData.Kind) -> Slot:
	return _slots.get(kind)


func is_resting(kind: BuffData.Kind) -> bool:
	return _rests.has(kind)


## What multiplies the damage.
func power() -> float:
	return 1.0 + _amount(BuffData.Kind.MIGHT)


## What multiplies the speed on the ground.
func pace() -> float:
	return 1.0 + (_slots[BuffData.Kind.HASTE].pace if has(BuffData.Kind.HASTE) else 0.0)


## Ticks that a recharge loses in this tick. Ask once in each tick.
func recharge() -> int:
	_spare += _amount(BuffData.Kind.HASTE)
	# Five fifths are not always one for a computer.
	var whole: int = floori(_spare + 0.0001)
	_spare = maxf(_spare - whole, 0.0)
	return 1 + whole


func shield_part() -> float:
	return float(_slots[BuffData.Kind.GUARD].points) / health.max_health if has(BuffData.Kind.GUARD) else 0.0


## Nothing stays, not even the wait. For a fall or another place.
func clear() -> void:
	for kind: BuffData.Kind in _slots.keys():
		_end(kind, false)
	_rests.clear()
	_mended.clear()
	_spare = 0.0


## For the tests: the limit of the healing begins again.
func clear_mended() -> void:
	_mended.clear()


func _amount(kind: BuffData.Kind) -> float:
	return _slots[kind].amount if has(kind) else 0.0


func _end(kind: BuffData.Kind, is_broken: bool) -> void:
	var buff: BuffData = _slots[kind].buff
	_slots.erase(kind)
	if kind == BuffData.Kind.WARD:
		health.least = 0
	if buff.rest_ticks > 0:
		_rests[kind] = buff.rest_ticks
	ended.emit(buff, is_broken)


## The guard goes first. Returns the damage that is left for the body.
func _absorb(damage: int) -> int:
	if damage <= 0 or not has(BuffData.Kind.GUARD):
		return damage
	var slot: Slot = _slots[BuffData.Kind.GUARD]
	var taken: int = mini(damage, slot.points)
	slot.points -= taken
	absorbed.emit(taken, float(slot.points) / slot.full_points)
	if slot.points <= 0:
		_end(BuffData.Kind.GUARD, true)
	return damage - taken


func _mend(buff: BuffData, from: StatusComponent, more: float) -> bool:
	var room: float = buff.most_in_window * more
	for old: Array in _mended:
		room -= old[1]
	var part: float = minf(buff.amount * more, room)
	if part < 0.001:
		return false
	var before: int = health.health
	health.heal(roundi(health.max_health * part))
	var given: int = health.health - before
	if given > 0 and buff.window_ticks > 0:
		_mended.append([buff.window_ticks, float(given) / health.max_health])
	received.emit(buff, from, given)
	return true
