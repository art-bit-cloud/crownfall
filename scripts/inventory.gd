class_name Inventory
extends RefCounted
## What the hero wears, the belt and the bag. The bag holds what can still be of use: a better item, a piece of another set, an effect.
## One of each kind is enough: the weaker of two equal kinds turns into gold at once.

const BAG_SIZE: int = 20
## The places are the slots, and between them one more for the second amulet.
const SECOND_AMULET: int = 5
const PLACES: int = 7
## Weapons at hand, with the one in use. The amulets have as many, besides the second place.
const BELT_SIZE: int = 3
const BELT_SLOTS: Array[int] = [ItemData.Slot.WEAPON, ItemData.Slot.AMULET]

var equipped: Array[ItemInstance] = [null, null, null, null, null, null, null]
var bag: Array[ItemInstance] = []
## What was in use and can come back with one button, in the order of the turns.
var belt: Array[ItemInstance] = []


static func places(slot: ItemData.Slot) -> Array[int]:
	var found: Array[int] = [slot]
	if slot == ItemData.Slot.AMULET:
		found.append(SECOND_AMULET)
	return found


static func slot_of(place: int) -> ItemData.Slot:
	return (ItemData.Slot.AMULET if place == SECOND_AMULET else place) as ItemData.Slot


func equipped_power(slot: int) -> int:
	return equipped[slot].power if equipped[slot] != null else 0


## Of the three pieces together.
func armor_power() -> int:
	return ItemData.PIECES.reduce(func(sum: int, slot: int) -> int: return sum + equipped_power(slot), 0)


func wears(id: StringName) -> bool:
	return equipped.any(func(item: ItemInstance) -> bool: return item != null and item.data.id == id)


## How many pieces of a set he wears.
func pieces_of(armor_set: ItemData.ArmorSet) -> int:
	return equipped.reduce(func(sum: int, item: ItemInstance) -> int: return sum + int(item != null and item.data.armor_set == armor_set), 0)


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


## Power gained over the best one at hand. Zero or less means it is not better. An amulet has no Power.
func gain(item: ItemInstance) -> int:
	return item.power - best_power(item.data.slot)


## The strongest one of this kind that he has, leaving one out. Null: none.
func owned(id: StringName, but: ItemInstance = null) -> ItemInstance:
	var best: ItemInstance = null
	for item: ItemInstance in equipped + belt + bag:
		if item != null and item != but and item.data.id == id and (best == null or item.power > best.power):
			best = item
	return best


## Whether it is worth a place in the bag.
func is_useful(item: ItemInstance) -> bool:
	if item.is_plain():
		return gain(item) > 0
	var same: ItemInstance = owned(item.data.id, item)
	return same == null or item.power > same.power


## Keeps a useful item in the bag. Returns the gold from whatever was recycled.
func add(item: ItemInstance) -> int:
	if not is_useful(item):
		return item.recycle_gold()
	bag.append(item)
	var gold: int = _clean()
	if bag.size() <= BAG_SIZE:
		return gold
	var weakest: ItemInstance = bag[0]
	for other: ItemInstance in bag:
		if gain(other) < gain(weakest) or (gain(other) == gain(weakest) and other.rarity < weakest.rarity):
			weakest = other
	bag.erase(weakest)
	return gold + weakest.recycle_gold()


## Where it goes: its slot, and for an amulet the empty place or the one of the lowest rarity.
func place_for(item: ItemInstance) -> int:
	var best: int = item.data.slot
	for place: int in places(item.data.slot):
		if equipped[place] == null:
			return place
		if equipped[place].rarity < equipped[best].rarity:
			best = place
	return best


## Equips an item from the bag or from the belt. A weapon or an amulet that was there goes to the belt, and a piece of armor to the bag.
## Returns the gold from what became useless.
func equip(item: ItemInstance) -> int:
	if belt.has(item):
		belt.erase(item)
	elif bag.has(item):
		bag.erase(item)
	else:
		return 0
	var place: int = place_for(item)
	var before: ItemInstance = equipped[place]
	equipped[place] = item
	if before != null:
		_hang(before)
	return _clean()


## Back to the bag. False when there is nothing there, or no room for it.
func take_off(place: int) -> bool:
	if equipped[place] == null or bag.size() >= BAG_SIZE:
		return false
	bag.append(equipped[place])
	equipped[place] = null
	return true


## Puts it on the belt. Without room, the weakest one of the belt goes to the bag.
func _hang(item: ItemInstance) -> void:
	if not BELT_SLOTS.has(item.data.slot):
		bag.append(item)
		return
	belt.append(item)
	var others: Array[ItemInstance] = belt_of(item.data.slot)
	if others.size() < BELT_SIZE:
		return
	var weakest: ItemInstance = others[0]
	for other: ItemInstance in others:
		if other.power < weakest.power or (other.power == weakest.power and other.rarity < weakest.rarity):
			weakest = other
	belt.erase(weakest)
	bag.append(weakest)


## What a save had on the belt. Without room for it, it is as any other find.
func hang(item: ItemInstance) -> int:
	if not BELT_SLOTS.has(item.data.slot) or belt_of(item.data.slot).size() >= BELT_SIZE - 1 or owned(item.data.id) != null:
		return add(item)
	belt.append(item)
	return 0


func _clean() -> int:
	var gold: int = 0
	# one of each kind is enough at the belt too, but there a weak one of another kind stays: he may want its blade
	for item: ItemInstance in belt.duplicate():
		var same: ItemInstance = owned(item.data.id, item)
		if same != null and same.power > item.power:
			belt.erase(item)
			gold += item.recycle_gold()
	for item: ItemInstance in bag.duplicate():
		if not is_useful(item):
			bag.erase(item)
			gold += item.recycle_gold()
	return gold


## What makes him stronger there, or null. An amulet, only for an empty place: he chooses which one to change.
func best_for(slot: int) -> ItemInstance:
	var is_amulet: bool = slot == ItemData.Slot.AMULET
	if is_amulet and not places(ItemData.Slot.AMULET).any(func(place: int) -> bool: return equipped[place] == null):
		return null
	var best: ItemInstance = null
	for item: ItemInstance in bag:
		if item.data.slot != slot or (not is_amulet and gain(item) <= 0):
			continue
		if best == null or item.power > best.power or (item.power == best.power and item.rarity > best.rarity):
			best = item
	return best


func has_better() -> bool:
	return ItemData.Slot.values().any(func(slot: int) -> bool: return best_for(slot) != null)


func equip_best() -> int:
	var gold: int = 0
	for place: int in PLACES:
		var best: ItemInstance = best_for(slot_of(place))
		if best != null:
			gold += equip(best)
	return gold
