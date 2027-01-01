class_name BodyWeight
extends SkeletonModifier3D
## A push does not tilt a body as a board. The hips go a little to the side of the push, the back bends over them, the head stays nearly
## level and the feet do not leave their place. Who stands breathes, moves the weight from one leg to the other, and pants after a run.
## Only the picture: the body of the physics and the reach of the blows do not know of it.

## Of the lean: how much the hips go along, and what the hips, the back and the head turn. The head gives back.
const SHIFT: float = 0.65
const HIPS: float = 0.45
const BACK: float = 0.50
const HEAD: float = -0.60
## From this share of his speed on he is running.
const RUNS: float = 0.6
## Seconds of rest until he has his breath back. The rest of the numbers are of each class (BodyStyle).
const RESTS: float = 6.0
## How fast this life comes when he stands and goes at a command (per second).
const COMES: float = 2.0
const GOES: float = 12.0

## Set in each tick. lean: ahead and to the side, in radians, as a turn around x and z of the body. pace: 1 when he runs.
var body: Node3D
var lean: Vector2 = Vector2.ZERO
var pace: float = 0.0
var stands: bool = false
var guards: bool = false
var style: BodyStyle = BodyStyle.new()

var _tired: float = 0.0
var _alive: float = 0.0
var _breath: float = 0.0
var _time: float = 0.0
var _guard: float = 0.0
var _hips: int = -1
var _spine: int = -1
var _head: int = -1
var _legs: Array[Vector3i] = []


func tiredness() -> float:
	return _tired


func let_go() -> void:
	lean = Vector2.ZERO
	_tired = 0.0
	_alive = 0.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if _legs.is_empty():
		if not FootPlant.fits(skeleton):
			return
		_hips = skeleton.find_bone(&"hips")
		_spine = skeleton.find_bone(&"spine")
		_head = skeleton.find_bone(&"head")
		for side: String in FootPlant.SIDES:
			_legs.append(Vector3i(skeleton.find_bone("leg_" + side), skeleton.find_bone("shin_" + side), skeleton.find_bone("foot_" + side)))
	if delta > 0.0 and not HitStop.is_active():
		_tired = clampf(_tired + (delta / style.tires if pace > RUNS else -delta / RESTS * (1.0 - pace)), 0.0, 1.0)
		_alive = move_toward(_alive, 1.0 if stands else 0.0, (COMES if stands else GOES) * delta)
		_breath = fposmod(_breath + delta * lerpf(style.breaths.x, style.breaths.y, _tired), 1.0)
		_time += delta
		_guard = move_toward(_guard, 1.0 if guards else 0.0, COMES * delta)
	var air: float = sin(_breath * TAU) * lerpf(style.depth.x, style.depth.y, _tired) * _alive
	var bent: float = style.bent * smoothstep(0.15, 1.0, _tired) * _alive
	var side: float = (sin(_time * TAU / style.waves.x) * 0.6 + sin(_time * TAU / style.waves.y) * 0.4) * _alive * (1.0 - 0.6 * _tired) * lerpf(style.calm, 1.0, _guard)
	var low: float = style.bob * (0.5 - 0.5 * cos(_time * TAU * style.bobs)) * _alive * _guard
	if lean.length() + _alive < 0.0005:
		return
	var into: Basis = skeleton.global_basis.orthonormalized().inverse() * body.global_basis.orthonormalized()
	var right: Vector3 = into.x
	var back: Vector3 = into.z
	var feet: Array[Transform3D] = [skeleton.get_bone_global_pose(_legs[0].z), skeleton.get_bone_global_pose(_legs[1].z)]
	var hips: Transform3D = skeleton.get_bone_global_pose(_hips)
	var high: float = hips.origin.y
	hips.origin += (back * sin(lean.x) - right * sin(lean.y)) * high * SHIFT
	hips.origin += right * side * style.aside - into.y * (low + bent * 0.12 + absf(side) * 0.004)
	hips.basis = Basis(right, lean.x * HIPS) * Basis(back, lean.y * HIPS + side * style.falls) * hips.basis
	skeleton.set_bone_global_pose(_hips, hips)
	# A turn ahead is negative around the right side.
	_turn(skeleton, _spine, Basis(right, lean.x * BACK - bent + air) * Basis(back, lean.y * BACK - side * style.falls * 1.3))
	_turn(skeleton, _head, Basis(right, lean.x * HEAD + bent * 0.45 - air * 0.6) * Basis(back, lean.y * HEAD + side * style.falls * 0.4))
	for i: int in 2:
		FootPlant.reach(skeleton, _hips, _legs[i], FootPlant.soften(skeleton, _legs[i], feet[i].origin, minf((lean.length() + _alive * 0.05) * 20.0, 1.0)))
		var foot: Transform3D = skeleton.get_bone_global_pose(_legs[i].z)
		foot.basis = feet[i].basis
		skeleton.set_bone_global_pose(_legs[i].z, foot)


func _turn(skeleton: Skeleton3D, bone: int, by: Basis) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	skeleton.set_bone_global_pose(bone, Transform3D(by * pose.basis, pose.origin))
