extends "res://tests/test_fighter_steps.gd"
## The Sineira with the steps of the Guerreiro: the same demands.


func _init() -> void:
	who = &"bellringer"
	sways = 0.02


## From standing to behind: the foot stays, the body turns, and the leg has to stay under the skirt.
func test_the_skirt_opens_for_the_leg() -> void:
	var worst: PackedFloat32Array = []
	for room: float in [0.0, who_has_room()]:
		await _open()
		_hero.visual.open_skirt(room)
		var bones: Skeleton3D = _hero.visual.skeleton()
		var skirt: SkirtRoom = SkirtRoom.new(bones, 0.0)
		var most: Array[float] = [-INF]
		var note: Callable = func() -> void: most[0] = maxf(most[0], skirt.outside(bones))
		await wait_ticks(20)
		bones.skeleton_updated.connect(note)
		Input.action_press(&"move_back")
		await wait_ticks(40)
		bones.skeleton_updated.disconnect(note)
		Input.action_release(&"move_back")
		skirt.eye.free()
		skirt.free()
		worst.append(most[0])
		await _close()
	check(worst[0] > 0.1, "without it the knee comes out: %.3f m" % worst[0])
	check(worst[1] < 0.06, "with it the knee stays inside: %.3f m" % worst[1])


func who_has_room() -> float:
	return (load("res://data/classes/bellringer_body.tres") as BodyStyle).skirt_room
