class_name BossAttack
extends AttackData
## A blow of the bosses in scenes/enemies/bosses. Two blows may use the same clip: kind says which one it is.

@export var kind: StringName
## Only in the first part of the fight, only in the second, or in both.
@export_enum("Both", "First", "Second") var part: int = 0
