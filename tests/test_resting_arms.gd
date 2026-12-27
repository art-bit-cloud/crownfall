extends TestCase
## At rest the arms come down beside the body; in the fight nothing changes, and there is no jump between the two.

var _fists: Dictionary[String, Vector3] = {}


## The turned pose exists only while the skeleton is being drawn.
func _look_at_fists(visual: CharacterVisual) -> void:
	for side: String in ["r", "l"]:
		_fists[side] = visual.skeleton().get_bone_global_pose(visual.skeleton().find_bone("hand_" + side)).origin


func test_the_arms_come_down_only_at_rest_and_without_a_jump() -> void:
	for sex: StringName in BodyLook.SEXES:
		for rarity: int in [-1, Rarity.EPIC, Rarity.LEGENDARY]:
			var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
			tree.root.add_child(player)
			player.set_physics_process(false)
			var visual: CharacterVisual = player.visual
			visual.take_look(BodyLook.make(sex, &"short", false))
			visual.wear(rarity)
			check(visual._rest.active, "%s %d has no turns of its own" % [sex, rarity])
			visual._rest.modification_processed.connect(_look_at_fists.bind(visual))
			visual.play(&"idle", 0, 0.0)
			await wait_ticks(4)
			var spans: Dictionary[StringName, float] = {}
			for clip: StringName in [&"idle", &"relax", &"walk_relax", &"idle"]:
				visual.play(clip, 0, 0.12)
				var before: Vector3 = _fists["r"]
				for i: int in 30:
					await wait_ticks(1)
					var now: Vector3 = _fists["r"]
					check(now.distance_to(before) < 0.16, "%s %d: the fist jumps %.2f m into %s" % [sex, rarity, now.distance_to(before), clip])
					before = now
				spans[clip] = absf(_fists["r"].x - _fists["l"].x)
				check(visual._rest._share == (0.0 if clip == &"idle" else 1.0), "%s: the share is %.2f" % [clip, visual._rest._share])
			check(spans[&"relax"] < 0.80, "%s %d: the fists are %.2f m apart" % [sex, rarity, spans[&"relax"]])
			player.queue_free()
			await tree.process_frame
