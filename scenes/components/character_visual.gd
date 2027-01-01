class_name CharacterVisual
extends Node3D
## Plays clips stretched to the ticks of the rules, flashes and holds the weapon.
## The rules never wait for an animation.

## A whole set stands on the skeleton of the hero (art/make_models.py, armor_set) and covers the pieces with the same names.
const PIECES: Array[StringName] = [&"Helm", &"Chest", &"Arms", &"Belt", &"Legs"]
## The meshes of a body of one piece.
const WHOLE: Array[StringName] = [&"Body", &"Hands"]
## Share of the loop where the left foot lands. The right one lands half a loop later.
const STEPS: Dictionary[StringName, float] = {&"run": 0.6, &"walk": 0.38, &"run_relax": 0.6, &"walk_relax": 0.38}
## How long after the step of the left foot the back leg leaves the ground, as a share of the loop.
const START_STEP: float = 0.62
const LOOPS: Array[StringName] = [&"hold", &"caught", &"idle", &"shoulder", &"run", &"walk", &"relax", &"run_relax", &"walk_relax", &"guard", &"graze", &"fly", &"glide", &"swoop", &"hover", &"down"]
## The common skeletons have several ways of standing and moving: the clip has the number of the way in the end (art/pack.py).
const WAYS: Array[String] = ["idle_", "walk_", "left_", "right_"]
## Inside the right fist: the weapon can turn there without bending the wrist.
const HAND: String = "grip_r"
## Where the sword rests, in model space: the grip over the left shoulder and the blade down across the back.
const BACK_GRIP: Vector3 = Vector3(-0.31, 1.84, 0.215)
const BACK_BLADE: Vector3 = Vector3(0.33, -0.94, 0.0)
## Metres in a second that the wings slide to give room to the weapon.
const WINGS_SLIDE: float = 0.8
## Seconds from the end of a blow to standing or running, for who has the poses bridged.
const AFTER_BLOW: float = 0.42
## And from one clip to the other version of it, in the middle.
const SWAPPED: float = 0.14

## To go from one pose of a photo to the next one.
const POSE_SECONDS: float = 0.42

signal stepped(is_running: bool)

var _animation: AnimationPlayer
var _skeleton: Skeleton3D
var _meshes: Array[MeshInstance3D] = []
var _flash: StandardMaterial3D = StandardMaterial3D.new()
var _flash_ticks: int = 0
var _contact_ticks: int = 0
var _rest_speed: float = 1.0
var _outline: ShaderMaterial
var _weapon: Node3D
var _frozen: bool = false
var _is_paused: bool = false
var _weapon_rarity: int = 0
var _is_sheathed: bool = false
var _cape: CapeCloth
var _set: Array[MeshInstance3D] = []
## The file of the chest, and the one of each piece.
var _set_path: String = ""
var _set_files: Dictionary[StringName, String] = {}
## The file of the body, when a skin changed it. Empty: the one that embody() brought.
var _body_path: String = ""
var _look: BodyLook = BodyLook.new()
## The bare head and the hair, when the helm is not seen.
var _head: Array[MeshInstance3D] = []
var _head_files: Array[String] = []
var _step_clip: StringName = &""
var _step_half: int = 0
var _held: Array[Held] = []
var _gear_asked: Array = []
var _covered: Array[StringName] = []
var _hat: GearData
var _hat_holder: BoneAttachment3D
var _mantle: GearData
var _mantle_mesh: MeshInstance3D
var _wings: Wings
var _wings_asked: Array = []
var _wings_fit: GearFit
## How far up and back they are now. It has no value until they are seen for the first time.
var _wings_room: Vector2 = Vector2.INF
var _trails: Array[BladeTrail] = []
var _jolt: Vector3 = Vector3.ZERO
var _jolt_speed: Vector3 = Vector3.ZERO
var _reaction: HitReactionController
var _rest: RestingArms
var _bridge: PoseBridge
var _lead: TurnLead
var _drink: DrinkPose
var _is_left_busy: bool = false
## The class of the body, and what it wears over the colors of the model.
var _hero_id: StringName = &""
var _is_limp: bool = false
## A pose of a photo holds the body: no clip takes its place until end_pose().
var _is_posing: bool = false


## One part of the equipment in its bone.
class Held:
	var holder: BoneAttachment3D
	var node: Node3D
	var bone: StringName
	var mount: GearMount
	var fit: Transform3D


func _ready() -> void:
	_flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_know_model()


## Changes the whole body. Whoever calls gives the weapon and the armor again.
func embody(scene: PackedScene) -> void:
	# The bottle goes with the old body, and the left hand would stay busy.
	stop_drinking()
	_drink = null
	_is_left_busy = false
	var old: Node = get_node(^"Model")
	remove_child(old)
	old.queue_free()
	_body_path = ""
	_meshes.clear()
	_set.clear()
	_set_path = ""
	_set_files = {}
	_head.clear()
	_head_files = []
	_weapon = null
	_held.clear()
	_drop_trails()
	_gear_asked = []
	_covered = []
	_hat = null
	_hat_holder = null
	_mantle = null
	_mantle_mesh = null
	_wings = null
	_wings_asked = []
	_cape = null
	_skeleton = null
	_reaction = null
	_rest = null
	_bridge = null
	_lead = null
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
		for clip: StringName in _animation.get_animation_list():
			if String(clip).right(1).is_valid_int() and WAYS.any(func(way: String) -> bool: return String(clip).begins_with(way)):
				_animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for node: Node in find_children("*", "Skeleton3D", true, false):
		_skeleton = node as Skeleton3D
	if has_pieces():
		_rest = RestingArms.new()
		_rest.active = false
		_skeleton.add_child(_rest)
	if _skeleton != null and _skeleton.find_bone("cape_0_0") >= 0:
		_cape = CapeCloth.new()
		_skeleton.add_child(_cape)
	if _skeleton != null and _skeleton.find_bone("hair_1") >= 0:
		_skeleton.add_child(HairChain.new())
	if _skeleton != null and _skeleton.find_bone("cloth0_0") >= 0:
		_skeleton.add_child(HangingCloth.new())
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)
		(node as MeshInstance3D).layers = 2
		_calm_blades((node as MeshInstance3D).mesh)
	Ink.draw(get_node(^"Model"))


