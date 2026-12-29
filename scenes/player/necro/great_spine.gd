class_name GreatSpine
extends Rite
## Espinhaço: a spine tears the ground in a line, and at the end of it the ribs close over the last one.

const BONES: PackedScene = preload("res://assets/models/great_spine.glb")
const CAGE: AttackData = preload("res://data/attacks/necro_cage.tres")
const STEP: float = 0.92
const PACE: int = 2
const PAIRS: int = 4
const OPEN: float = 1.15
const SHUT_TICKS: int = 6
const STAY: int = 78
const SINK: int = 34
const DEEP: float = 3.4

class Bone:
	var node: Node3D
	var home: Vector3
	var born: int
	var is_rib: bool
	var side: float

var _bones: Array[Bone] = []
var _spots: Array[Vector3] = []
var _struck: Array[Hurtbox] = []
var _meshes: Array[MeshInstance3D] = []
var _kinds: Dictionary[String, Mesh] = {}
var _cage_at: Vector3
var _cage_born: int = 0
var _shuts: int = 0


func _open(_spot: Vector3) -> void:
	var source: Node = BONES.instantiate()
	for node: Node in source.find_children("*", "MeshInstance3D", true, false):
		_kinds[String(node.name)] = (node as MeshInstance3D).mesh
	source.free()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from: Vector3 = player.global_position
	var last: Enemy = _last_in_the_way(from)
	var length: float = clampf((last.global_position - from).dot(way) - 0.6, 2.4, attack.reach) if last != null else attack.reach
	var at: Vector3 = from
	var far: float = 1.5
	while far <= length:
		var next: Vector3 = effects.ground(Vector3(from.x + way.x * far, at.y, from.z + way.z * far))
		if absf(next.y - at.y) > 1.2 or not HitQuery.is_clear(space, at, next):
			break
		_spots.append(next)
		at = next
		far += STEP
	if last != null and far > length:
		# on the line of the spine, a little to the side of who is caught
		var off: Vector3 = last.global_position - from
		off.y = 0.0
		var aside: Vector3 = off - way * off.dot(way)
		at = effects.ground(from + way * off.dot(way) + aside * 0.6)
	_cage_at = at
	_cage_born = _spots.size() * PACE + 3
	_shuts = _cage_born + 9
	for i: int in _spots.size():
		var bone: Bone = _put("Spike_%d" % (i % 3), _spots[i], i * PACE + 1)
		var grown: float = lerpf(0.62, 1.12, float(i) / maxi(_spots.size() - 1, 1))
		bone.node.basis = Basis(Vector3.UP, ViewMath.facing_yaw(way) + sin(i * 2.4) * 0.14).scaled(Vector3.ONE * grown)
	var across: Vector3 = way.cross(Vector3.UP)
	for i: int in PAIRS:
		for side: float in [-1.0, 1.0]:
			var size: float = 1.0 - 0.09 * absf(i - 1.5)
			var bone: Bone = _put("Rib", _cage_at + way * (i - 1.5) * 0.62 + across * side * 1.42 * size, _cage_born + i)
			bone.is_rib = true
			bone.side = side
			bone.node.set_meta(&"size", size)
	effects.play_at(&"brute_slam", from + way, 1.25)


func _last_in_the_way(from: Vector3) -> Enemy:
	var best: Enemy
	var far: float = 0.0
	for enemy: Enemy in enemies(from, attack.reach + 1.0):
		var off: Vector3 = enemy.global_position - from
		off.y = 0.0
		var along: float = off.dot(way)
		if along > far and (off - way * along).length() < attack.radius * 0.8 + enemy.hurtbox.body_radius * 0.5:
			far = along
			best = enemy
	return best


func _put(kind: String, where: Vector3, born: int) -> Bone:
	var bone: Bone = Bone.new()
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = _kinds[kind]
	bone.node = mesh
	bone.home = where
	bone.born = born
	add_child(mesh)
	mesh.global_position = where + Vector3.DOWN * DEEP
	mesh.visible = false
	_bones.append(bone)
	return bone


func _tick() -> void:
	if ticks == 1:
		_meshes = NecroPaint.dress(self, 0.12, 0.13)
		NecroPaint.tell(_meshes, &"heat", 0.8)
	for i: int in _spots.size():
		if ticks == i * PACE + 1:
			_erupt(i)
	for bone: Bone in _bones:
		_move(bone)
	if ticks == _cage_born:
		effects.quake(_cage_at, 1.9, &"gate_open")
		effects.card(HERO, &"skill_4", _cage_at, 4.6)
	if ticks == _shuts + SHUT_TICKS:
		_bite()
	var over: int = ticks - _shuts - STAY
	if over == 0:
		effects.dust(_cage_at, way, 8)
	if over > 0:
		NecroPaint.tell(_meshes, &"dissolve", float(over) / SINK)
	else:
		NecroPaint.tell(_meshes, &"heat", lerpf(1.0, 0.0, clampf((ticks - _shuts) / 50.0, 0.0, 1.0)))
	if over >= SINK:
		queue_free()


func _erupt(i: int) -> void:
	var where: Vector3 = _spots[i]
	strike(where, attack.radius, attack, _struck, way)
	if i % 2 == 0:
		effects.quake(where, 1.0)
	if i % 3 == 0:
		effects.card(HERO, &"attack_3", where, 2.6)
		effects.play_at(&"brute_step", where, 0.9 + i * 0.03)


func _bite() -> void:
	effects.play_at(&"king_slam", _cage_at, 1.3)
	effects.card(HERO, &"skill_3", _cage_at + Vector3.UP * 1.4, 4.6)
	effects.glow(HERO, _cage_at + Vector3.UP * 1.2, 2.6, 0.35)
	effects.shake(0.3)
	strike(_cage_at, CAGE.radius, CAGE, [], way)


func _move(bone: Bone) -> void:
	var age: float = ticks - bone.born
	bone.node.visible = age >= 0.0
	if age < 0.0:
		return
	# out in some ticks, a little too far, and back
	var out: float = 1.0 - pow(1.0 - clampf(age / 5.0, 0.0, 1.0), 3.0)
	var over: float = sin(clampf((age - 3.0) / 9.0, 0.0, 1.0) * PI) * 0.12
	var sunk: float = smoothstep(0.0, 1.0, float(ticks - _shuts - STAY) / SINK) * 0.6
	bone.node.global_position = bone.home + Vector3.DOWN * (DEEP * (1.0 - out) - over + sunk * DEEP)
	if not bone.is_rib:
		return
	var shut: float = clampf(float(ticks - _shuts) / SHUT_TICKS, 0.0, 1.0)
	var angle: float = OPEN * (1.0 - shut * shut * shut) - 0.10 * sin(clampf((ticks - _shuts - SHUT_TICKS) / 8.0, 0.0, 1.0) * PI)
	var size: float = bone.node.get_meta(&"size")
	# the mesh is the right side; the left one is its mirror
	bone.node.basis = Basis(Vector3.UP, ViewMath.facing_yaw(way)) * Basis(Vector3.BACK, -angle * bone.side) * Basis.from_scale(Vector3(size * bone.side, size, size))
