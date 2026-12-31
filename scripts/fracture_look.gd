class_name FractureLook
extends Resource
## How the Fracture of the Crown looks. The drawing itself (lines, branches, seed) is in tools/bake_fracture.js, because it is made only once.

@export var core: Color = Color(1.0, 0.96, 0.84)
@export var gold: Color = Color(0.95, 0.76, 0.40)
## Strength of the light of the crack.
@export_range(0.0, 3.0) var power: float = 1.0
## Added to half of the width of every crack, in degrees of the sky.
@export_range(-0.05, 0.2) var wide: float = -0.008
## Seconds of a whole beat, and how much of the light it takes.
@export var beat_seconds: float = 13.0
@export_range(0.0, 0.5) var beat_depth: float = 0.10
@export_range(0.0, 3.0) var motes: float = 1.0
## How much stronger it is when the night is whole. The world has no night yet: whoever makes one sets CrownFracture.night.
@export var night_power: float = 0.7
## Seconds that a new stage takes to open.
@export var open_seconds: float = 7.0