## On the rim of thin blades the smoothing reads the vertex colors from outside of the triangle. They come out below zero, and the
## glow turns that broken pixel into a white ball. The whole blade takes the average of them.
func _calm_blades(mesh: Mesh) -> void:
	for i: int in mesh.get_surface_count() if mesh != null else 0:
		var material: BaseMaterial3D = mesh.surface_get_material(i) as BaseMaterial3D
		if material != null and material.vertex_color_use_as_albedo and material.resource_name in ["rust", "steel"]:
			var wear: Color = Color(0.0, 0.0, 0.0)
			var colors: PackedColorArray = mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
			for color: Color in colors:
				wear += color / colors.size()
			material.vertex_color_use_as_albedo = false
			material.albedo_color *= Color(wear.r, wear.g, wear.b)


func _physics_process(_delta: float) -> void:
	var frozen: bool = HitStop.is_active()
	if frozen != _frozen and _animation != null and not _is_limp:
		_frozen = frozen
		_animation.active = not frozen and not _is_paused
	if _contact_ticks > 0 and not frozen:
		_contact_ticks -= 1
		if _contact_ticks == 0:
			_animation.speed_scale = _rest_speed
	if _is_posing:
		# the chest goes and comes a little around the moment that is held
		_animation.speed_scale = cos(Time.get_ticks_msec() * 0.0021) * 0.02
	_bend(_delta)
	if _animation != null:
		_count_steps()
		if _wings != null:
			var clip: String = _animation.current_animation
			_wings.is_folded = clip == "dodge" or clip == "hurt"
			_wings.is_busy = clip.begins_with("attack") or clip.begins_with("skill") or clip == "spin"
			_wings.is_shouldered = clip == "run" and has_pieces() and not _held.is_empty()
			_seat_wings(_is_sheathed or clip == "sheathe", _delta)
	if _flash_ticks > 0:
		_flash_ticks -= 1
		if _flash_ticks == 0:
			_cover_wings(null)
			_set_overlay(_outline)


## Bends the whole body away from a blow. direction in the world.
func jolt(direction: Vector3, radians: float) -> void:
	var local: Vector3 = global_basis.orthonormalized().inverse() * direction
	_jolt_speed += Vector3(local.z, 0.0, -local.x) * radians * 26.0


## A spring brings the body back.
func _bend(delta: float) -> void:
	if HitStop.is_active() or (_jolt.is_zero_approx() and _jolt_speed.is_zero_approx()) or _skeleton == null:
		return
	_jolt_speed += (-_jolt * 260.0 - _jolt_speed * 20.0) * delta
	_jolt += _jolt_speed * delta
	if _jolt.length() < 0.002 and _jolt_speed.length() < 0.02:
		_jolt = Vector3.ZERO
		_jolt_speed = Vector3.ZERO
	var model: Node3D = get_node(^"Model") as Node3D
	model.basis = Basis.from_euler(_jolt.limit_length(0.55)).scaled(model.basis.get_scale())


## The light behind the blades.
func draw_trails(on: bool) -> void:
	for trail: BladeTrail in _trails:
		trail.draw_on(on)


## Another light over their own one: how much stronger, and how much of the color it takes.
func heat_trails(strong: float, tint: Color, share: float) -> void:
	for trail: BladeTrail in _trails:
		trail.heat(strong, tint, share)


func skeleton_place() -> Transform3D:
	return _skeleton.global_transform if _skeleton != null else global_transform


## What covers the forearms now. A body of one piece gives all of it.
func arm_meshes() -> Array[MeshInstance3D]:
	var arms: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in _meshes:
		if mesh.visible and mesh.skin != null and mesh.name in [&"Arms", &"SetArms", &"Body"]:
			arms.append(mesh)
	return arms


## The pieces of the weapon that are seen, in the hand or at rest.
func weapon_meshes() -> Array[MeshInstance3D]:
	var pieces: Array[MeshInstance3D] = []
	for held: Held in _held:
		for node: Node in [held.node] + held.node.find_children("*", "MeshInstance3D", true, false):
			var piece: MeshInstance3D = node as MeshInstance3D
			# What shines over the weapon has no owner of its own, and it is not the weapon.
			if piece != null and piece.visible and piece.mesh != null and piece.material_override == null:
				pieces.append(piece)
	return pieces


func has_trails() -> bool:
	return not _trails.is_empty()


func bone_point(bone: StringName) -> Vector3:
	var index: int = _skeleton.find_bone(bone) if _skeleton != null else -1
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(index).origin if index >= 0 else global_position + Vector3.UP


## A place along a bone, in metres from where it begins.
func bone_place(bone: StringName, along: float) -> Vector3:
	var index: int = _skeleton.find_bone(bone) if _skeleton != null else -1
	return _skeleton.global_transform * (_skeleton.get_bone_global_pose(index) * Vector3(0.0, along, 0.0)) if index >= 0 else global_position


## The hand or the foot that is farther ahead.
func striking_point(_clip: StringName, direction: Vector3) -> Vector3:
	var best: Vector3 = global_position + Vector3.UP * 1.3
	var far: float = 0.0
	for bone: StringName in [&"hand_r", &"hand_l", &"foot_r", &"foot_l"]:
		var point: Vector3 = bone_point(bone)
		var ahead: float = (point - global_position).dot(direction)
		if ahead > far:
			far = ahead
			best = point
	return best + direction * 0.22


func skeleton() -> Skeleton3D:
	return _skeleton


