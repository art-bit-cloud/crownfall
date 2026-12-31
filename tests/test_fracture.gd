extends TestCase
## The Fracture of the Crown follows the kings of the campaign, never writes in it, and leaves the sky as it was where there is none.


func _open(kings: int) -> Main:
	Session.reset()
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


func test_no_king_no_crack() -> void:
	var main: Main = await _open(0)
	var sky: ShaderMaterial = (main.field as OpenWorld).fracture._sky
	check(sky.get_shader_parameter(&"fracture_level") == -1, "the approved sky, untouched")
	var title: Environment = load("res://assets/map/field/field_air.tres")
	check(title.sky.sky_material != sky, "the sky of the title is another one")
	await _close(main)


func test_a_king_falls_and_it_opens_once() -> void:
	var main: Main = await _open(0)
	var fracture: CrownFracture = (main.field as OpenWorld).fracture
	Session.campaign.fell(Campaign.FIRST_KING)
	await wait_ticks(20)
	check(fracture.stage == 1 and fracture._open > 0.0 and fracture._open < 1.0, "it opens little by little")
	check(fracture._sky.get_shader_parameter(&"fracture_level") >= 0, "and is seen")
	fracture._process(20.0)
	check(fracture._open == 1.0, "then it stays")
	await _close(main)
	main = await _open(1)
	fracture = (main.field as OpenWorld).fracture
	check(fracture._open == 1.0, "who comes back finds it open, with no new event")
	await _close(main)


func test_the_trial_writes_nothing() -> void:
	var main: Main = await _open(1)
	var fracture: CrownFracture = (main.field as OpenWorld).fracture
	var before: Dictionary = Session.campaign.to_data()
	var panel: FracturePanel = FracturePanel.new()
	fracture.add_child(panel)
	panel._try(0)
	await wait_ticks(3)
	check(fracture.stage == 2 and fracture._wanted() == 1.0, "more kings show the last stage that is drawn")
	fracture.hold(0)
	panel.be_night(true)
	fracture.look.power = 2.0
	await wait_ticks(3)
	check(Session.campaign.to_data() == before, "the campaign is the same")
	check(CrownFracture.LOOK.power == 1.0 and fracture.look != CrownFracture.LOOK, "and so is the look of the game")
	fracture.hold(-1)
	await wait_ticks(3)
	check(fracture.stage == 1, "without the trial it goes back to the campaign")
	await _close(main)
