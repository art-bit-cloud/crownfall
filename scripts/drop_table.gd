class_name DropTable
extends Resource

@export_range(0.0, 1.0) var item_chance: float = 0.12
@export_range(0.0, 1.0) var orb_chance: float = 0.1
@export var legendary_points: int = 1
@export var gold: int = 5
## Items that always fall. Above zero, the chance is ignored.
@export var sure_items: int = 0
@export var lowest_rarity: int = 0