func meshes() -> Array[MeshInstance3D]:
	return _meshes


## The body and the weapon of this moment, as a thing apart that does not move. Everything in it is painted with one material.
func shade(material: Material) -> Node3D:
	var copy: Skeleton3D = Skeleton3D.new()
	for i: int in _skeleton.get_bone_count():
		copy.add_bone(_skeleton.get_bone_name(i))
		copy.set_bone_parent(i, _skeleton.get_bone_parent(i))
		copy.set_bone_rest(i, _skeleton.get_bone_rest(i))
		copy.set_bone_pose(i, _skeleton.get_bone_pose(i))
	var root: Node3D = Node3D.new()
	root.add_child(copy)
	for part: MeshInstance3D in _shaded_parts():
		var twin: MeshInstance3D = MeshInstance3D.new()
		twin.mesh = part.mesh
		twin.material_override = material
		twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copy.add_child(twin)
		if part.skin != null:
			twin.skin = part.skin
			twin.skeleton = ^".."
		else:
			twin.transform = _skeleton.global_transform.affine_inverse() * part.global_transform
	copy.transform = _skeleton.global_transform
	return root


## Puts what shade() made in the pose of now, instead of making another one. False when the body or the weapon changed since then.
func shade_again(root: Node3D) -> bool:
	var copy: Skeleton3D = root.get_child(0) as Skeleton3D
	var parts: Array[MeshInstance3D] = _shaded_parts()
	if copy.get_child_count() != parts.size() or copy.get_bone_count() != _skeleton.get_bone_count():
		return false
	for i: int in parts.size():
		if (copy.get_child(i) as MeshInstance3D).mesh != parts[i].mesh:
			return false
	for i: int in _skeleton.get_bone_count():
		copy.set_bone_pose(i, _skeleton.get_bone_pose(i))
	for i: int in parts.size():
		if parts[i].skin == null:
			(copy.get_child(i) as MeshInstance3D).transform = _skeleton.global_transform.affine_inverse() * parts[i].global_transform
	copy.transform = _skeleton.global_transform
	return true


func _shaded_parts() -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = _meshes.duplicate()
	if not _is_sheathed:
		for held: Held in _held:
			if held.node is MeshInstance3D:
				parts.append(held.node as MeshInstance3D)
			for mesh: Node in held.node.find_children("*", "MeshInstance3D", true, false):
				# The heat of the strength over the weapon is not the weapon.
				if not mesh.has_meta(&"glow"):
					parts.append(mesh as MeshInstance3D)
	return parts.filter(func(part: MeshInstance3D) -> bool: return part.visible)


## The clip lets go of the body, which stays in the pose of the moment.
func go_limp() -> void:
	_is_limp = true
	stop_drinking()
	if _rest != null:
		_rest.let_go()
	if _bridge != null:
		_bridge.let_go()
	if _lead != null:
		_lead.let_go()
	if _animation != null:
		_animation.stop(true)
		_animation.active = false
	_step_clip = &""


## The clips take the body again. pose: where it is now, from which it goes to the next clip in some ticks.
func wake(pose: Dictionary[int, Transform3D], ticks: int) -> void:
	_is_limp = false
	_frozen = false
	_animation.active = true
	_jolt = Vector3.ZERO
	_jolt_speed = Vector3.ZERO
	var model: Node3D = get_node(^"Model") as Node3D
	model.basis = Basis.IDENTITY.scaled(model.basis.get_scale())
	var root: int = _skeleton.find_bone(&"root")
	_skeleton.set_bone_pose_position(root, _skeleton.get_bone_rest(root).origin)
	_skeleton.set_bone_pose_rotation(root, Quaternion.IDENTITY)
	reaction().recover(pose, ticks)


func is_limp() -> bool:
	return _is_limp


func reaction() -> HitReactionController:
	if _reaction == null and _skeleton != null:
		_reaction = HitReactionController.new()
		_skeleton.add_child(_reaction)
	return _reaction


## The struck part gives in. where and direction in the world.
func flinch(where: Vector3, direction: Vector3, strength: float) -> void:
	if _skeleton != null and not _is_limp:
		reaction().flinch(RagdollController.struck_bone(_skeleton, where), direction, strength)


## Clips made for every body with our bones. The height of the hips follows the size of this one.
func learn(library: PackedScene) -> void:
	var own: AnimationLibrary = _animation.get_animation_library(&"") if _animation != null else null
	if own == null or _skeleton == null:
		return
	var teacher: Node = library.instantiate()
	var source: AnimationPlayer = teacher.find_children("*", "AnimationPlayer", true, false)[0]
	var bones: Skeleton3D = teacher.find_children("*", "Skeleton3D", true, false)[0]
	var size: float = _skeleton.get_bone_global_rest(_skeleton.find_bone(&"hips")).origin.y / bones.get_bone_global_rest(bones.find_bone(&"hips")).origin.y
	var path: String = String((_animation.get_node(_animation.root_node) as Node).get_path_to(_skeleton))
	for clip: StringName in source.get_animation_list():
		if own.has_animation(clip):
			continue
		var copy: Animation = source.get_animation(clip).duplicate(true)
		for track: int in range(copy.get_track_count() - 1, -1, -1):
			var bone: String = copy.track_get_path(track).get_concatenated_subnames()
			var type: Animation.TrackType = copy.track_get_type(track)
			if _skeleton.find_bone(bone) < 0 or type == Animation.TYPE_SCALE_3D or (type == Animation.TYPE_POSITION_3D and bone != "hips"):
				copy.remove_track(track)
				continue
			copy.track_set_path(track, NodePath(path + ":" + bone))
			if type == Animation.TYPE_POSITION_3D:
				for key: int in copy.track_get_key_count(track):
					copy.track_set_key_value(track, key, (copy.track_get_key_value(track, key) as Vector3) * size)
		if clip in LOOPS:
			copy.loop_mode = Animation.LOOP_LINEAR
		own.add_animation(clip, copy)
	teacher.free()



