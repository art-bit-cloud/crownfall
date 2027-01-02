class_name DropTable
extends Resource

## Of one weapon or one amulet.
@export_range(0.0, 1.0) var item_chance: float = 0.0
@export_range(0.0, 1.0) var orb_chance: float = 0.1
@export var gold: int = 5
## Pieces of armor that always fall: the bosses.
@export var set_pieces: int = 0
## Of one more piece: the leaders of the packs.
@export_range(0.0, 1.0) var piece_chance: float = 0.0
## The set of the pieces (ItemData.ArmorSet). Below zero, the one that he is nearer to close.
@export var armor_set: int = -1
## Of each rarity, from the common to the epic.
@export var weights: PackedFloat32Array = [100.0, 0.0, 0.0, 0.0]
