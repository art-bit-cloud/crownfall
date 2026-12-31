extends Node
## Pictures of the fort, taken and free, with the whole game around. Needs a small window (tools/fort_look.sh).
## Usage: tools/fort_look.sh [only=out|in|fight|free ...]     Pictures: build/captures/fort_*.jpg

var main: Main
var world: OpenWorld
var fort: Fort
var eye: Camera3D = Camera3D.new()
var only: Array = []


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("only="):
			only.append(word.trim_prefix("only="))
	main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(main)
	await get_tree().process_frame
	world = main.field
	fort = main.expedition.fort
	main.expedition.battles.is_off = true
	main.player.hurtbox.guard = func(_hit: Hit) -> bool: return true
	eye.far = Main.FIELD_SIGHT
	eye.fov = 62.0
	add_child(eye)
	for i: int in 3000:
		await get_tree().process_frame
		if i > 30 and not main._waiting.visible:
			break
	await _wait(100)
	main.is_playing = false
	main._update_mouse()
	if _wants("out"):
		_hero_at(Vector2(-30.0, 522.0), FortPlan.AT)
		await _wait(80)
		await _shot("from_road")
		_look(Vector2(14.0, 33.0), 6.0, Vector2(0.0, 0.0), 4.0)
		await _wait(20)
		await _shot("front")
		_look(Vector2(30.0, 4.0), 4.0, Vector2(4.0, 0.0), 2.5)
		await _wait(20)
		await _shot("breach")
		_look(Vector2(-26.0, -26.0), 9.0, Vector2(0.0, 0.0), 4.0)
		await _wait(20)
		await _shot("back")
	if _wants("in"):
		_look(Vector2(8.6, 7.6), 4.4, Vector2(-5.0, -5.0), 1.6)
		await _wait(20)
		await _shot("yard")
		_look(Vector2(20.0, 18.0), 22.0, Vector2(0.0, -1.0), 0.0)
		await _wait(20)
		await _shot("above")
		_look(Vector2(1.6, 3.4), 2.0, Vector2(6.6, 5.6), 0.6)
		await _wait(20)
		await _shot("cart")
	if _wants("fight"):
		_hero_at(FortPlan.spot(Vector2(0.0, 24.0)), FortPlan.AT)
		await _wait(110)
		await _shot("watch_1")
		for i: int in 2:
			for foe: Enemy in fort.foes.filter(SecretSite.lives):
				foe.perish()
			_hero_at(FortPlan.spot(Vector2(0.0, 6.0)), FortPlan.AT)
			await _wait(150)
			await _shot("watch_%d" % (i + 2))
	if _wants("free"):
		_hero_at(FortPlan.spot(Vector2(0.5, 5.6)), FortPlan.AT)
		fort._dismiss()
		fort._free()
		await _wait(70)
		await _shot("free_moment")
		for one: Node in main.arena.get_node(^"Pickups").get_children():
			one.queue_free()
		_hero_at(FortPlan.spot(Fort.FIRE + Vector2(0.4, 2.7)), FortPlan.AT)
		await _wait(150)
		await _shot("free_fire")
		_look(Vector2(12.0, 27.0), 4.0, Vector2(-1.0, 0.0), 5.0)
		await _wait(20)
		await _shot("free_front")
		main.camera.make_current()
		main.is_playing = true
		main._ask_way(true)
		await _wait(30)
		await _shot("travel")
	print("FORT_LOOK done")
	get_tree().paused = false
	get_tree().quit()


func _wants(title: String) -> bool:
	return only.is_empty() or only.has(title)


func _hero_at(at: Vector2, to: Vector2) -> void:
	world.prepare(at)
	main._put_hero(world.ground_point(at.x, at.y) + Vector3.UP * 0.05, Vector3(to.x - at.x, 0.0, to.y - at.y).normalized(), true)
	main.camera.make_current()


func _look(from: Vector2, high: float, to: Vector2, aim: float) -> void:
	var a: Vector2 = FortPlan.spot(from)
	var b: Vector2 = FortPlan.spot(to)
	eye.look_at_from_position(world.ground_point(a.x, a.y) + Vector3.UP * high, world.ground_point(b.x, b.y) + Vector3.UP * aim)
	eye.make_current()


func _wait(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/fort_%s.jpg" % title, 0.92)