## Where the hips are in the first moment of a clip, in model space.
func first_hips(clip: StringName) -> Vector3:
	var animation: Animation = _animation.get_animation(clip)
	for track: int in animation.get_track_count():
		if animation.track_get_type(track) == Animation.TYPE_POSITION_3D and animation.track_get_path(track).get_concatenated_subnames() == "hips":
			return animation.position_track_interpolate(track, 0.0)
	return Vector3.ZERO


func _drop_trails() -> void:
	for trail: BladeTrail in _trails:
		remove_child(trail)
		trail.queue_free()
	_trails.clear()


func _make_trails(tint: Color) -> void:
	_drop_trails()
	for held: Held in _held:
		var trail: BladeTrail = BladeTrail.new()
		if trail.follow(held.node, tint, 1.5 - tint.get_luminance() * 0.8):
			add_child(trail)
			_trails.append(trail)
		else:
			trail.free()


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


func current_clip() -> String:
	return _animation.current_animation if _animation != null else ""


## The body stays as it is, like a doll, until it is told to go on.
func pause(on: bool) -> void:
	if _animation != null and not _is_limp and on != _is_paused:
		_is_paused = on
		_animation.active = not on and not _frozen


## How far the clip of now has gone, from 0 to 1.
func clip_share() -> float:
	return _animation.current_animation_position / _animation.current_animation_length if _animation != null and _animation.is_playing() else 0.0


func has_clip(clip: StringName) -> bool:
	return _animation != null and _animation.has_animation(clip)


## From now on each blow starts from the pose where the body is, and what comes after a blow too.
func bridge_poses(on: bool) -> void:
	if on == (_bridge != null) or _skeleton == null:
		return
	if on:
		_bridge = PoseBridge.new()
		_skeleton.add_child(_bridge)
		# before the cape, the arms at rest and the flinch, that work over the final pose
		_skeleton.move_child(_bridge, 0)
		_lead = TurnLead.new()
		_skeleton.add_child(_lead)
		_skeleton.move_child(_lead, 1)
	else:
		_bridge.queue_free()
		_bridge = null
		_lead.queue_free()
		_lead = null


## Right after a clip begins: the way to it goes over the feet, as who gets up from a crouch.
func rise(seconds: float) -> void:
	if _bridge != null:
		_bridge.cross(seconds, true)


## The head and the chest go ahead of the hips to where the body still has to turn, in radians.
func lead_turn(left: float) -> void:
	if _lead != null:
		_lead.left = left


## The arm that brings the potion to the mouth, over the clips. Null in who has no arms of ours.
func drink_pose() -> DrinkPose:
	if _drink == null and _skeleton != null and _skeleton.find_bone(&"fore_l") >= 0:
		_drink = DrinkPose.new()
		_drink.active = false
		_drink.hand_taken.connect(func(is_taken: bool) -> void:
			_is_left_busy = is_taken
			_place_weapon())
		_skeleton.add_child(_drink)
		# After the bridge, and before the cape, the arms at rest and the flinch.
		_skeleton.move_child(_drink, 1 if _bridge != null else 0)
	return _drink


func stop_drinking() -> void:
	if _drink != null:
		_drink.stop()


## Stops at one moment of a clip and stays there, breathing. share: from 0 to 1.
func hold_pose(clip: StringName, share: float) -> void:
	if not has_clip(clip):
		return
	_is_posing = true
	_contact_ticks = 0
	if _rest != null:
		_rest.is_resting = false
		_rest.is_on_guard = false
	if _bridge != null:
		_bridge.cross(POSE_SECONDS)
	_animation.stop(true)
	_animation.play(clip, 0.0)
	_animation.seek(_animation.current_animation_length * clampf(share, 0.0, 1.0), true)
	_animation.speed_scale = 0.0


## The next clip that is asked for takes the body back.
func end_pose() -> void:
	if not _is_posing:
		return
	_is_posing = false
	if _bridge != null:
		_bridge.cross(POSE_SECONDS)
	_animation.stop(true)


## With ticks above zero the clip is stretched to last exactly that long. Pace matches loops to the ground speed.
func play(clip: StringName, ticks: int = 0, blend: float = 0.08, pace: float = 1.0, contact: float = 0.0, contact_ticks: int = 0) -> void:
	if _is_posing:
		return
	_contact_ticks = 0
	if not has_clip(clip):
		return
	if _rest != null:
		_rest.is_resting = RestingArms.CLIPS.has(clip)
		_rest.is_on_guard = clip == &"idle"
	_animation.speed_scale = pace
	if ticks <= 0:
		if _animation.current_animation != clip:
			if _bridge != null and not LOOPS.has(_animation.current_animation):
				_bridge.cross(maxf(blend, AFTER_BLOW))
				blend = 0.0
			_play_loop(clip, blend)
		return
	if _bridge != null:
		_bridge.cross(blend)
	_animation.stop(true)
	var length: float = _animation.get_animation(clip).length * 60.0
	_animation.play(clip, blend)
	if contact <= 0.0 or contact_ticks <= 0 or contact_ticks >= ticks:
		_animation.speed_scale = length / ticks
		return
	# The clip runs to the pose of the blow, then goes back with what is left.
	_animation.speed_scale = length * contact / contact_ticks
	_contact_ticks = contact_ticks
	_rest_speed = length * (1.0 - contact) / (ticks - contact_ticks)


## A piece of a clip at once, with nothing between it and the pose of before. from and to in frames of 1/60 s.
func cut_in(clip: StringName, from: float, to: float, ticks: int) -> void:
	_contact_ticks = 0
	if not has_clip(clip):
		return
	_animation.stop(true)
	_animation.play(clip, 0.0)
	_animation.seek(from / 60.0, true)
	_animation.speed_scale = (to - from) / maxi(ticks, 1)


