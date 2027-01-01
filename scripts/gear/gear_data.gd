class_name GearData
extends Resource
## An equipment that is seen on the body. It changes the look and, only in the wings, one number (WingPowers).
## A new one is a scene, one of these files and a line in data/gear/catalog.tres.

enum Kind { WEAPON, WINGS, HAT }
enum Mist { NONE, FEATHERS, SPIRIT, GLINTS, NECROTIC, SMOKE }

@export var id: StringName
@export var name_key: StringName
@export var about_key: StringName
@export var kind: Kind
@export var icon: Texture2D
## Loaded only when someone wears it.
@export_file("*.tscn") var scene_path: String
@export var mounts: Array[GearMount]
@export var fits: Array[GearFit]
## Meshes of the body that it covers.
@export var hides: Array[StringName]
@export var mist: Mist
## A staff throws magic: it leaves no light of a cut behind.
@export var casts: bool
## A hat that lies over the face: nothing of the head is cut under it.
@export var is_mask: bool
## What opens it (Session.gifts). Empty: it is always open.
@export var gift: StringName

@export_group("Wings")
## The color of their power, and what of the paint burns with it (wing_power.gdshader).
@export var tint: Color = Color.WHITE
@export var veins: Vector3 = Vector3(1.0, -0.5, -0.5)
## How much wider and taller than the model.
@export var span: Vector2 = Vector2.ONE
## The feathers of light when they awake: width of each one and how much it bends (WingPlumes).
@export var plume: Vector2 = Vector2(0.3, 0.7)
## Share of damage that he gives beyond, of damage that he does not take, and of ticks that the abilities recharge beyond.
@export var might: float
@export var guard: float
@export var haste: float


func fit_for(hero: StringName) -> Transform3D:
	for fit: GearFit in fits:
		if fit.hero == hero:
			return fit.to_transform()
	return Transform3D.IDENTITY


func place_for(hero: StringName) -> GearFit:
	for fit: GearFit in fits:
		if fit.hero == hero:
			return fit
	return GearFit.new()


func make() -> Node3D:
	return (load(scene_path) as PackedScene).instantiate() as Node3D
