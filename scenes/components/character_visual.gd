class_name CharacterVisual
extends Node3D
## Plays clips stretched to the ticks of the rules, flashes and holds the weapon.
## The rules never wait for an animation.

const ARMOR_PIECES: Dictionary[StringName, int] = {&"Rare": Rarity.RARE, &"Epic": Rarity.EPIC, &"Legendary": Rarity.LEGENDARY}
const LOOPS: Array[StringName] = [&"idle", &"run", &"walk"]

var _animation: AnimationPlayer
var _skeleton: Skeleton3D
var _meshes: Array[MeshInstance3D] = []
var _flash: StandardMaterial3D = StandardMaterial3D.new()
var _flash_ticks: int = 0
var _outline: StandardMaterial3D
var _weapon: Node3D
var _frozen: bool = false
var _weapon_rarity: int = 0


func _ready() -> void:
	for node: Node in find_children("*", "AnimationPlayer", true, false):
		_animation = node as AnimationPlayer
		for clip: StringName in LOOPS:
			if _animation.has_animation(clip):
				_animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for node: Node in find_children("*", "Skeleton3D", true, false):
		_skeleton = node as Skeleton3D
	if _skeleton != null and _skeleton.find_bone("cape_0_0") >= 0:
		_skeleton.add_child(CapeCloth.new())
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)
	_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _physics_process(_delta: float) -> void:
	var frozen: bool = HitStop.is_active()
	if frozen != _frozen and _animation != null:
		_frozen = frozen
		_animation.active = not frozen
	if _flash_ticks > 0:
		_flash_ticks -= 1
		if _flash_ticks == 0:
			_set_overlay(_outline)


func has_clip(clip: StringName) -> bool:
	return _animation != null and _animation.has_animation(clip)


## With ticks above zero the clip is stretched to last exactly that long. Pace matches loops to the ground speed.
func play(clip: StringName, ticks: int = 0, blend: float = 0.08, pace: float = 1.0) -> void:
	if not has_clip(clip):
		return
	_animation.speed_scale = pace
	if ticks <= 0:
		if _animation.current_animation != clip:
			_animation.play(clip, blend)
		return
	_animation.stop(true)
	_animation.play(clip, blend, _animation.get_animation(clip).length * 60.0 / ticks)


func flash(color: Color, ticks: int = 5) -> void:
	_flash.albedo_color = color
	_flash_ticks = ticks
	_set_overlay(_flash)


## A colored line around the body. The flash of a blow hides it for a moment.
func outline(color: Color, width: float = 0.018) -> void:
	_outline = StandardMaterial3D.new()
	_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_outline.albedo_color = color
	_outline.cull_mode = BaseMaterial3D.CULL_FRONT
	_outline.grow = true
	_outline.grow_amount = width
	_set_overlay(_outline)


## Puts something in a bone. Freeing the result takes it away.
func attach(bone: String, thing: Node3D) -> Node3D:
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.bone_name = bone
	_skeleton.add_child(attachment)
	attachment.add_child(thing)
	return attachment


## The weapon scene points to -Z with the grip at the origin, in model space.
func hold(weapon_scene: PackedScene, rarity: int = 0) -> void:
	if _weapon != null:
		_weapon.queue_free()
		_weapon = null
	if _skeleton == null or weapon_scene == null:
		return
	var bone: int = _skeleton.find_bone("hand_r")
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.bone_name = "hand_r"
	_skeleton.add_child(attachment)
	var weapon: Node3D = weapon_scene.instantiate()
	weapon.transform = Transform3D(_skeleton.get_bone_global_rest(bone).basis.inverse(), Vector3.ZERO)
	attachment.add_child(weapon)
	RarityGlow.paint(weapon, rarity)
	_weapon = attachment
	_weapon_rarity = rarity


## Better armor adds pieces to the model: Rare, Epic and Legendary meshes. Without armor, -1.
func wear(rarity: int) -> void:
	for mesh: MeshInstance3D in _meshes:
		if ARMOR_PIECES.has(mesh.name):
			mesh.visible = rarity >= ARMOR_PIECES[mesh.name]
	RarityGlow.paint(_skeleton, maxi(rarity, 0))
	if _weapon != null:
		RarityGlow.paint(_weapon, _weapon_rarity)


func _set_overlay(material: Material) -> void:
	for mesh: MeshInstance3D in _meshes:
		mesh.material_overlay = material