## A loop that follows the speed of the body, also backwards. phase: where a new loop starts, or -1 to go on from the share of the last one.
func roam(clip: StringName, pace: float, blend: float, phase: float = -1.0) -> void:
	if _is_posing:
		return
	if _animation.current_animation != clip:
		var share: float = phase
		if share < 0.0:
			share = _animation.current_animation_position / _animation.current_animation_length if _animation.is_playing() else 0.0
		_contact_ticks = 0
		_animation.play(clip, blend)
		_animation.seek(fposmod(share, 1.0) * _animation.current_animation_length)
	_animation.speed_scale = pace


## Goes on from the same moment in another clip that began with the same poses.
func swap(clip: StringName, ticks_left: int) -> void:
	if not has_clip(clip):
		return
	var at: float = _animation.current_animation_position
	_contact_ticks = 0
	if _bridge != null:
		_bridge.cross(SWAPPED)
	_animation.play(clip, 0.0 if _bridge != null else 0.05)
	_animation.seek(at)
	_animation.speed_scale = maxf(_animation.get_animation(clip).length - at, 0.01) * 60.0 / maxi(ticks_left, 1)


## A place along the weapon of the right hand, in metres from the grip.
func blade_point(along: float) -> Vector3:
	return bone_point(&"grip_r") + blade_way() * along


func blade_way() -> Vector3:
	var bone: int = _skeleton.find_bone(&"grip_r")
	var ahead: Vector3 = _skeleton.get_bone_global_rest(bone).basis.inverse() * Vector3.FORWARD
	return (_skeleton.global_basis * _skeleton.get_bone_global_pose(bone).basis * ahead).normalized()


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


## with_wings: what is on the back takes the color too, as when the whole hero melts in his shadow.
func flash(color: Color, ticks: int = 5, with_wings: bool = false) -> void:
	_flash.albedo_color = color
	_flash_ticks = ticks
	_set_overlay(_flash)
	_cover_wings(_flash if with_wings else null)


func _cover_wings(material: Material) -> void:
	if _wings == null:
		return
	for mesh: Node in _wings.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = material


## Light of one color on the edges of the body. The flash of a blow hides it for a moment.
## Transparent takes it off.
func outline(color: Color) -> void:
	if color.a == 0.0:
		_outline = null
		_set_overlay(null)
		return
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
	_off_the_ground(thing)
	Ink.draw(thing)
	return attachment


## A weapon without an equipment of its own. The scene points to -Z with the grip at the origin, in model space.
func hold(weapon_scene: PackedScene, rarity: int = 0) -> void:
	_drop_weapon()
	if _skeleton == null or weapon_scene == null:
		return
	var mount: GearMount = GearMount.new()
	mount.bone = HAND
	mount.rest_bone = &"spine"
	mount.rest_grip = BACK_GRIP
	mount.rest_way = BACK_BLADE
	_hold_part(weapon_scene.instantiate() as Node3D, mount, Transform3D.IDENTITY)
	RarityGlow.paint(_weapon, rarity)
	_weapon_rarity = rarity
	_make_trails(Vfx.ICE)
	_place_weapon()


## Puts an equipment in the hands, with the adjustment of the class.
func hold_gear(gear: GearData, hero: StringName, rarity: int = 0, effects: bool = true, tint: Color = Vfx.ICE) -> void:
	var asked: Array = [gear, hero, rarity, effects]
	if asked == _gear_asked:
		return
	_drop_weapon()
	_gear_asked = asked
	var scene: Node3D = gear.make()
	for mount: GearMount in gear.mounts:
		var part: Node3D = scene.get_node(NodePath(mount.part)) as Node3D if mount.part != &"" else scene
		if part != scene:
			part.owner = null
			for child: Node in part.get_children():
				child.owner = null
			scene.remove_child(part)
		_hold_part(part, mount, gear.fit_for(hero))
		if rarity > 0:
			_shine(part, Rarity.COLORS[rarity])
	if not gear.mounts.is_empty() and gear.mounts[0].part != &"":
		scene.free()
	_covered = gear.hides
	_show_covered(false)
	if effects and gear.mist == GearData.Mist.SMOKE:
		# each one of the pair burns
		for held: Held in _held:
			held.node.get_node(^"Tip").add_child(GearMist.make(gear.mist))
	elif effects and gear.mist != GearData.Mist.NONE and tip() != null:
		tip().add_child(GearMist.make(gear.mist))
	if not gear.casts:
		_make_trails(tint)
	_place_weapon()


## The point of the weapon, where the magic comes from.
func tip() -> Node3D:
	return _held[0].node.get_node_or_null(^"Tip") as Node3D if not _held.is_empty() else null


## The pair of wings on the back, or none.
func wear_wings(gear: GearData, hero: StringName, effects: bool = true) -> void:
	var asked: Array = [gear, hero, effects]
	if asked == _wings_asked:
		return
	_wings_asked = asked
	if _wings != null:
		_wings.get_parent().queue_free()
		_wings = null
	if gear == null or _skeleton == null:
		return
	_wings = Wings.new()
	_wings.setup(gear.make())
	var bone: StringName = gear.mounts[0].bone
	var holder: Node3D = Node3D.new()
	holder.add_child(_wings)
	attach(bone, holder)
	_wings_fit = gear.place_for(hero)
	_wings_room = Vector2.INF
	_seat_wings(_is_sheathed, 0.0)
	if effects and gear.mist != GearData.Mist.NONE:
		_wings.add_child(GearMist.make(gear.mist))


## A hat over the head of the body, or over the helm, which it covers at the next wear(). Null: none.
func wear_hat(gear: GearData, hero: StringName) -> void:
	if gear == _hat:
		return
	_hat = gear
	if _hat_holder != null:
		_hat_holder.queue_free()
		_hat_holder = null
	if gear == null or _skeleton == null:
		return
	var hat: Node3D = gear.make()
	_hat_holder = attach(gear.mounts[0].bone, hat) as BoneAttachment3D
	hat.transform = _skeleton.get_bone_global_rest(_skeleton.find_bone(gear.mounts[0].bone)).affine_inverse() * gear.fit_for(hero)


