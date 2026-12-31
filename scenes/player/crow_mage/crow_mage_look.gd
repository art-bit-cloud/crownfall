class_name CrowMageLook
extends Node3D
## The body of the Mago dos Corvos, not a class yet: the model with its clips, the cloth that hangs and the light of the ember.
## Made by art/crow_mage.py from the models of Meshy. It looks to -Z, as every hero.

const MODEL: String = "res://assets/models/crow_mage.glb"
const LOOPS: Array[StringName] = [&"idle", &"walk", &"run"]
## The strips of cloth: from the hips to the hem, at the back and at both sides of the front.
const CLOTH: Dictionary[String, String] = {"Bone_009": "Bone_006", "Bone_013": "Bone_010", "Bone_017": "Bone_014"}
const STAFF_HAND: String = "mixamorig_RightHand"
const REST_LIGHT: float = 1.1

var clips: AnimationPlayer
var skeleton: Skeleton3D
var _light: OmniLight3D
var _power: float = REST_LIGHT
var _time: float = 0.0


func _ready() -> void:
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.rotation.y = PI
	add_child(model)
	clips = model.find_children("*", "AnimationPlayer", true, false)[0]
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for loop: StringName in LOOPS:
		clips.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	_hang_cloth()
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.16, 0.08)
	_light.omni_range = 5.0
	_light.shadow_enabled = false
	add_child(_light)
	clips.play(&"idle")


func play(clip: StringName, blend: float = 0.22, speed: float = 1.0) -> void:
	clips.play(clip, blend, speed)


## The ember flares up, for a spell.
func flare(power: float) -> void:
	_power = power


func _process(delta: float) -> void:
	_time += delta
	_power = lerpf(_power, REST_LIGHT, 1.0 - exp(-3.0 * delta))
	_light.light_energy = _power * (1.0 + 0.12 * sin(_time * 11.0) + 0.08 * sin(_time * 17.3))
	_light.global_position = ember()


## Where the stone is. The staff is stiff in the hand, across the knuckles.
func ember() -> Vector3:
	var index: Vector3 = _bone(STAFF_HAND + "Index1")
	var small: Vector3 = _bone(STAFF_HAND + "Pinky1")
	return (index + small) * 0.5 + (index - small).normalized() * 0.86


func _bone(bone: String) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin


func _hang_cloth() -> void:
	var springs: SpringBoneSimulator3D = SpringBoneSimulator3D.new()
	skeleton.add_child(springs)
	springs.setting_count = CLOTH.size()
	var i: int = 0
	for root: String in CLOTH:
		springs.set_root_bone_name(i, root)
		springs.set_end_bone_name(i, CLOTH[root])
		springs.set_extend_end_bone(i, true)
		springs.set_end_bone_length(i, 0.2)
		springs.set_stiffness(i, 1.6)
		springs.set_drag(i, 0.35)
		springs.set_gravity(i, 1.2)
		springs.set_radius(i, 0.05)
		i += 1
