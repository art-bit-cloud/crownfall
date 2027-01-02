extends Node
## Pictures of the haunted wood, to build/captures/haunt_*.jpg.
## Usage: tools/small.sh -s res://tools/play.gd -- haunt_look <gate|trip|walk|dolls|above|all> --film

var _main: Main


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_window().unfocusable = true
	get_tree().create_timer(85.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var what: String = OS.get_cmdline_user_args()[1]
	seed(4)
	Session.reset()
	Session.campaign = Campaign.from_before()
	Session.campaign.fell(Campaign.BISHOP)
	Session.campaign.light(Campaign.BISHOP)
	Session.quest.step = QuestLine.STEPS.size()
	Session.level = 15 if what == "gate" else 16
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	get_tree().root.add_child(_main)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _wait(5)
	_main.is_playing = true
	if what == "gate":
		await _gate()
		get_tree().quit()
		return
	if what == "trip":
		await _trip()
		get_tree().quit()
		return
	_main.enter_haunt()
	_main.player.health.setup(1000000)
	await _wait(30)
	if what in ["walk", "all"]:
		await _walk()
	if what in ["above", "all"]:
		await _above()
	if what in ["dolls", "all"]:
		await _dolls()
	print("HAUNT_FPS ", Engine.get_frames_per_second(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()


func _gate() -> void:
	var at: Vector2 = Expedition.HAUNT + Expedition.HAUNT_WAY * 9.0
	_main._enter_world(true, at)
	_main.expedition.arrive(at)
	_look(-Vector3(Expedition.HAUNT_WAY.x, 0.0, Expedition.HAUNT_WAY.y))
	await _wait(60)
	await _shot("gate_closed")
	_main.player.respawn(_main.field.ground_point(Expedition.HAUNT.x - 2.2, Expedition.HAUNT.y - 2.2))
	await _wait(30)
	await _shot("gate_words")
	Session.level = 16
	_main.expedition._on_leveled_up(16)
	_main.player.respawn(_main.field.ground_point(at.x + 0.5, at.y + 0.5))
	_look(-Vector3(Expedition.HAUNT_WAY.x, 0.0, Expedition.HAUNT_WAY.y))
	await _wait(40)
	await _shot("gate_open")


## As in a match: in by the fog, one pack beaten, and back to the valley.
func _trip() -> void:
	var at: Vector2 = Expedition.HAUNT + Expedition.HAUNT_WAY * 3.0
	_main._enter_world(true, at)
	_main.expedition.arrive(at)
	_look(-Vector3(Expedition.HAUNT_WAY.x, 0.0, Expedition.HAUNT_WAY.y))
	await _wait(50)
	await _shot("trip_1_gate")
	await _main._go_to_haunt()
	await _wait(20)
	await _shot("trip_2_in")
	_look(-HauntWalk.ahead_of(HauntPlan.START))
	await _wait(50)
	await _shot("trip_3_back")
	var spot: Vector2 = HauntPlan.glade(3) + Vector2(1.0, -4.0)
	_main.haunt_walk._before = spot
	_main.player.respawn(_main.field.ground_point(spot.x, spot.y) + Vector3.UP * 0.05)
	_look(Vector3(-0.1, 0.0, 1.0))
	await _wait(240)
	await _shot("trip_4_ring")
	for one: Array in _main.haunt_walk.packs[3]:
		(one[0] as CircusDoll).hurtbox.take(Hit.new(one[0].health.max_health, Vector3.BACK, 1.0, false))
	await _wait(40)
	await _shot("trip_5_quiet")
	await _main._leave_haunt()
	await _wait(30)
	await _shot("trip_6_valley")
	print("HAUNT_TRIP field ", _main.field is OpenWorld, " quiet ", HauntWalk.quiet_packs())


func _walk() -> void:
	for spot: int in [1, 3, 5, 7, 9, 12, 14]:
		var at: Vector2 = HauntPlan.TRAIL[spot]
		var to: Vector2 = HauntPlan.TRAIL[spot + 1]
		_main.haunt_walk._before = at
		_main.player.respawn(_main.field.ground_point(at.x, at.y) + Vector3.UP * 0.05)
		_look(Vector3(to.x - at.x, 0.0, to.y - at.y))
		await _wait(16)
		await _shot("walk_%02d" % spot)


func _above() -> void:
	var eye: Camera3D = Camera3D.new()
	eye.fov = 50.0
	eye.far = 800.0
	add_child(eye)
	eye.make_current()
	var air: Environment = _main.field.air()
	var fog: float = air.fog_density
	air.fog_density = 0.0
	air.volumetric_fog_enabled = false
	eye.global_position = _main.field.to_global(Vector3(0.0, 290.0, 992.0))
	eye.global_basis = Basis.looking_at(Vector3.DOWN, Vector3.BACK)
	await _wait(6)
	await _shot("above")
	air.fog_density = fog
	air.volumetric_fog_enabled = true
	eye.queue_free()


## In the middle of each clearing, and after turning the back.
func _dolls() -> void:
	for pack: int in 4:
		var at: Vector2 = HauntPlan.glade(pack) + Vector2(2.0, -3.5)
		_main.haunt_walk._before = at
		_main.player.respawn(_main.field.ground_point(at.x, at.y) + Vector3.UP * 0.05)
		_look(Vector3(0.1, 0.0, 1.0))
		await _wait(12)
		await _shot("pack_%d_a" % pack)
		await _wait(150)
		_look(Vector3(0.1, 0.0, -1.0))
		await _wait(4)
		await _shot("pack_%d_b" % pack)
		print("HAUNT_PACK ", pack, " up ", _main.haunt_walk.packs[pack].filter(func(one: Array) -> bool: return not (one[0] as CircusDoll).is_asleep).size())


func _look(way: Vector3) -> void:
	_main.camera_rig.look_to(way.normalized(), HauntWalk.VIEW)
	_main.player.visual.rotation.y = ViewMath.facing_yaw(way.normalized())
	# the camera only follows who has the controls
	_main.player.has_controls = true


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/haunt_%s.jpg" % name, 0.9)
