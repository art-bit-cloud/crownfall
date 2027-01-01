extends "res://tests/test_turns.gd"
## Starts and stops of the Guerreiro: the feet push and step, and no command waits for them.


func _feet() -> Footwork:
	var found: Array[Node] = _hero.visual.skeleton().find_children("*", "Footwork", false, false)
	return found[0] as Footwork if not found.is_empty() else null


func test_only_the_pilot_has_it() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(hero.starts_on_foot == (hero.id in HAVE), "%s" % hero.id)


func test_straight_ahead_nothing_is_changed() -> void:
	await _open()
	Input.action_press(&"move_forward")
	await wait_ticks(70)
	check(_feet().mode == Footwork.Mode.FREE and _feet()._off[0].length() + _feet()._off[1].length() < 0.003, "running straight, the approved run")
	await _close()


func test_the_feet_slide_less_in_a_turn() -> void:
	for walks: bool in [false, true]:
		var ways: PackedFloat32Array = []
		for on: bool in [false, true]:
			var all: float = 0.0
			for wait: int in [40, 47, 54]:
				await _open()
				_hero.visual.start_on_foot(on)
				if walks:
					Input.action_press(&"walk")
				Input.action_press(&"move_forward")
				await wait_ticks(wait)
				_slid = 0.0
				Input.action_release(&"move_forward")
				await wait_ticks(50)
				all += _slid
				Input.action_release(&"walk")
				if on:
					check(not _feet().is_stepping(), "after the stop he stands")
				await _close()
			ways.append(all / 3.0)
		check(ways[1] < ways[0] * 0.5, "stopping, %s: %.2f m, and %.2f m before" % ["walk" if walks else "run", ways[1], ways[0]])


func test_he_goes_back_at_once_and_blows_do_not_wait() -> void:
	for command: Array in [[&"attack", Player.State.ATTACK], [&"dodge", Player.State.DODGE]]:
		for stops: bool in [false, true]:
			await _open()
			Input.action_press(&"move_forward")
			await wait_ticks(40 if stops else 3)
			if stops:
				Input.action_release(&"move_forward")
				await wait_ticks(4)
			check(_feet().mode == (Footwork.Mode.STOP if stops else Footwork.Mode.START), "the feet are at work")
			Input.action_press(command[0])
			await wait_ticks(2)
			var into: Footwork.Mode = Footwork.Mode.BLOW if command[0] == &"attack" and not stops and _hero.hero.steps_into_blows else Footwork.Mode.FREE
			check(_hero.state == command[1] and _feet().mode == into, "%s, %s, begins at once" % [command[0], "stopping" if stops else "starting"])
			await _close()
