extends Node
## Pictures of the errand of the mages, with the camera and the screen of the game.
## Usage: tools/film.sh -- errand_film <tag> [offer|herb|coal|circle|bag ...] --mundo --film    Pictures: build/captures/errand_<tag>_<nn>_<what>.png

var _main: Main
var _tag: String = "a"
var _count: int = 0


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(170.0).timeout.connect(get_tree().quit)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	var words: Array = Array(OS.get_cmdline_user_args()).slice(1).filter(func(word: String) -> bool: return not word.begins_with("--"))
	if not words.is_empty():
		_tag = words.pop_front()
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(_main)
	await _wait(30)
	_main.player.health.setup(1000000)
	_main.expedition.battles._wait = INF
	for what: String in ["offer", "herb", "coal", "circle", "bag"]:
		if words.is_empty() or what in words:
			await call("_" + what)
	get_tree().quit()


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _shoot(what: String) -> void:
	await RenderingServer.frame_post_draw
	get_window().get_texture().get_image().save_png("res://build/captures/errand_%s_%02d_%s.png" % [_tag, _count, what])
	_count += 1


## Stands there and looks at the place.
func _go(at: Vector2, eye: Vector2) -> void:
	_main.field.prepare(at)
	_main.player.global_position = _main.field.ground_point(at.x, at.y) + Vector3.UP * 0.1
	_main.player.velocity = Vector3.ZERO
	_look(eye - at)
	await _wait(20)


func _look(way: Vector2) -> void:
	_main.camera_rig.look_to_open(Vector3(way.x, 0.0, way.y).normalized(), -14.0)


func _kill(bodies: Array) -> void:
	for one: Variant in bodies.duplicate():
		if is_instance_valid(one) and (one as Enemy).is_alive():
			var body: Enemy = one
			body.hurtbox.invulnerable = false
			body.hurtbox.guard = Callable()
			body.hurtbox.take(Hit.new(10000000, Vector3.FORWARD, 1.0))


func _offer() -> void:
	Session.errand.part = MageErrand.Part.NONE
	var battles: Battles = _main.expedition.battles
	var place: Vector2 = Battles.PLACES[6]
	await _go(place + Vector2(0.0, -9.0), place)
	battles.start(place, Battles.SIDES[4])
	await _wait(60)
	battles._hero_helped = true
	_kill(battles.bodies.filter(func(one: Variant) -> bool: return is_instance_valid(one) and not (one as Enemy).is_friend()))
	for i: int in 60:
		await _wait(10)
		if _main.expedition.errands.asker != null:
			break
	var mage: SmokeMage = _main.expedition.errands.asker
	if mage == null:
		return
	_main.player.global_position = mage.global_position + Vector3(0.0, 0.1, -3.2)
	_look(Vector2(0.25, 1.0))
	await _wait(50)
	await _shoot("offer")
	_main.expedition.errands.use()
	await _wait(60)
	await _shoot("accepted")
	await _wait(200)
	battles.finish()


func _herb() -> void:
	Session.errand.part = MageErrand.Part.HERBS
	var errands: MageErrands = _main.expedition.errands
	errands._prepare()
	for i: int in 3:
		var place: Vector2 = MageErrands.HERB_PLACES[i]
		await _go(place + Vector2(0.0, -7.0), place)
		await _wait(90)
		await _shoot("guards")
		_kill(errands.guards[i])
		await _go(place + Vector2(1.8, -3.0), place + Vector2(0.9, 0.0))
		await _wait(60)
		await _shoot("herb")
		await _go(place + Vector2(0.0, -1.5), place)
		await _wait(30)
		await _shoot("found")


func _coal() -> void:
	Session.errand.part = MageErrand.Part.COAL
	var errands: MageErrands = _main.expedition.errands
	errands._prepare()
	await _go(MageErrands.COAL_PLACE + Vector2(0.0, -12.0), MageErrands.COAL_PLACE)
	await _wait(140)
	# From three sides, because a tree may stand in front of one of them.
	for side: Vector2 in [Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(-1.0, 0.3)]:
		for one: Variant in _main.expedition.battles.bodies:
			if is_instance_valid(one) and one is Cyclops:
				var there: Vector3 = _main.field.to_local((one as Cyclops).global_position)
				var giant: Vector2 = Vector2(there.x, there.z)
				await _go(giant + side * 8.0, giant + side.orthogonal() * 2.5)
				await _shoot("cyclops")
	_kill(_main.expedition.battles.bodies.filter(func(one: Variant) -> bool: return is_instance_valid(one) and one is Cyclops))
	await _wait(100)
	if is_instance_valid(errands.coal):
		_main.player.global_position = errands.coal.global_position + Vector3(0.0, 0.1, -3.5)
		_look(Vector2(0.2, 1.0))
		await _wait(30)
		await _shoot("coal")
		_main.player.global_position = errands.coal.global_position
		await _wait(30)
		await _shoot("taken")
	await _wait(200)
	_main.expedition.battles.finish()


func _circle() -> void:
	Session.errand.part = MageErrand.Part.CIRCLE
	var errands: MageErrands = _main.expedition.errands
	errands._prepare()
	var place: Vector2 = MageErrands.CIRCLE_PLACE
	await _go(place + Vector2(0.0, -8.0), place)
	await _wait(100)
	await _shoot("circle")
	await _go(place + Vector2(0.0, -4.2), place)
	await _shoot("ready")
	errands.use()
	for i: int in 3:
		for t: int in 40:
			await _wait(10)
			if errands.wave == i and errands._to_come.is_empty():
				break
		await _wait(200)
		await _go(place + Vector2(0.0, -7.5), place)
		await _shoot("wave")
		_kill(errands.foes)
	for t: int in 60:
		await _wait(10)
		if errands.circle == MageErrands.Circle.LIT:
			break
	await _go(place + Vector2(0.0, -7.5), place)
	await _wait(120)
	await _shoot("lit")
	await _wait(140)
	await _shoot("prize")
	await _wait(300)


func _bag() -> void:
	Session.win_gift(MageErrand.HAT)
	Session.win_gift(MageErrand.JOINT)
	if Session.hat == null:
		Session.change_hat()
	while Session.weapon_look() == null or Session.weapon_look().gift == &"":
		Session.change_look()
	await _go(Vector2(-22.0, 634.0), Vector2(-22.0, 660.0))
	await _wait(90)
	await _shoot("walk")
	_main.screens.open(_main.inventory_screen)
	for i: int in 80:
		await get_tree().process_frame
	await _shoot("bag")
	_main.screens.back()
