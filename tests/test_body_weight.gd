extends "res://tests/test_turns.gd"
## A push moves the Guerreiro by parts over feet that stay, and who stands breathes and gets his breath back after a run.


func _weight() -> BodyWeight:
	var found: Array[Node] = _hero.visual.skeleton().find_children("*", "BodyWeight", false, false)
	return found[0] as BodyWeight if not found.is_empty() else null


func test_only_the_pilot_has_it() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(hero.leans_in_parts == (hero.id in HAVE), "%s" % hero.id)


func test_straight_ahead_nothing_is_changed() -> void:
	await _open()
	check(_weight() != null, "the Guerreiro has it")
	check(_weight().get_index() < _hero.visual.skeleton().find_children("*", "FootPlant", false, false)[0].get_index(), "before the feet look for the ground")
	Input.action_press(&"move_forward")
	await wait_ticks(8)
	check(_weight().lean.length() > 0.01, "the start leans him: %.3f" % _weight().lean.length())
	check(_hero.visual.rotation.x == 0.0 and _hero.visual.rotation.z == 0.0, "but not as a board")
	await wait_ticks(80)
	check(_weight().lean.length() < 0.01, "running straight, the approved run: %.3f" % _weight().lean.length())
	await _close()


func test_the_feet_slide_less_in_a_turn() -> void:
	var ways: PackedFloat32Array = []
	for on: bool in [false, true]:
		await _open()
		_hero.visual.lean_in_parts(on, _hero.hero.body_style)
		await wait_ticks(60)
		_slid = 0.0
		await wait_ticks(240)
		ways.append(_slid)
		await _close()
	check(ways[1] < ways[0] + 0.01, "he breathes and moves his weight, and the feet stay: %.3f m, and %.3f before" % [ways[1], ways[0]])


func test_he_goes_back_at_once_and_blows_do_not_wait() -> void:
	await _open()
	Input.action_press(&"move_forward")
	await wait_ticks(180)
	var tired: float = _weight().tiredness()
	check(tired > 0.25, "a run tires him: %.2f" % tired)
	Input.action_release(&"move_forward")
	await wait_ticks(150)
	check(_weight().tiredness() < tired * 0.5, "and he gets his breath back: %.2f" % _weight().tiredness())
	Input.action_press(&"attack")
	await wait_ticks(2)
	check(_hero.state == Player.State.ATTACK, "a tired one strikes at once")
	await _close()


func test_a_pose_of_a_photo_is_not_touched() -> void:
	await _open()
	_hero.process_mode = Node.PROCESS_MODE_DISABLED
	_hero.visual.process_mode = Node.PROCESS_MODE_ALWAYS
	_hero.visual.hold_pose(&"idle", 0.3)
	_hero.visual.look_aside(1.0)
	_hero.visual.step_around(2.0, 8.0)
	_hero.visual.stride({&"walk": 1.0} as Dictionary[StringName, float], {&"walk": 2.0} as Dictionary[StringName, float], 2.0)
	_hero.visual.lean(Vector2.ZERO, 0.0, true)
	await wait_ticks(5)
	var lead: TurnLead = _hero.visual.skeleton().find_children("*", "TurnLead", false, false)[0] as TurnLead
	var feet: Footwork = _hero.visual.skeleton().find_children("*", "Footwork", false, false)[0] as Footwork
	check(lead.look == 0.0 and not _weight().stands and feet.mode == Footwork.Mode.FREE, "no look, no breath and no steps over a pose")
	_hero.visual.end_pose()
	_hero.visual.lean(Vector2.ZERO, 0.0, true)
	check(_weight().stands, "and then he lives again")
	_hero.visual.process_mode = Node.PROCESS_MODE_INHERIT
	_hero.process_mode = Node.PROCESS_MODE_INHERIT
	await _close()
