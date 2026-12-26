class_name GearCatalog
extends Resource

@export var gear: Array[GearData]


func find(id: StringName) -> GearData:
	for known: GearData in gear:
		if known.id == id:
			return known
	return null


func of_kind(kind: GearData.Kind) -> Array[GearData]:
	return gear.filter(func(known: GearData) -> bool: return known.kind == kind)
