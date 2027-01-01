extends Node
## Pictures of what the open world hides, with the whole game around: the three signs from far, and each place from near.
## Needs a small window (override.cfg, see CLAUDE.md).
## Usage: godot --path . -s res://tools/play.gd -- secrets_look --mundo --film [only=name ...]

const AT: Vector2 = Vector2(52.0, 559.0)

var main: Main
var secrets: Secrets
var world: OpenWorld
var eye: Camera3D = Camera3D.new()
var only: Array = []


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(110.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("only="):
			only.append(word.trim_prefix("only="))
	main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	world = main.field
	secrets = main.expedition.secrets
	main.expedition.battles.is_off = true
	main.is_playing = false
	main._update_mouse()
	main.player.hurtbox.guard = func(_hit: Hit) -> bool: return true
	eye.far = Main.FIELD_SIGHT
	eye.fov = 60.0
	add_child(eye)
	Session.gold = 300
	# the pictures are being prepared behind the curtain
	for i: int in 3000:
		await get_tree().process_frame
		if i > 30 and not main._waiting.visible:
			break
	await _wait(100)
	await _signs()
	await _tombs()
	await _bell()
	await _thief()
	print("SECRETS_LOOK done")
	get_tree().quit()


func _wants(title: String) -> bool:
	return only.is_empty() or only.has(title)


func _put(site: SecretSite, kind: Secrets.Sign) -> void:
	for old: SecretSite in secrets.sites:
		if is_instance_valid(secrets._signs.get(old)):
			secrets._signs[old].queue_free()
		old._dismiss()
		old.queue_free()
	secrets.sites.clear()
	secrets._signs.clear()
	secrets.place(site, kind, AT, (load("res://assets/map/world/road.res") as Curve2D).get_baked_points())


func _hero(at: Vector2, to: Vector2) -> void:
	world.prepare(at)
	main._put_hero(world.ground_point(at.x, at.y) + Vector3.UP * 0.05, Vector3(to.x - at.x, 0.0, to.y - at.y).normalized(), true)
	main.camera.make_current()


func _look(from: Vector2, high: float, to: Vector2, aim: float) -> void:
	eye.look_at_from_position(world.ground_point(from.x, from.y) + Vector3.UP * high, world.ground_point(to.x, to.y) + Vector3.UP * aim)
	eye.make_current()


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/secret_%s.jpg" % title, 0.92)


func _signs() -> void:
	if not _wants("signs"):
		return
	for kind: Secrets.Sign in [Secrets.Sign.CROWS, Secrets.Sign.SMOKE]:
		_put(ChestSite.new(), kind)
		_hero(Vector2(4.0, 505.0), AT)
		await _wait(150)
		await _shot("%s_far" % ["crows", "smoke"][kind])
		_hero(AT + Vector2(-42.0, 6.0), AT)
		await _wait(60)
		await _shot("%s_near" % ["crows", "smoke"][kind])
	_put(ChestSite.new(), Secrets.Sign.SMOKE)
	_hero(AT + Vector2(-11.0, 3.0), AT)
	await _wait(60)
	await _shot("smoke_foot")
	_put(ChestSite.new(), Secrets.Sign.BLOOD)
	var trail: Array[Node] = secrets._signs[secrets.sites[0]].get_children()
	for part: Array in [[0.95, "start"], [0.35, "middle"]]:
		var spot: Vector3 = world.to_local((trail[int(trail.size() * part[0])] as Node3D).global_position)
		_hero(Vector2(spot.x, spot.z), AT)
		await _wait(70)
		await _shot("blood_%s" % part[1])
	_hero(AT + Vector2(1.9, -1.4), AT)
	secrets.sites[0]._chest.rotation.y = 2.4
	_look(AT + Vector2(-2.0, -2.8), 1.5, AT, 0.4)
	await _wait(20)
	await _shot("chest")


func _tombs() -> void:
	if not _wants("tomb"):
		return
	for id: StringName in FallenHero.CLASSES:
		var tomb: TombSite = TombSite.new()
		tomb.hero = Session.find_class(id)
		_put(tomb, Secrets.Sign.CROWS)
		_hero(AT + Vector2(-2.0, -1.0), AT)
		_look(AT + Vector2(-2.4, -3.6), 1.6, AT, 0.8)
		await _wait(40)
		await _shot("tomb_%s" % id)
		main.camera.make_current()
		await _wait(10)
		await _shot("tomb_%s_key" % id)
		tomb.use()
		for i: int in 200:
			await get_tree().physics_frame
			if tomb.fallen != null and tomb.fallen._state_ticks == 26 and tomb.fallen.state == Enemy.State.SPAWN:
				await _shot("fallen_%s_rises" % id)
				break
		var blows: int = 0
		for i: int in 700:
			await get_tree().physics_frame
			if tomb.fallen == null:
				break
			var body: FallenHero = tomb.fallen
			if body.state == Enemy.State.ATTACK and body._state_ticks == body._attack.startup_ticks + 1:
				blows += 1
				var side: Vector3 = body.get_facing().cross(Vector3.UP)
				eye.look_at_from_position(body.global_position + side * 3.4 + body.get_facing() * 1.2 + Vector3.UP * 1.5, body.global_position + body.get_facing() * 0.8 + Vector3.UP * 1.0)
				if blows == 1:
					await _shot("fallen_%s_game" % id)
				eye.make_current()
				await _wait(2)
				await _shot("fallen_%s_blow%d" % [id, blows])
				main.camera.make_current()
				if blows >= 3:
					break


func _bell() -> void:
	if not _wants("bell"):
		return
	var bell: BellSite = BellSite.new()
	_put(bell, Secrets.Sign.SMOKE)
	_hero(AT + Vector2(1.9, -1.2), AT)
	_look(AT + Vector2(-2.6, -3.6), 1.7, AT, 0.8)
	await _wait(60)
	await _shot("bell")
	main.camera.make_current()
	await _wait(5)
	secrets.use()
	await _wait(100)
	await _shot("bell_wave")
	for foe: Enemy in bell.foes:
		foe.perish()
	await _wait(100)
	await _shot("bell_prize")


func _thief() -> void:
	if not _wants("thief"):
		return
	var site: ScavengerSite = ScavengerSite.new()
	Session.gold = 300
	_put(site, Secrets.Sign.BLOOD)
	_hero(AT + Vector2(0.0, -20.0), AT)
	_look(AT + Vector2(-3.4, -4.0), 1.6, AT, 0.6)
	await _wait(130)
	await _shot("thief_eats")
	_hero(AT + Vector2(0.0, -8.0), AT)
	for i: int in 400:
		await get_tree().physics_frame
		if site.thief.loot > 0:
			break
	eye.look_at_from_position(main.player.global_position + Vector3(4.6, 2.2, -2.6), main.player.global_position + Vector3(0.0, 0.9, 0.6))
	eye.make_current()
	await _wait(30)
	await _shot("thief_steals")
	await _wait(70)
	main.player.visual.rotation.y = ViewMath.facing_yaw((site.thief.global_position - main.player.global_position) * Vector3(1, 0, 1))
	var way: Vector3 = (site.thief.global_position - main.player.global_position) * Vector3(1, 0, 1)
	eye.look_at_from_position(site.thief.global_position - way.normalized().rotated(Vector3.UP, 0.7) * 5.0 + Vector3.UP * 1.8, site.thief.global_position + Vector3.UP * 0.9)
	eye.make_current()
	await _wait(3)
	await _shot("thief_runs")
