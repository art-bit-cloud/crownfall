class_name Inventory
extends RefCounted
## Three slots and a bag that only ever holds items better than the equipped one.
## Anything else turns into gold at once.

const BAG_SIZE: int = 20

var equipped: Array[ItemInstance] = [null, null, null]
var bag: Array[ItemInstance] = []


func equipped_power(slot: int) -> int:
	return equipped[slot].power if equipped[slot] != null else 0


## Power gained by equipping the item. Zero or less means it is not better.
func gain(item: ItemInstance) -> int:
	return item.power - equipped_power(item.data.slot)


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


## Equips an item from the bag. Returns the gold from what it made useless.
func equip(item: ItemInstance) -> int:
	if not bag.has(item):
		return 0
	bag.erase(item)
	var gold: int = 0
	var slot: int = item.data.slot
	if equipped[slot] != null:
		gold += equipped[slot].recycle_gold()
	equipped[slot] = item
	for other: ItemInstance in bag.duplicate():
		if gain(other) <= 0:
			bag.erase(other)
			gold += other.recycle_gold()
	return gold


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
		if equipped_power(slot) < equipped_power(weakest):
			weakest = slot
	return weakest
