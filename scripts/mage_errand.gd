class_name MageErrand
extends RefCounted
## What the mages of the smoke ask of who helped them once: three parts, and at the end the hat and the look of the weapon.
## Only the facts, as in Campaign. Where each part happens is in scenes/areas/world/mage_errands.gd.

## NONE: they never owed him anything. OFFERED: they asked and he has not said yes.
enum Part { NONE, OFFERED, HERBS, COAL, CIRCLE, DONE }

const HERBS: int = 3
const HAT: StringName = &"mages_hat"
const JOINT: StringName = &"mages_joint"
## The only place that turns the smoking theme of the prizes off, for a store that asks for it. The hat stays.
const GIVES_JOINT: bool = true

var part: Part = Part.NONE
## Which bundles were found.
var herbs: Array[int] = []


func offer() -> void:
	if part == Part.NONE:
		part = Part.OFFERED


func accept() -> void:
	if part == Part.NONE or part == Part.OFFERED:
		part = Part.HERBS


func is_open() -> bool:
	return part == Part.HERBS or part == Part.COAL or part == Part.CIRCLE


## True when it was the last one.
func find_herb(index: int) -> bool:
	if part != Part.HERBS or index < 0 or index >= HERBS or herbs.has(index):
		return false
	herbs.append(index)
	if herbs.size() < HERBS:
		return false
	part = Part.COAL
	return true


func bring_coal() -> bool:
	if part != Part.COAL:
		return false
	part = Part.CIRCLE
	return true


## What he wins, once.
func finish() -> Array[StringName]:
	if part != Part.CIRCLE:
		return []
	part = Part.DONE
	var prizes: Array[StringName] = [HAT]
	if GIVES_JOINT:
		prizes.append(JOINT)
	return prizes


func to_data() -> Dictionary:
	return {"part": int(part), "herbs": herbs.duplicate()}


## Whatever is missing or out of place is as if it had not happened.
static func from_data(data: Variant) -> MageErrand:
	var errand: MageErrand = MageErrand.new()
	if not data is Dictionary:
		return errand
	errand.part = clampi(int(data.get("part", 0)), Part.NONE, Part.DONE) as Part
	if data.get("herbs") is Array:
		for one: Variant in data["herbs"]:
			var index: int = int(one)
			if index >= 0 and index < HERBS and not errand.herbs.has(index):
				errand.herbs.append(index)
	if errand.part == Part.HERBS and errand.herbs.size() == HERBS:
		errand.part = Part.COAL
	return errand