## A mantle over the shoulders. It is tied to the trunk and to the arms of this body, so its sides rise with them. Null: none.
func wear_mantle(gear: GearData, hero: StringName) -> void:
	if gear == _mantle:
		return
	_mantle = gear
	if _mantle_mesh != null:
		_mantle_mesh.get_parent().remove_child(_mantle_mesh)
		_mantle_mesh.queue_free()
		_mantle_mesh = null
	if gear == null or _skeleton == null:
		return
	var scene: Node3D = gear.make()
	var mesh: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mesh.owner = null
	mesh.get_parent().remove_child(mesh)
	scene.free()
	var place: Transform3D = _mantle_place(hero)
	var ties: Skin = Skin.new()
	for i: int in mesh.skin.get_bind_count():
		var bone: StringName = mesh.skin.get_bind_name(i)
		ties.add_named_bind(bone, _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).affine_inverse() * place)
	mesh.skin = ties
	mesh.transform = Transform3D.IDENTITY
	mesh.name = "Mantle"
	_skeleton.add_child(mesh)
	mesh.skeleton = ^".."
	_off_the_ground(mesh)
	Ink.draw(mesh)
	_mantle_mesh = mesh


## From the points of the mantle, whose origin is the base of the neck, to the ones of this body.
func _mantle_place(hero: StringName) -> Transform3D:
	var fit: Transform3D = _mantle.fit_for(hero)
	return Transform3D(fit.basis, fit.origin + _skeleton.get_bone_global_rest(_skeleton.find_bone(&"head")).origin)


## Where the worn mantle is, for tools/mantle_bake.gd.
func mantle_place() -> Transform3D:
	return _mantle_place(_hero_id)


## What would come out through the mantle is not drawn.
func _seat_mantle() -> void:
	if _skeleton == null or _mantle == null or _mantle_mesh == null:
		return
	for part: MeshInstance3D in _meshes:
		if part.skin == null or not part.visible:
			continue
		_draw_less(part, MantleCut.under(part.mesh, part.skin, _mantle_mesh.mesh, _mantle_place(_hero_id)))


## Before the mantle and the hat take their parts.
func _make_whole() -> void:
	for part: MeshInstance3D in _meshes:
		if part.has_meta(&"whole"):
			part.mesh = part.get_meta(&"whole")
			part.remove_meta(&"whole")


func _draw_less(part: MeshInstance3D, cut: Mesh) -> void:
	if cut == part.mesh:
		return
	if not part.has_meta(&"whole"):
		part.set_meta(&"whole", part.mesh)
	part.mesh = cut


## The hat rises for the helm that is under it, and what would come out through the hat is not drawn.
func _seat_hat() -> void:
	if _skeleton == null:
		return
	var place: Transform3D = Transform3D.IDENTITY
	var hat: MeshInstance3D = null
	if _hat != null and _hat_holder != null:
		place = _hat.fit_for(_hero_id)
		if has_pieces() and _look.shows_helm:
			var room: Vector2 = _hat.place_for(_hero_id).rooms.get(_set_path.get_file().get_basename(), Vector2.ZERO)
			place.origin += Vector3(0.0, room.x, room.y)
		var root: Node3D = _hat_holder.get_child(0) as Node3D
		root.transform = _skeleton.get_bone_global_rest(_skeleton.find_bone(_hat.mounts[0].bone)).affine_inverse() * place
		hat = root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		place *= hat.transform
	for part: MeshInstance3D in _meshes:
		if hat != null and not _hat.is_mask and part.skin != null and part.visible:
			_draw_less(part, HatCut.under(part.mesh, hat.mesh, _into_own_body(part).affine_inverse() * place))


## A helm cut from another body was made for a head at another height, and the bones of this one move it: from its points to this body.
func _into_own_body(part: MeshInstance3D) -> Transform3D:
	if has_pieces() or part.name != &"SetHelm":
		return Transform3D.IDENTITY
	for i: int in part.skin.get_bind_count():
		if part.skin.get_bind_name(i) == &"head":
			return _skeleton.get_bone_global_rest(_skeleton.find_bone(&"head")) * part.skin.get_bind_pose(i)
	return Transform3D.IDENTITY


## The root of the wings lies on the plates, between the shoulder blades, and turns with the trunk. With the weapon on the back it lies
## on the weapon instead.
func _seat_wings(over_weapon: bool, delta: float) -> void:
	var room: Vector2 = _wings_fit.rooms.get(_set_path.get_file().get_basename(), Vector2.ZERO)
	if over_weapon and not _held.is_empty() and _wings_fit.rest_room != Vector2.ZERO:
		room = _wings_fit.rest_room
	_wings_room = room if _wings_room == Vector2.INF else _wings_room.move_toward(room, WINGS_SLIDE * delta)
	var bone: Transform3D = _skeleton.get_bone_global_rest(_skeleton.find_bone("spine"))
	(_wings.get_parent() as Node3D).transform = bone.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0.0, _wings_room.x, _wings_room.y)) * _wings_fit.to_transform()


## The cracks of the ground are painted only on the first layer.
func _off_the_ground(part: Node3D) -> void:
	for node: Node in [part] + part.find_children("*", "MeshInstance3D", true, false):
		if node is MeshInstance3D:
			(node as MeshInstance3D).layers = 2


func _shine(part: Node3D, color: Color) -> void:
	var sheen: ShaderMaterial = ShaderMaterial.new()
	sheen.shader = preload("res://scenes/gear/sheen.gdshader")
	sheen.set_shader_parameter(&"color", color)
	for node: Node in [part] + part.find_children("*", "MeshInstance3D", true, false):
		if node is MeshInstance3D:
			(node as MeshInstance3D).material_overlay = sheen


