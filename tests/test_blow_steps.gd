extends "res://tests/test_turns.gd"
## A blow out of the run: who steps into it slides less, and for the fight nothing changes.

const WHO: Array[StringName] = [&"fighter", &"necromancer", &"algoz"]
const WAITS: Array[int] = [44, 49, 54, 59]


func test_only_the_pilot_has_it() -> void:
	for hero: HeroClass in Session.CLASSES:
		check(hero.steps_into_blows == (hero.id in WHO), "%s" % hero.id)


func test_straight_ahead_nothing_is_changed() -> void:
	for id: StringName in WHO:
		who = id
		var slides: PackedFloat32Array = []
		var tracks: Array[String] = []
		for on: bool in [false, true]:
			var all: float = 0.0
			var track: String = ""
			for wait: int in WAITS:
				await _open()
				_hero.visual.steps_into_blows = on
				Input.action_press(&"move_forward")
				await wait_ticks(wait)
				_slid = 0.0
				Input.action_press(&"attack")
				await wait_ticks(1)
				Input.action_release(&"attack")
				Input.action_release(&"move_forward")
				for i: int in 30:
					track += "%d %.3f %.3f %.3f|" % [_hero.state, _hero.position.x, _hero.position.z, _hero.visual.clip_share()]
					await wait_ticks(1)
				all += _slid
				await _close()
			slides.append(all / WAITS.size())
			tracks.append(track)
		check(slides[1] < slides[0] * 0.6, "%s: %.2f m, and %.2f m without" % [id, slides[1], slides[0]])
		check(tracks[0] == tracks[1], "%s: the body, the state and the clip are the same in every tick" % id)


## The rest of the turns is asked in test_turns.gd.
func test_a_command_lets_the_feet_go() -> void:
	for id: StringName in WHO:
		who = id
		await _open()
		Input.action_press(&"move_forward")
		await wait_ticks(50)
		Input.action_press(&"attack")
		await wait_ticks(3)
		var feet: Footwork = _hero.visual.skeleton().find_children("*", "Footwork", false, false)[0] as Footwork
		check(feet.mode == Footwork.Mode.BLOW, "%s steps into the blow" % id)
		Input.action_release(&"attack")
		_hero._on_hit_taken(Hit.new(1, -_hero.get_facing(), 5.0, true))
		await wait_ticks(2)
		check(feet.mode == Footwork.Mode.FREE, "%s: a hit ends it at once" % id)
		await _close()
