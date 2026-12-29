class_name BuffStyle
extends Resource
## How strong the look and the sound of a buff are. Only this changes when the taste changes: data/buffs/looks/*.tres.

## The light, and the one that a hero of the shadows gives.
@export var tint: Color = Color(0.74, 0.86, 1.0)
@export var shadow_tint: Color = Color(0.55, 0.60, 0.75)
## Only GUARD: a bell of bronze around the body in the place of the plates.
@export var is_bell: bool = false
## Only MEND: a small one, that comes many times.
@export var is_quiet: bool = false
@export_group("Light")
## Strength in the birth and while nothing happens.
@export_range(0.0, 4.0) var birth_light: float = 1.0
@export_range(0.0, 2.0) var calm_light: float = 0.24
## What the lamp throws on the ground around, in the birth.
@export_range(0.0, 6.0) var lamp: float = 1.8
@export_group("Time")
@export_range(0.05, 2.0) var birth_seconds: float = 0.42
## From the birth to the calm: higher is faster.
@export_range(0.5, 12.0) var settle: float = 4.5
@export_range(0.05, 2.0) var end_seconds: float = 0.55
@export_group("Blow")
## Only MIGHT: how much stronger the light of the blade is, and how much of it takes the color of the buff.
@export_range(1.0, 4.0) var trail_light: float = 1.0
@export_range(0.0, 1.0) var trail_tint: float = 0.0
@export_group("Run")
## Only HASTE: the images left behind, one each so many seconds.
@export_range(0.0, 3.0) var ghost_light: float = 0.0
@export_range(0.05, 1.0) var ghost_every: float = 0.13
@export_range(0.05, 1.0) var ghost_seconds: float = 0.26
@export_group("Sound")
## Over the volume of each file, in dB.
@export_range(-24.0, 6.0) var volume_db: float = 0.0
