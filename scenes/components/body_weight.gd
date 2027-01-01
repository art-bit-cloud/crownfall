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
## Seconds of running until he is out of breath, and of rest until it is over.
const TIRES: float = 7.0
## From this share of his speed on he is running.
const RUNS: float = 0.6
const RESTS: float = 6.0
## Breaths in a second, at rest and out of breath, how much the back opens in each one, and how much a tired one bends ahead (radians).
const BREATHS: Vector2 = Vector2(0.26, 0.85)
const DEPTH: Vector2 = Vector2(0.020, 0.075)
const BENT: float = 0.20
## The weight goes from leg to leg: metres to the side, and radians that the hips fall on the side of the free leg.
const ASIDE: float = 0.022
const FALLS: float = 0.030
## Two slow waves that never meet again at the same place (seconds of each one).
const WAVES: Vector2 = Vector2(7.3, 11.9)
## How fast this life comes when he stands and goes at a command (per second).
const COMES: float = 2.0
const GOES: float = 12.0

## Set in each tick. lean: ahead and to the side, in radians, as a turn around x and z of the body. pace: 1 when he runs.
var body: Node3D
var lean: Vector2 = Vector2.ZERO
var pace: float = 0.0
var stands: bool = false

var _tired: float = 0.0
var _alive: float = 0.0
var _breath: float = 0.0
var _time: float = 0.0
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
		_tired = clampf(_tired + (delta / TIRES if pace > RUNS else -delta / RESTS * (1.0 - pace)), 0.0, 1.0)
		_alive = move_toward(_alive, 1.0 if stands else 0.0, (COMES if stands else GOES) * delta)
		_breath = fposmod(_breath + delta * lerpf(BREATHS.x, BREATHS.y, _tired), 1.0)
		_time += delta
	var air: float = sin(_breath * TAU) * lerpf(DEPTH.x, DEPTH.y, _tired) * _alive
	var bent: float = BENT * smoothstep(0.15, 1.0, _tired) * _alive
	var side: float = (sin(_time * TAU / WAVES.x) * 0.6 + sin(_time * TAU / WAVES.y) * 0.4) * _alive * (1.0 - 0.6 * _tired)
	if lean.length() + _alive < 0.0005:
		return
	var into: Basis = skeleton.global_basis.orthonormalized().inverse() * body.global_basis.orthonormalized()
	var right: Vector3 = into.x
	var back: Vector3 = into.z
	var feet: Array[Transform3D] = [skeleton.get_bone_global_pose(_legs[0].z), skeleton.get_bone_global_pose(_legs[1].z)]
	var hips: Transform3D = skeleton.get_bone_global_pose(_hips)
	var high: float = hips.origin.y
	hips.origin += (back * sin(lean.x) - right * sin(lean.y)) * high * SHIFT
	hips.origin += right * side * ASIDE - into.y * (bent * 0.12 + absf(side) * 0.004)
	hips.basis = Basis(right, lean.x * HIPS) * Basis(back, lean.y * HIPS + side * FALLS) * hips.basis
	skeleton.set_bone_global_pose(_hips, hips)
	# A turn ahead is negative around the right side.
	_turn(skeleton, _spine, Basis(right, lean.x * BACK - bent + air) * Basis(back, lean.y * BACK - side * FALLS * 1.3))
	_turn(skeleton, _head, Basis(right, lean.x * HEAD + bent * 0.45 - air * 0.6) * Basis(back, lean.y * HEAD + side * FALLS * 0.4))
	for i: int in 2:
		FootPlant.reach(skeleton, _hips, _legs[i], FootPlant.soften(skeleton, _legs[i], feet[i].origin, minf((lean.length() + _alive * 0.05) * 20.0, 1.0)))
		var foot: Transform3D = skeleton.get_bone_global_pose(_legs[i].z)
		foot.basis = feet[i].basis
		skeleton.set_bone_global_pose(_legs[i].z, foot)


func _turn(skeleton: Skeleton3D, bone: int, by: Basis) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	skeleton.set_bone_global_pose(bone, Transform3D(by * pose.basis, pose.origin))