func _hold_part(part: Node3D, mount: GearMount, fit: Transform3D) -> void:
	var bone: StringName = mount.bone if _skeleton.find_bone(mount.bone) >= 0 else mount.spare_bone
	part.transform = Transform3D.IDENTITY
	var held: Held = Held.new()
	held.holder = attach(bone, part) as BoneAttachment3D
	held.node = part
	held.bone = bone
	held.mount = mount
	held.fit = fit
	_held.append(held)
	if _weapon == null:
		_weapon = held.holder


func _drop_weapon() -> void:
	for held: Held in _held:
		held.holder.queue_free()
	_held.clear()
	_drop_trails()
	_weapon = null
	_gear_asked = []
	_show_covered(true)
	_covered = []


func _show_covered(shown: bool) -> void:
	for mesh: MeshInstance3D in _meshes:
		if _covered.has(mesh.name) and not (mesh.name in WHOLE and _set_files.has(mesh.name)):
			mesh.visible = shown
		elif String(mesh.name).begins_with("Set") and _covered.has(StringName(String(mesh.name).trim_prefix("Set"))):
			mesh.visible = shown


## The weapon goes to its resting place or returns to the hand.
func sheathe(is_sheathed: bool) -> void:
	_is_sheathed = is_sheathed
	_place_weapon()


func _place_weapon() -> void:
	var on_back: Held = null
	for held: Held in _held:
		var rests: bool = (_is_sheathed or (_is_left_busy and String(held.bone).ends_with("_l"))) and held.mount.rest_bone != &""
		if rests and held.mount.rest_bone == &"spine":
			on_back = held
		held.holder.bone_name = held.mount.rest_bone if rests else held.bone
		var rest: Transform3D = _skeleton.get_bone_global_rest(_skeleton.find_bone(held.holder.bone_name))
		held.node.transform = (rest.affine_inverse() * held.mount.rest_transform() if rests else Transform3D(rest.basis.inverse(), Vector3.ZERO)) * held.fit
	if _cape != null:
		if on_back != null:
			_cape.set_blade(on_back.mount.rest_grip, on_back.mount.rest_grip + on_back.mount.rest_way.normalized() * 1.2)
		else:
			_cape.set_blade(BACK_GRIP, BACK_GRIP)


## Man or woman, hair and helm. It is seen at the next wear().
func take_look(look: BodyLook) -> void:
	_look = look.copy()


## Weapon, wings, look and armor of the sheet, on the body of that class.
func show_sheet(sheet: HeroSheet, hero: HeroClass) -> void:
	_take_body(sheet.body_path(), hero)
	if sheet.weapon_look != null:
		hold_gear(sheet.weapon_look, hero.id, sheet.weapon.rarity, sheet.shows_gear_effects, hero.trail_color)
	else:
		hold(sheet.weapon_scene(), sheet.weapon.rarity)
	wear_wings(sheet.wings, hero.id, sheet.shows_gear_effects)
	wear_hat(sheet.hat, hero.id)
	wear_mantle(sheet.shown_mantle(), hero.id)
	take_look(sheet.body_look)
	wear_sheet(sheet)


## Only the armor of the sheet, on a body that is already the one of it.
func wear_sheet(sheet: HeroSheet) -> void:
	_hero_id = sheet.hero.id
	wear(sheet.armor_rarity(), sheet.armor_look(), sheet.helm_look(), sheet.gloves_look(), sheet.is_covered())


## A skin can be another body of the same class. The clip goes on from where it was.
func _take_body(path: String, hero: HeroClass) -> void:
	if path == (_body_path if _body_path != "" else hero.model_path):
		return
	# A clip that came to its end, like the fall, stays at its last moment.
	var is_over: bool = _animation.current_animation == ""
	var clip: String = _animation.assigned_animation
	var at: float = 0.0 if is_over else _animation.current_animation_position
	var pace: float = _animation.speed_scale
	var was_bridged: bool = _bridge != null
	embody(load(path) as PackedScene)
	_body_path = path
	bridge_poses(was_bridged)
	if clip != "" and has_clip(clip):
		_animation.play(clip, 0.0, 1.0)
		_animation.seek(_animation.get_animation(clip).length if is_over else at, true)
		_animation.speed_scale = pace


## The armor changes the body: some rarities have a set or a dye of their own. Without armor, -1.
## With a skin over it, the body has the look of another rarity, and the light of the gems is still the one of the armor.
## The helm and the gloves can be of other sets. The body of the warrior is made of pieces; the other classes mix the ones of BodyKits,
## unless a skin covers everything.
func wear(rarity: int, look: int = rarity, helm: int = look, gloves: int = look, is_covered: bool = true) -> void:
	var dyes: Dictionary[StringName, Array] = {}
	if has_pieces():
		dress(_look.set_path(look), _look.set_path(helm), _look.set_path(gloves))
	elif is_covered and _is_bare():
		dyes = _mix(Rarity.RARE, Rarity.RARE, Rarity.RARE)
	elif is_covered or not BodyKits.has(_hero_id):
		_stand_whole()
	else:
		dyes = _mix(look, helm, gloves)
	if _rest != null:
		_rest.fit(_look, look)
	var files: Array[String] = []
	if has_pieces() and not _look.shows_helm:
		files.assign([_look.head_path(), _look.hair_path(look, _hat != null), _look.mask_path()])
	bare_head(files)
	_make_whole()
	# the mantle first: what it takes was measured on whole bodies
	_seat_mantle()
	_seat_hat()
	_dye([] if has_pieces() else GearSkin.dyes_of(_hero_id, look) if is_covered else [], dyes)
	_show_covered(_covered.is_empty())
	# The plates of another set leave another room behind the back.
	_wings_room = Vector2.INF
	RarityGlow.paint(_skeleton, maxi(rarity, 0))
	if _weapon != null and _gear_asked.is_empty():
		RarityGlow.paint(_weapon, _weapon_rarity)


