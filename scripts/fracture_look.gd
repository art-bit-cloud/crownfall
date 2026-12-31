class_name FractureLook
extends Resource
## How the Fracture of the Crown looks. The drawing itself (lines, branches, seed) is in tools/bake_fracture.js, because it is made only once.
## The lists have one number for each stage, from 0 to 7. The last stage is only the last number of each one: the end of the story is still open.

@export var core: Color = Color(1.0, 0.96, 0.84)
@export var gold: Color = Color(0.95, 0.76, 0.40)
## Strength of the light of the crack.
@export_range(0.0, 3.0) var power: float = 1.0
@export var powers: Array[float] = [0.42, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
## Added to half of the width of every crack, in degrees of the sky.
@export_range(-0.05, 0.2) var wide: float = -0.008
## Seconds of a whole beat, and how much of the light it takes in each stage.
@export var beat_seconds: float = 13.0
@export var beats: Array[float] = [0.10, 0.10, 0.12, 0.17, 0.19, 0.22, 0.26, 0.30]
@export_range(0.0, 3.0) var motes: float = 1.0
@export var dust: Array[float] = [0.0, 1.0, 1.25, 1.4, 1.6, 1.8, 2.0, 2.2]
## How far the closed pieces of the sky stand out of their place, in degrees.
@export var split: Array[float] = [0.0, 0.0, 0.0, 0.45, 0.75, 1.0, 1.4, 1.8]
## Shafts of light under the heart.
@export var beams: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.32, 0.42, 0.55]
## How ill the sky is, and with it the light of the world.
@export var gloom: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.06, 0.14, 0.32, 0.55]
## The light inside the great hole.
@export_range(0.0, 3.0) var abyss: float = 1.0
## The rain of splinters: how much of it, how long and how often. Below the first stage with more than 0 there is none.
@export var falls: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.30, 0.40, 0.55, 0.75]
@export var fall_seconds: float = 14.0
@export var rest_seconds: Vector2 = Vector2(70.0, 130.0)
## How much stronger it is when the night is whole. The world has no night yet: whoever makes one sets CrownFracture.night.
@export var night_power: float = 0.7
## The event after a king: how long the whole of it takes, and how long the world waits once the hero is out there.
@export_range(8.0, 12.0) var event_seconds: float = 11.0
@export var wait_seconds: float = 4.0
## How much darker and quieter the world is in the middle of it.
@export_range(0.0, 0.6) var dim: float = 0.30
@export var hush_db: float = -14.0
