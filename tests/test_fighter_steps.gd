extends "res://tests/test_footwork.gd"
## The Lutador with the steps of the Guerreiro: the same demands, and a guard that does not stand as a statue.

## The clip in which he stands armed, and the least that his hips go from side to side (metres).
var stance: String = "idle"
var sways: float = 0.04
var _hips: PackedVector3Array = []


func _init() -> void:
	who = &"fighter"


func _note() -> void:
	super()
	var bones: Skeleton3D = _hero.visual.skeleton()
	_hips.append(bones.get_bone_global_pose(bones.find_bone(&"hips")).origin)


func test_the_guard_is_alive_and_the_feet_stay() -> void:
	await _open()
	await wait_ticks(90)
	_hips.clear()
	_slid = 0.0
	await wait_ticks(240)
	var box: AABB = AABB(_hips[0], Vector3.ZERO)
	for at: Vector3 in _hips:
		box = box.expand(at)
	check(_hero.visual.current_clip() == stance, "on guard")
	check(box.size.length() > sways, "the hips go from leg to leg: %.3f m" % box.size.length())
	check(_slid < 0.08, "over feet that stay: %.3f m" % _slid)
	await _close()


func test_his_style_goes_with_another_body() -> void:
	await _open()
	var style: BodyStyle = (_hero.visual.skeleton().find_children("*", "BodyWeight", false, false)[0] as BodyWeight).style
	check(style == _hero.hero.body_style and style != null, "the one of the class")
	await _close()
