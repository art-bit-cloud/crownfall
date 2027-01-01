class_name HeroClass
extends Resource
## A way to play: the body, the blows and the skill. Level, gold and items do not depend on it.

@export var id: StringName
@export var name_key: StringName
@export var about_key: StringName
## Shown in the choice of class, but it cannot be played yet.
@export var is_ready: bool = true
## Loaded only when someone plays or looks at the class.
@export_file("*.glb") var model_path: String
@export var combo: Array[AttackData]
@export var skill: AttackData
@export var skill_icon: Texture2D
@export var skill_key: StringName
## Share of the speed while the skill lasts. Zero stands still.
@export var skill_pace: float = 0.0
## The abilities of the keys E, F and R. The last one is the strongest.
@export var more_skills: Array[AttackData]
@export var more_icons: Array[Texture2D]
@export var more_keys: Array[StringName]
## Equipment made for the class. The first one is in the hands of who does not show the item itself.
@export var looks: Array[GearData]
## Without them, the equipped item is seen in the hand and on the back.
@export var shows_weapon: bool = true
## Made of pieces: man or woman, hair and helm can be chosen.
@export var has_body_choice: bool = false
## Color of the blows in the air.
@export var trail_color: Color = Color(0.62, 0.88, 1.0)
## His dodge is a shadow that runs along the ground: same way, same ticks, same protection.
@export var melts: bool = false
## The dodge is one gust: almost the whole way in the first ticks, and she lands at once. Same distance, same protection.
@export var darts: bool = false
## A node with begin(player, way) that shows the dodge. The way, the ticks and the protection stay the same.
@export_file("*.gd") var step: String = ""
## His dodge is a run of smoke: the body is gone for some ticks and his shades stay on the way. Same distance, same protection.
@export var haunts: bool = false
## The body has weight: it leans into the start, brakes before it turns, and goes from one blow to the next without a cut.
@export var is_heavy: bool = false
## The blows of the combo are driven by the step: the body gains speed and stops at the contact, and still turns a little after the target.
@export var has_driven_blows: bool = false
## Walking, running and the steps to the sides are mixed by the speed, always at the same moment of the step.
@export var blends_steps: bool = false
## In a turn the foot on the ground stays there and the hips go over it, and he starts to go back before he has turned.
@export var turns_on_foot: bool = false
## To start he pushes from the foot on the ground, and to stop each foot steps to its place.
@export var starts_on_foot: bool = false
## A push moves the hips, the back and the head apart, over feet that stay. Standing he breathes, and pants after a run.
@export var leans_in_parts: bool = false
## How this body breathes, sways and tires. Empty, as the Guerreiro.
@export var body_style: BodyStyle
## Each foot looks for the ground under it, on slopes and steps.
@export var plants_feet: bool = false
## The arms take and put away the weapon while the legs go on walking or running.
@export var arms_on_the_move: bool = false
## Off the ground the run stops, and the knees take the landing.
@export var lands_with_weight: bool = false
## The weapon goes through a blow and slows down after it, instead of changing speed at once.
@export var carries_blows: bool = false
## Clips of who walks to the sides and back with the eyes on the locked enemy: run_ and walk_ with fr, r, br, b, bl, l and fl.
@export_file("*.glb") var strafe_path: String
## Clips of who feels from where the blow came: hurt_front, hurt_back and death_back. Without them, hurt and death serve for everything.
@export_file("*.glb") var hurt_path: String
## Damage done to the back of an enemy.
@export var back_mult: float = 1.0
## Middle part of the text keys of the weapons: ITEM_<word>_RARE_1.
@export var weapon_word: String = "WEAPON"
## What falls on the ground in place of the sword.
@export_file("*.glb", "*.tscn") var drop_path: String
## From 1 to 5, only for the screen: damage, speed and reach.
@export var marks: PackedInt32Array = [3, 3, 3]

var model: PackedScene:
	get:
		return load(model_path) as PackedScene if model_path != "" else null
var drop: PackedScene:
	get:
		return load(drop_path) as PackedScene if drop_path != "" else null


func skills() -> Array[AttackData]:
	return ([skill] as Array[AttackData]) + more_skills


## Position of an ability, or -1 for a blow of the combo.
func skill_index(attack: AttackData) -> int:
	return skills().find(attack)


func icon_of(index: int) -> Texture2D:
	return skill_icon if index == 0 else more_icons[index - 1]


func key_of(index: int) -> StringName:
	return skill_key if index == 0 else more_keys[index - 1]
