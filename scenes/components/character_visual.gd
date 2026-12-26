class_name CharacterVisual
extends Node3D
## Plays clips stretched to the ticks of the rules, flashes and holds the weapon.
## The rules never wait for an animation.

## Whole sets on the skeleton of the hero (art/make_models.py, armor_set). A set covers the pieces with the same names.
const SETS: Dictionary[int, String] = {Rarity.LEGENDARY: "res://assets/models/set_lava.glb"}
const PIECES: Array[StringName] = [&"Helm", &"Chest", &"Arms", &"Belt", &"Legs"]
## Share of the loop where the left foot lands. The right one lands half a loop later.
const STEPS: Dictionary[StringName, float] = {&"run": 0.6, &"walk": 0.38, &"run_relax": 0.6, &"walk_relax": 0.38}
## How long after the step of the left foot the back leg leaves the ground, as a share of the loop.
const START_STEP: float = 0.62
const LOOPS: Array[StringName] = [&"idle", &"run", &"walk", &"relax", &"run_relax", &"walk_relax"]
## Inside the right fist: the weapon can turn there without bending the wrist.
const HAND: String = "grip_r"
## Where the sword rests, in model space: the grip over the left shoulder and the blade down across the back.
const BACK_GRIP: Vector3 = Vector3(-0.31, 1.84, 0.215)
const BACK_BLADE: Vector3 = Vector3(0.33, -0.94, 0.0)

signal stepped(is_running: bool)

var _animation: AnimationPlayer
var _skeleton: Skeleton3D
var _meshes: Array[MeshInstance3D] = []
var _flash: StandardMaterial3D = StandardMaterial3D.new()
var _flash_ticks: int = 0
var _outline: ShaderMaterial
var _weapon: Node3D
var _frozen: bool = false
var _weapon_rarity: int = 0
var _is_sheathed: bool = false
var _cape: CapeCloth
var _set: Array[MeshInstance3D] = []
var _set_path: String = ""
var _step_clip: StringName = &""
var _step_half: int = 0


func _ready() -> void:
	_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_know_model()


## Changes the whole body. Whoever calls gives the weapon and the armor again.
func embody(scene: PackedScene) -> void:
	var old: Node = get_node(^"Model")
	remove_child(old)
	old.queue_free()
	_meshes.clear()
	_set.clear()
	_set_path = ""
	_weapon = null
	_cape = null
	_skeleton = null
	_animation = null
	var model: Node = scene.instantiate()
	model.name = "Model"
	add_child(model)
	_know_model()


func _know_model() -> void:
	for node: Node in find_children("*", "AnimationPlayer", true, false):
		_animation = node as AnimationPlayer
		for clip: StringName in LOOPS:
			if _animation.has_animation(clip):
				_animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for node: Node in find_children("*", "Skeleton3D", true, false):
		_skeleton = node as Skeleton3D
	if _skeleton != null and _skeleton.find_bone("cape_0_0") >= 0:
		_cape = CapeCloth.new()
		_skeleton.add_child(_cape)
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)


func _physics_process(_delta: float) -> void:
	var frozen: bool = HitStop.is_active()
	if frozen != _frozen and _animation != null:
		_frozen = frozen
		_animation.active = not frozen
	if _animation != null:
		_count_steps()
	if _flash_ticks > 0:
		_flash_ticks -= 1
		if _flash_ticks == 0:
			_set_overlay(_outline)


func _count_steps() -> void:
	var clip: StringName = _animation.current_animation
	if not STEPS.has(clip):
		_step_clip = &""
		return
	var share: float = _animation.current_animation_position / _animation.current_animation_length
	var half: int = int(fposmod(share - STEPS[clip], 1.0) * 2.0)
	if clip == _step_clip and half != _step_half:
		stepped.emit(String(clip).begins_with("run"))
	_step_clip = clip
	_step_half = half


func has_clip(clip: StringName) -> bool:
	return _animation != null and _animation.has_animation(clip)


## With ticks above zero the clip is stretched to last exactly that long. Pace matches loops to the ground speed.
func play(clip: StringName, ticks: int = 0, blend: float = 0.08, pace: float = 1.0) -> void:
	if not has_clip(clip):
		return
	_animation.speed_scale = pace
	if ticks <= 0:
		if _animation.current_animation != clip:
			_play_loop(clip, blend)
		return
	_animation.stop(true)
	_animation.play(clip, blend, _animation.get_animation(clip).length * 60.0 / ticks)


