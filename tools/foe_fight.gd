extends Node
## The new people of the valley against the hero, in the day of the open world. Nothing of the match of the player is touched.
## To play: tools/jogar_inimigos.ps1 (F5 Inquisidor, F6 Penitentes, F7 Besteiras, F8 Cepo, F9 Zumbis, F10 takes all away).
## Pictures of each one doing what only he does, and the weight of twelve of them: tools/small.sh -s res://tools/play.gd -- foe_fight --film

const AT: Vector2 = Vector2(4.0, 520.0)
const KEYS: Dictionary[int, Array] = {KEY_F5: [&"INQUISITOR", 1], KEY_F6: [&"PENITENT", 2], KEY_F7: [&"CROSSBOW", 2], KEY_F8: [&"STUMP", 1], KEY_F9: [&"ZOMBIE", 2]}

var _main: Main
var _eye: Camera3D
var _foes: Array[Enemy] = []


func _ready() -> void:
	var films: bool = "--film" in OS.get_cmdline_user_args()
	Session.store.folder = "user://fight_foe"
	if films:
		get_window().unfocusable = true
		Settings.set_process_input(false)
		get_tree().create_timer(85.0).timeout.connect(get_tree().quit)
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_main.starts_in_menu = false
	get_tree().root.add_child(_main)
	await _wait(0.5)
	_main.start_world()
	while _main._curtain.visible or _main.expedition == null:
		await get_tree().process_frame
	_main.expedition.set_physics_process(false)
	_main.field.prepare(AT)
	_main.player.respawn(_main.field.ground_point(AT.x, AT.y))
	if films:
		_film()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _main == null or _main.expedition == null:
		return
	if key.keycode == KEY_F10:
		_clear()
	elif KEYS.has(key.keycode):
		for i: int in int(KEYS[key.keycode][1]):
			_call(KEYS[key.keycode][0], _main.player.get_facing().rotated(Vector3.UP, 0.25 * i) * (9.0 + i))


func _clear() -> void:
	for foe: Variant in _foes:
		if is_instance_valid(foe):
			(foe as Enemy).queue_free()
	_foes.clear()


func _call(kind: StringName, offset: Vector3) -> Enemy:
	var scene: PackedScene = {&"INQUISITOR": Arena.INQUISITOR, &"PENITENT": Arena.PENITENT, &"CROSSBOW": Arena.CROSSBOW, &"STUMP": Arena.STUMP, &"ZOMBIE": Arena.ZOMBIE}[kind]
	var foe: Enemy = scene.instantiate()
	foe.setup(_main.player, _main.arena.director, _main.arena.effects, 1.0, 1.0)
	# the field gives a place of the map, and the map does not stand in the middle of the world
	var at: Vector3 = _main.field.to_local(_main.player.global_position) + offset
	_main.arena.take_in(foe, _main.field.ground_point(at.x, at.z) + Vector3.UP * 0.05)
	_foes.append(foe)
	return foe


func _film() -> void:
	_main.player.has_controls = false
	_main.player.health.setup(10000000)
	_main.hud.hide()
	_eye = Camera3D.new()
	add_child(_eye)
	_eye.fov = 50.0
	_eye.make_current()
	_look(Vector3(5.5, 2.4, 3.0), Vector3(0.0, 1.0, -3.0))
	for line: Array in [[&"CROSSBOW", 9.0, "attack_shot", [30, 56, 64, 76, 112]], [&"STUMP", 6.5, "attack_root", [40, 62, 72, 84, 96]], [&"PENITENT", 2.6, "attack_spit", [40, 66, 80, 100, 124]], [&"INQUISITOR", 4.0, "attack_fall", [34, 50, 57, 70]]]:
		var foe: Enemy = _call(line[0], Vector3.FORWARD * float(line[1]))
		foe.data = foe.data.duplicate()
		var only: Array[AttackData] = foe.data.attacks.filter(func(attack: AttackData) -> bool: return String(attack.animation) == line[2])
		foe.data.attacks = only
		var until: int = Time.get_ticks_msec() + 9000
		while foe.state != Enemy.State.ATTACK and Time.get_ticks_msec() < until:
			await get_tree().physics_frame
		for tick: int in line[3]:
			while foe.state == Enemy.State.ATTACK and foe._state_ticks < tick:
				await get_tree().physics_frame
			await _shot("%s_%03d" % [line[0], tick])
		if line[0] == &"PENITENT":
			foe.hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 1.0))
			for i: int in 3:
				await _wait(0.45)
				await _shot("PENITENT_fall_%d" % i)
			var other: Penitent = _call(&"PENITENT", Vector3(1.5, 0.0, -4.0)) as Penitent
			await _wait(1.0)
			other.hurtbox.take(Hit.new(1, Vector3.FORWARD, 1.0, false, false, true))
			await _wait(0.5)
			await _shot("PENITENT_out")
		_clear()
		await _wait(0.5)
	# the weight of a full field, half of them of each kind
	_look(Vector3(0.0, 4.0, 7.0), Vector3(0.0, 0.5, -4.0))
	await _wait(1.0)
	var empty: float = await _pace()
	for i: int in 12:
		_call([&"PENITENT", &"STUMP", &"CROSSBOW"][i % 3], Vector3(-7.5 + 1.4 * i, 0.0, -5.0 - (i % 3) * 1.6))
	await _wait(2.5)
	await _shot("crowd")
	print("WEIGHT empty %.2f ms, twelve %.2f ms" % [empty, await _pace()])
	get_tree().quit()


## Milliseconds of the graphics card for a frame, in the middle of two seconds.
func _pace() -> float:
	var view: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var found: Array[float] = []
	for i: int in 120:
		await get_tree().process_frame
		found.append(RenderingServer.viewport_get_measured_render_time_gpu(view) + RenderingServer.viewport_get_measured_render_time_cpu(view))
	found.sort()
	return found[60]


func _look(from: Vector3, to: Vector3) -> void:
	var middle: Vector3 = _main.player.global_position
	_eye.look_at_from_position(middle + from, middle + to)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/fight_%s.jpg" % title, 0.92)
