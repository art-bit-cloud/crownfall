extends TestCase
## The Fracture of the Crown follows the kings of the campaign, never writes in it, and opens each stage only once.


func _open(kings: int, seen: Array[StringName] = []) -> Main:
	Session.reset()
	for scene: StringName in seen:
		Session.campaign.see(scene)
	for i: int in kings:
		Session.campaign.fell(StringName("king_%d" % (i + 1)))
	var kept: Campaign = Session.campaign
	var main: Main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.starts_in_menu = false
	tree.root.add_child(main)
	await wait_ticks(2)
	# as the portal does it: the match is already read when the world opens
	Session.is_saving = false
	Session.campaign = kept
	main._enter_world(false)
	await wait_ticks(10)
	return main


func _close(main: Main) -> void:
	Weather._left = Weather.Kind.CLEAR
	Session.is_saving = false
	tree.paused = false
	main.queue_free()
	await wait_ticks(5)
	Session.reset()


## The wait before the event, and the picture that is read meanwhile.
func _wait_out(fracture: CrownFracture) -> void:
	fracture._process(20.0)
	for i: int in 120:
		if fracture.is_breaking():
			return
		OS.delay_msec(5)
		await wait_ticks(1)


func test_only_kings_count() -> void:
	var campaign: Campaign = Campaign.new()
	check(CrownFracture.stage_of(campaign) == 0, "nobody fell")
	campaign.fell(&"warden")
	campaign.fell(&"captain")
	check(CrownFracture.stage_of(campaign) == 0, "a lesser boss breaks nothing")
	campaign.fell(Campaign.FIRST_KING)
	campaign.fell(Campaign.FIRST_KING)
	check(CrownFracture.stage_of(campaign) == 1, "a king counts once")
	check(CrownFracture.stage_of(Campaign.from_data(campaign.to_data())) == 1, "and it comes back from the saved match")
	check(CrownFracture.stage_of(Campaign.from_before()) == 1, "also from a match of before the hunt")
	for i: int in 9:
		campaign.fell(StringName("king_%d" % i))
	check(CrownFracture.stage_of(campaign) == Campaign.KINGS, "seven at most")


func test_no_king_no_event() -> void:
	var main: Main = await _open(0)
	var sky: ShaderMaterial = (main.field as OpenWorld).fracture._sky
	var fracture: CrownFracture = (main.field as OpenWorld).fracture
	check(fracture.drawn == 0 and not fracture.is_breaking(), "only the first small sign, near the horizon")
	fracture._process(20.0)
	check(not fracture.is_breaking() and fracture.fall == 0.0, "and nothing happens by itself")
	var title: Environment = load("res://assets/map/field/field_air.tres")
	check(title.sky.sky_material != sky, "the sky of the title is another one")
	await _close(main)


func test_a_king_falls_and_it_breaks_once() -> void:
	var main: Main = await _open(0)
	var fracture: CrownFracture = (main.field as OpenWorld).fracture
	var air: Environment = (main.field as OpenWorld).air()
	var light: float = air.ambient_light_energy
	Session.campaign.fell(Campaign.FIRST_KING)
	main.player.has_controls = false
	fracture._process(20.0)
	check(not fracture.is_breaking(), "never while a scene has the hero")
	main.player.has_controls = true
	await _wait_out(fracture)
	check(fracture.is_breaking() and fracture.drawn == 0, "then the sky begins to break")
	check(Session.campaign.has_seen(&"fracture_1"), "and it is already noted, for who closes the game now")
	var eye: Transform3D = main.camera.global_transform
	for i: int in 5:
		fracture._process(1.0)
	await wait_ticks(3)
	check(fracture.is_breaking() and main.player.has_controls, "the hero keeps his controls")
	check(main.camera.global_transform.origin.distance_to(eye.origin) < 0.5 and main.camera.global_basis.z.angle_to(eye.basis.z) < 0.05, "and nobody turns the camera")
	check(air.ambient_light_energy < light * 0.9, "the world is darker")
	check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Ambience")) < -5.0, "and quieter")
	for i: int in 8:
		fracture._process(1.0)
	await wait_ticks(3)
	check(not fracture.is_breaking() and fracture.drawn == 1, "then it stays open")
	check(is_equal_approx(air.ambient_light_energy, light), "with the light back")
	check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Ambience")) == 0.0, "and the sound")
	var kept: Dictionary = Session.campaign.to_data()
	await _close(main)
	check(Campaign.from_data(kept).has_seen(&"fracture_1"), "the saved match remembers the event")
	main = await _open(1, [&"fracture_1"])
	fracture = (main.field as OpenWorld).fracture
	fracture._process(20.0)
	check(fracture.drawn == 1 and not fracture.is_breaking(), "who comes back finds it open, with no new event")
	await _close(main)


func test_a_king_that_fell_inside_breaks_it_outside() -> void:
	var main: Main = await _open(3, [&"fracture_1"])
	var fracture: CrownFracture = (main.field as OpenWorld).fracture
	check(fracture.drawn == 2, "the sky of before the last king")
	await _wait_out(fracture)
	check(fracture.is_breaking(), "one event, for the last one")
	fracture._process(20.0)
	fracture._process(20.0)
	check(fracture.drawn == 3 and not fracture.is_breaking(), "and no more")
	await _close(main)


func test_every_stage_has_its_picture_and_numbers() -> void:
	for i: int in Campaign.KINGS + 1:
		check(ResourceLoader.exists(CrownFracture.MASKS % i), "the picture of stage %d" % i)
	var look: FractureLook = CrownFracture.LOOK
	for list: Array in [look.powers, look.beats, look.dust, look.split, look.beams, look.gloom, look.falls]:
		check(list.size() == Campaign.KINGS + 1, "one number for each stage")
	check(look.event_seconds >= 8.0 and look.event_seconds <= 12.0, "the event takes from 8 to 12 seconds")


func test_the_trial_writes_nothing() -> void:
	var main: Main = await _open(1, [&"fracture_1"])
	var fracture: CrownFracture = (main.field as OpenWorld).fracture
	var before: Dictionary = Session.campaign.to_data()
	var panel: FracturePanel = FracturePanel.new()
	fracture.add_child(panel)
	panel._try(0)
	await wait_ticks(3)
	check(fracture.stage == 2 and fracture.is_breaking(), "a king falls only in the trial")
	fracture.hold(7)
	panel.be_night(true)
	fracture.look.power = 2.0
	await wait_ticks(3)
	check(fracture.drawn == 7 and not fracture.is_breaking(), "a stage that is asked for is there at once")
	check(Session.campaign.to_data() == before, "the campaign is the same")
	check(CrownFracture.LOOK.power == 1.0 and fracture.look != CrownFracture.LOOK, "and so is the look of the game")
	fracture.hold(-1)
	await wait_ticks(3)
	check(fracture.stage == 1 and fracture.drawn == 1, "without the trial it goes back to the campaign")
	await _close(main)