## Walking and running go on from the same step. From another clip, the back leg starts.
func _play_loop(clip: StringName, blend: float) -> void:
	var before: StringName = _animation.current_animation
	var share: float = -1.0
	if STEPS.has(clip):
		share = STEPS[clip] + START_STEP
		if STEPS.has(before):
			share = STEPS[clip] - STEPS[before] + _animation.current_animation_position / _animation.current_animation_length
	_animation.play(clip, blend)
	if share >= 0.0 or STEPS.has(before):
		_animation.seek(fposmod(share, 1.0) * _animation.current_animation_length)


func flash(color: Color, ticks: int = 5) -> void:
	_flash.albedo_color = color
	_flash_ticks = ticks
	_set_overlay(_flash)


## Light of one color on the edges of the body. The flash of a blow hides it for a moment.
func outline(color: Color) -> void:
	_outline = ShaderMaterial.new()
	_outline.shader = preload("res://scenes/components/outline.gdshader")
	_outline.set_shader_parameter(&"color", color)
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
	_weapon = attach(HAND, weapon_scene.instantiate() as Node3D)
	RarityGlow.paint(_weapon, rarity)
	_place_weapon()
	_weapon_rarity = rarity


## The weapon goes to the back or returns to the hand.
func sheathe(is_sheathed: bool) -> void:
	_is_sheathed = is_sheathed
	_place_weapon()


func _place_weapon() -> void:
	if _cape != null:
		_cape.set_blade(BACK_GRIP, BACK_GRIP + BACK_BLADE.normalized() * 1.2 if _is_sheathed else BACK_GRIP)
	if _weapon == null:
		return
	var holder: BoneAttachment3D = _weapon as BoneAttachment3D
	holder.bone_name = "spine" if _is_sheathed else HAND
	var rest: Transform3D = _skeleton.get_bone_global_rest(_skeleton.find_bone(holder.bone_name))
	var weapon: Node3D = holder.get_child(0) as Node3D
	if _is_sheathed:
		var up: Vector3 = -BACK_BLADE.normalized()
		weapon.transform = rest.affine_inverse() * Transform3D(Basis(Vector3.BACK, up.cross(Vector3.BACK), up), BACK_GRIP)
	else:
		weapon.transform = Transform3D(rest.basis.inverse(), Vector3.ZERO)


## The armor changes the body: some rarities have a set of their own. Without armor, -1.
func wear(rarity: int) -> void:
	dress(SETS.get(rarity, "") as String if has_pieces() else "")
	RarityGlow.paint(_skeleton, maxi(rarity, 0))
	if _weapon != null:
		RarityGlow.paint(_weapon, _weapon_rarity)


func has_pieces() -> bool:
	return _skeleton != null and _skeleton.has_node(NodePath(PIECES[0]))


## Puts on the pieces of a set, all of them or only some. An empty path returns to the own armor of the body.
func dress(path: String, pieces: Array[StringName] = PIECES) -> void:
	if path == _set_path and pieces.size() == _set.size():
		return
	for mesh: MeshInstance3D in _set:
		_meshes.erase(mesh)
		mesh.queue_free()
	_set.clear()
	_set_path = path
	if path != "":
		var source: Node = (load(path) as PackedScene).instantiate()
		for node: Node in source.find_children("*", "MeshInstance3D", true, false):
			if not pieces.has(node.name):
				continue
			var mesh: MeshInstance3D = node as MeshInstance3D
			mesh.name = "Set" + mesh.name
			mesh.owner = null
			mesh.get_parent().remove_child(mesh)
			_skeleton.add_child(mesh)
			mesh.skeleton = ^".."
			_set.append(mesh)
			_meshes.append(mesh)
		source.free()
	for mesh: MeshInstance3D in _meshes:
		if PIECES.has(mesh.name):
			mesh.visible = path == "" or not pieces.has(mesh.name)
		elif mesh.name == &"Cape":
			mesh.visible = path == ""
	_set_overlay(_outline)


func _set_overlay(material: Material) -> void:
	for mesh: MeshInstance3D in _meshes:
		mesh.material_overlay = material
