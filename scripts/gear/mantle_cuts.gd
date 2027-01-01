class_name MantleCuts
extends Resource
## What of each body is drawn under each mantle, measured over all the clips by tools/mantle_bake.gd.

## By MantleCut.key_of(): for each surface, the runs of its index that stay, as start and end.
@export var runs: Dictionary[int, Array] = {}