## The body of one piece, as the class or a skin has it.
func _stand_whole() -> void:
	dress("")
	for mesh: MeshInstance3D in _meshes:
		if mesh.name in WHOLE:
			mesh.visible = true


## Another mantle took the place of the one that is part of this body.
func _is_bare() -> bool:
	return _mantle != null and BodyKits.BARE.has(_body_path.get_file().get_basename())


## The chest of this body with the helm and the gloves of any body of the class. Gives the dyes of each mesh.
## With the three from the same set it is the body of one piece, which has no cuts.
func _mix(look: int, helm: int, gloves: int) -> Dictionary[StringName, Array]:
	var looks: Dictionary[StringName, int] = {&"Helm": helm, &"Chest": look, &"Arms": gloves, &"Hands": gloves}
	var files: Dictionary[StringName, String] = {}
	var dyes: Dictionary[StringName, Array] = {}
	for piece: StringName in looks:
		files[piece] = BodyKits.pieces_of(_hero_id, looks[piece])
		if _is_bare():
			files[piece] = BodyKits.bare_of(files[piece])
		dyes[StringName("Set" + piece)] = BodyKits.dyes_of(_hero_id, looks[piece])
	for mesh: StringName in WHOLE:
		dyes[mesh] = dyes[&"SetChest"]
	if not _is_bare() and looks.keys().all(func(piece: StringName) -> bool: return files[piece] == files[&"Chest"] and dyes[StringName("Set" + piece)] == dyes[&"SetChest"]):
		_stand_whole()
		return dyes
	if files != _set_files:
		dress("")
		_set_files = files
		_put_on(files)
		_set_overlay(_outline)
	for mesh: MeshInstance3D in _meshes:
		if mesh.name in WHOLE:
			mesh.visible = false
	return dyes


## Cloth and metal in other colors, for all or for the meshes that have their own. Without dyes, the colors of the model come back.
func _dye(dyes: Array, by_mesh: Dictionary[StringName, Array] = {}) -> void:
	for mesh: MeshInstance3D in _meshes:
		var mine: Array = by_mesh.get(mesh.name, dyes)
		if mesh.get_meta(&"dyes", []) == mine:
			continue
		mesh.set_meta(&"dyes", mine)
		for surface: int in mesh.mesh.get_surface_count() if mesh.mesh != null else 0:
			var plain: Material = Ink.twin_of(mesh.mesh.surface_get_material(surface))
			# Lights keep their color.
			if plain != null:
				mesh.set_surface_override_material(surface, plain if mine.is_empty() else Ink.Paint.dyed(plain, mine[0], mine[1], mine[2] if mine.size() > 2 else {}))


func has_pieces() -> bool:
	return _skeleton != null and _skeleton.has_node(NodePath(PIECES[0]))


## Puts on the pieces of a set, the helm and the gloves of others if it is asked. An empty path returns to the own armor of the body.
func dress(path: String, helm: String = path, gloves: String = path) -> void:
	var files: Dictionary[StringName, String] = {}
	if path != "":
		for piece: StringName in PIECES:
			files[piece] = helm if piece == &"Helm" else gloves if piece == &"Arms" else path
	if path == _set_path and files == _set_files:
		return
	for mesh: MeshInstance3D in _set:
		_meshes.erase(mesh)
		# out of the tree at once, or the next one with the same name would be renamed
		_skeleton.remove_child(mesh)
		mesh.queue_free()
	_set.clear()
	_set_path = path
	_set_files = files
	_put_on(files)
	for mesh: MeshInstance3D in _meshes:
		if PIECES.has(mesh.name):
			mesh.visible = path == ""
		elif mesh.name == &"Cape":
			mesh.visible = path == ""
	_set_overlay(_outline)


## Takes from each file the pieces that are asked of it.
func _put_on(files: Dictionary[StringName, String]) -> void:
	var sources: Array[String] = []
	for file: String in files.values():
		if not sources.has(file):
			sources.append(file)
	for file: String in sources:
		var source: Node = (load(file) as PackedScene).instantiate()
		for node: Node in source.find_children("*", "MeshInstance3D", true, false):
			if files.get(node.name, "") == file:
				_set.append(_join(node as MeshInstance3D, "Set"))
		source.free()


## A mesh of another file goes to the skeleton of this body.
func _join(mesh: MeshInstance3D, prefix: String) -> MeshInstance3D:
	mesh.name = prefix + mesh.name
	mesh.owner = null
	mesh.get_parent().remove_child(mesh)
	_skeleton.add_child(mesh)
	mesh.skeleton = ^".."
	mesh.layers = 2
	Ink.draw(mesh)
	_meshes.append(mesh)
	return mesh


## Takes the helm off and shows the head, the hair and the mask of these files. Without files the helm comes back.
func bare_head(files: Array[String]) -> void:
	if files != _head_files:
		for mesh: MeshInstance3D in _head:
			_meshes.erase(mesh)
			# out of the tree at once, or the next one with the same name would be renamed
			_skeleton.remove_child(mesh)
			mesh.queue_free()
		_head.clear()
		_head_files = files.duplicate()
		for file: String in files:
			if file == "":
				continue
			var source: Node = (load(file) as PackedScene).instantiate()
			for node: Node in source.find_children("*", "MeshInstance3D", true, false):
				_head.append(_join(node as MeshInstance3D, "Bare"))
			source.free()
		_set_overlay(_outline)
	for mesh: MeshInstance3D in _meshes:
		if mesh.name == &"SetHelm" or (mesh.name == PIECES[0] and (_set_path == "" or not files.is_empty())):
			mesh.visible = files.is_empty()


func _set_overlay(material: Material) -> void:
	for mesh: MeshInstance3D in _meshes:
		mesh.material_overlay = material
