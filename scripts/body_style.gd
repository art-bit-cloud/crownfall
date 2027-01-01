class_name BodyStyle
extends Resource
## How the body of a class stands, breathes and gets tired (BodyWeight). Only the picture: speeds and blows do not know of it.
## Without one, a class has the numbers of the Guerreiro, which are the ones below.

## Breaths in a second, at rest and out of breath, and how much the back opens in each one (radians).
@export var breaths: Vector2 = Vector2(0.26, 0.85)
@export var depth: Vector2 = Vector2(0.020, 0.075)
## How much a tired one bends ahead (radians), and the seconds of running until he is out of breath.
@export var bent: float = 0.20
@export var tires: float = 7.0
## The weight goes from leg to leg: metres to the side, and radians that the hips fall on the side of the free leg.
@export var aside: float = 0.022
@export var falls: float = 0.030
## Two waves that never meet again at the same place (seconds of each one).
@export var waves: Vector2 = Vector2(7.3, 11.9)
## Out of the guard, the share of this that stays.
@export var calm: float = 1.0
## On guard the knees give and come back: metres, and times in a second.
@export var bob: float = 0.0
@export var bobs: float = 1.2
## A long skirt opens for a leg that the ground holds aside: how thick the leg is (metres). With 0 the skirt only has its clip.
@export var skirt_room: float = 0.0
