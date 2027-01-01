class_name GearText
extends RefCounted
## What an item says that it does. Only what works for this class is told.

var text: String
## A bonus of a set that he has now.
var is_on: bool = false


static func of(item: ItemInstance, hero: HeroClass, inventory: Inventory) -> Array[GearText]:
	var told: Array[GearText] = []
	var is_warrior: bool = hero.id == GearPowers.WARRIOR
	if item.data.armor_set >= 0:
		var count: int = inventory.pieces_of(item.data.armor_set as ItemData.ArmorSet)
		for pieces: int in ([2, 3] if is_warrior else [2]):
			told.append(_make("%s_%d" % [ItemData.ArmorSet.keys()[item.data.armor_set], pieces], count >= pieces))
	elif item.data.slot == ItemData.Slot.AMULET or (is_warrior and item.data.id in [GearPowers.ROSE, GearPowers.MOURNING, GearPowers.OATH]):
		told.append(_make(String(item.data.id).to_upper()))
	return told


## The bonus of a pair of wings, without the awakening.
static func of_wings(pair: GearData) -> String:
	var told: PackedStringArray = []
	for key: String in ["might", "guard", "haste"]:
		if float(pair.get(key)) > 0.0:
			told.append(String(TranslationServer.translate("WINGS_" + key.to_upper())) % roundi(float(pair.get(key)) * 100.0))
	return ". ".join(told)


static func _make(key: String, on: bool = false) -> GearText:
	var line: GearText = GearText.new()
	line.is_on = on
	line.text = TranslationServer.translate("POWER_" + key)
	# The keys of the abilities are the ones of the device in the hands.
	if line.text.contains("%s"):
		line.text = line.text % [Settings.key_or_button(&"spin"), Settings.key_or_button(&"skill_2"), Settings.key_or_button(&"skill_3")]
	return line
