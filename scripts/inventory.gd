class_name Inventory
extends RefCounted
## Three slots, a belt and a bag that only ever holds items better than the ones in use.
## Anything else turns into gold at once.

const BAG_SIZE: int = 20
## Weapons at hand, with the one in use. The amulets have as many.
const BELT_SIZE: int = 3
const BELT_SLOTS: Array[int] = [ItemData.Slot.WEAPON, ItemData.Slot.AMULET]

var equipped: Array[ItemInstance] = [null, null, null]
var bag: Array[ItemInstance] = []
## What was in use and can come back with one button, in the order of the turns.
var belt: Array[ItemInstance] = []


func equipped_power(slot: int) -> int:
	return equipped[slot].power if equipped[slot] != null else 0


func belt_of(slot: int) -> Array[ItemInstance]:
	return belt.filter(func(item: ItemInstance) -> bool: return item.data.slot == slot)


## Of the strongest one at hand, so that holding a weak weapon does not make weak finds look good.
func best_power(slot: int) -> int:
	var best: int = equipped_power(slot)
	for item: ItemInstance in belt_of(slot):
		best = maxi(best, item.power)
	return best


## The next one of the belt goes to the hand, and the one in the hand to the end of the belt. False when there is no other.
func swap(slot: int) -> bool:
	var others: Array[ItemInstance] = belt_of(slot)
	if others.is_empty():
		return false
	belt.erase(others[0])
	if equipped[slot] != null:
		belt.append(equipped[slot])
	equipped[slot] = others[0]
	return true


## Power gained over the best one at hand. Zero or less means it is not better.
func gain(item: ItemInstance) -> int:
	return item.power - best_power(item.data.slot)


## Keeps a better item in the bag. Returns the gold from whatever was recycled.
func add(item: ItemInstance) -> int:
	if gain(item) <= 0:
		return item.recycle_gold()
	bag.append(item)
	if bag.size() <= BAG_SIZE:
		return 0
	var weakest: ItemInstance = bag[0]
	for other: ItemInstance in bag:
		if gain(other) < gain(weakest):
			weakest = other
	bag.erase(weakest)
	return weakest.recycle_gold()


## Equips an item from the bag. The old one goes to the belt. Returns the gold from what it made useless.
func equip(item: ItemInstance) -> int:
	if not bag.has(item):
		return 0
	bag.erase(item)
	var gold: int = 0
	var slot: int = item.data.slot
	if equipped[slot] != null:
		gold += _hang(equipped[slot])
	equipped[slot] = item
	for other: ItemInstance in bag.duplicate():
		if gain(other) <= 0:
			bag.erase(other)
			gold += other.recycle_gold()
	return gold


## Puts it on the belt. Without room the weakest one becomes gold; what has no belt becomes gold at once.
func _hang(item: ItemInstance) -> int:
	if not BELT_SLOTS.has(item.data.slot):
		return item.recycle_gold()
	belt.append(item)
	var others: Array[ItemInstance] = belt_of(item.data.slot)
	if others.size() < BELT_SIZE:
		return 0
	var weakest: ItemInstance = others[0]
	for other: ItemInstance in others:
		if other.power < weakest.power:
			weakest = other
	belt.erase(weakest)
	return weakest.recycle_gold()


func best_for(slot: int) -> ItemInstance:
	var best: ItemInstance = null
	for item: ItemInstance in bag:
		if item.data.slot == slot and (best == null or item.power > best.power):
			best = item
	return best


func equip_best() -> int:
	var gold: int = 0
	for slot: int in equipped.size():
		var best: ItemInstance = best_for(slot)
		if best != null:
			gold += equip(best)
	return gold


func weakest_slot() -> int:
	var weakest: int = 0
	for slot: int in equipped.size():
		if best_power(slot) < best_power(weakest):
			weakest = slot
	return weakest
