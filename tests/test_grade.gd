extends TestCase
## The finish of the picture: no proposal cuts the darks or the lights, each place has its profile, and one goes softly to the other.


func test_keeps_the_darks_and_the_lights() -> void:
	for which: int in ColorProfile.DIRECTIONS.size():
		for kind: StringName in ColorProfile.KINDS:
			var profile: ColorProfile = ColorProfile.of(which, kind)
			var last: float = -1.0
			var is_rising: bool = true
			for i: int in 33:
				var grey: float = i / 32.0
				var light: float = ColorProfile._light(profile.color_of(Color(grey, grey, grey)))
				is_rising = is_rising and light > last
				last = light
			check(is_rising, "%d %s: each step of light is seen" % [which, kind])
			var shade: float = ColorProfile._light(profile.color_of(Color(0.10, 0.10, 0.10)))
			check(shade > 0.055, "%d %s: the shade keeps its drawing (%.3f)" % [which, kind, shade])
			check(ColorProfile._light(profile.color_of(Color.BLACK)) < 0.03, "%d %s: black is black" % [which, kind])
			check(last > 0.92, "%d %s: white is not grey (%.3f)" % [which, kind, last])
			check(profile.numbers["edge"] <= 0.25, "%d %s: the corners are discreet" % [which, kind])
			check(profile.table.size() == ColorProfile.SIDE ** 3 * 3, "%d %s: the table is whole" % [which, kind])


func test_goes_softly_and_gives_the_air_back() -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.tonemap_exposure = 0.77
	tree.root.add_child(world)
	Grade.mark(world.environment, &"day", 1.0)
	Grade.choose(1)
	Grade.snap()
	check(world.environment.tonemap_mode == Environment.TONE_MAPPER_AGX, "the place takes the finish")
	var before: PackedByteArray = Grade._mixed.duplicate()
	Grade.lean(&"cursed", 1.0)
	await wait_ticks(1 * 60)
	var half: float = Grade.leaning[&"cursed"]
	check(half > 0.15 and half < 0.7, "it is on the way after a second (%.2f)" % half)
	await wait_ticks(3 * 60)
	check(Grade.leaning[&"cursed"] == 1.0, "and arrives")
	check(Grade._page < 0 and Grade._mixed == Grade._profiles["cursed"].table and Grade._mixed != before, "with the colours of the other place")
	Grade.lean(&"cursed", 0.0)
	await wait_ticks(4 * 60)
	check(Grade._mixed == before, "and comes back to the same ones")
	Grade.choose(0)
	check(is_equal_approx(world.environment.tonemap_exposure, 0.77) and world.environment.adjustment_color_correction == null, "without a proposal the air is the one it had")
	world.free()
