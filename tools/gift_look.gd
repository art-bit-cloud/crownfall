extends Node
## The hat and the weapon of the mages of the smoke on each class: the whole body, the head from near and a blow.
## Usage: tools/film.sh -- gift_look <tag> [class ...]    Pictures: build/captures/gift_<tag>_<class>_<body|head|side|blow>.png

const SIZE: Vector2i = Vector2i(480, 720)
## Name, clip, share of the clip, middle, height that is seen, turn of the camera, is the weapon at rest.
const SHOTS: Array[Array] = [["body", "idle", 0.2, 1.25, 3.5, 28.0], ["head", "idle", 0.2, 1.72, 0.95, 20.0], ["side", "idle", 0.2, 1.72, 0.95, 100.0], ["blow", "attack_2", 0.45, 1.1, 4.2, 40.0]]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	get_tree().create_timer(150.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: PackedStringArray = OS.get_cmdline_user_args().slice(1)
	var tag: String = words[0] if not words.is_empty() else "a"
	Session.gifts = [MageErrand.HAT, MageErrand.JOINT]
	Session.hat = Session.GEAR.find(&"mage_hat")
	# with the word "jester", what the king of the circus leaves
	var is_jester: bool = words.has("jester")
	if is_jester:
		Session.gifts = [Campaign.MASK, Campaign.DAGGERS]
		Session.hat = Session.GEAR.find(&"jester_mask")
	for hero: HeroClass in Session.CLASSES:
		if words.size() > 1 and not words.has(String(hero.id)):
			continue
		Session.choose(hero)
		Session.wear_skin(ItemData.Slot.WEAPON, GearSkin.find(StringName(("%s_jester" if is_jester else "%s_joint") % hero.id)))
		await _show(hero, tag)
	get_tree().quit()


func _show(hero: HeroClass, tag: String) -> void:
	var view: SubViewport = SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var air: WorldEnvironment = WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color(0.075, 0.08, 0.095)
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.62, 0.70, 0.85)
	air.environment.ambient_light_energy = 0.55
	air.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	air.environment.glow_enabled = true
	view.add_child(air)
	for light: Array in [[Vector3(-32, 158, 0), Color(1.0, 0.90, 0.76), 2.4], [Vector3(-18, -35, 0), Color(0.55, 0.70, 1.0), 2.0]]:
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation_degrees = light[0]
		sun.light_color = light[1]
		sun.light_energy = light[2]
		sun.shadow_enabled = light[2] > 2.1
		view.add_child(sun)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 24.0
	view.add_child(camera)
	var visual: CharacterVisual = CharacterVisual.new()
	var body: Node = hero.model.instantiate()
	body.name = "Model"
	visual.add_child(body)
	view.add_child(visual)
	visual.show_sheet(Session.sheet(hero), hero)
	for shot: Array in SHOTS:
		visual.play(shot[1], 0, 0.0)
		for i: int in 30:
			await get_tree().process_frame
		var player: AnimationPlayer = visual.get("_animation")
		player.seek(player.current_animation_length * float(shot[2]), true)
		player.pause()
		var middle: Vector3 = Vector3(0.0, shot[3], 0.0)
		var from: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(shot[5])) + Vector3.UP * 0.12
		camera.look_at_from_position(middle + from.normalized() * float(shot[4]) * 0.5 / tan(deg_to_rad(12.0)), middle)
		for i: int in 50:
			await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("res://build/captures/gift_%s_%s_%s.png" % [tag, hero.id, shot[0]])
	view.queue_free()
