extends Node
## The Capataz das Correntes, movement by movement, in the real place with the real rules.
## Usage: godot --path . --fixed-fps 60 --resolution 960x540 -s res://tools/play.gd -- chainer_film <act,act|all> [every=N out=folder] [side=radians] [eye=metres]
## With --write-movie build/capataz/film.avi it becomes a film.
## Acts: arrive walk lash combo hook guard step roar whirl death

const ACTS: PackedStringArray = ["arrive", "walk", "combo", "hook", "guard", "step", "roar", "whirl", "death"]

var _arena: Arena
var _boss: Chainer
var _hero: Player
var _eye: Camera3D = Camera3D.new()
var _every: int = 0
var _out: String = ""
var _side: float = 0.9
var _far: float = 6.6
var _name: String = ""
var _tick: int = 0
var _look: Vector3


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(4)
	var acts: PackedStringArray = ACTS
	for word: String in OS.get_cmdline_user_args().slice(1):
		if word.begins_with("every="):
			_every = int(word.trim_prefix("every="))
		elif word.begins_with("out="):
			_out = word.trim_prefix("out=")
		elif word.begins_with("side="):
			_side = float(word.trim_prefix("side="))
		elif word.begins_with("eye="):
			_far = float(word.trim_prefix("eye="))
		elif word != "all":
			acts = word.split(",")
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
	Session.reset()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	get_tree().root.add_child(_arena)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hero = _arena.player
	_hero.has_controls = false
	_hero.health.setup(1000000)
	_eye.fov = 48.0
	get_tree().root.add_child(_eye)
	_eye.make_current()
	_arena.director.camera = null
	_boss = _arena.spawn_enemy(Vector3(0.0, 0.05, -3.0), Arena.CHAINER) as Chainer
	_boss.guard_chance = 0.0
	_boss.step_chance = 0.0
	await _wait(50)
	for one: String in acts:
		_name = one
		_tick = 0
		_place(3.0)
		await call("_" + one)
	get_tree().quit()


func _place(away: float) -> void:
	_boss._change_state(Enemy.State.CHASE)
	_boss._rest = 1000000
	_boss.velocity = Vector3.ZERO
	_boss.global_position = Vector3(0.0, 0.05, -1.5)
	_boss.visual.rotation.y = PI
	_hero.global_position = Vector3(0.0, 0.05, -1.5 + away)
	_hero.velocity = Vector3.ZERO
	_look = (_boss.global_position + _hero.global_position) * 0.5 + Vector3.UP * 1.35


func _wait(ticks: int) -> void:
	for i: int in ticks:
		_boss._cooldowns.clear()
		var middle: Vector3 = (_boss.global_position + _hero.global_position) * 0.5 + Vector3.UP * 1.35
		_look = _look.lerp(middle, 0.07)
		_eye.global_position = _look + Vector3(sin(_side), 0.24, cos(_side)) * _far
		_eye.look_at(_look)
		await get_tree().physics_frame
		_tick += 1
		if _every > 0 and _tick % _every == 0 and _name != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [_out, _name, _tick])


func _blow(file: String, more: int) -> void:
	_boss._strike_with(load("res://data/attacks/chainer_%s.tres" % file) as AttackData, more)


func _until_done(limit: int = 400) -> void:
	for i: int in limit:
		await _wait(1)
		if _boss.state != Enemy.State.ATTACK and _boss.state != Enemy.State.ROAR and _boss.act() == Chainer.Act.NONE:
			break
	_boss._rest = 1000000


func _arrive() -> void:
	_place(6.0)
	_boss.arrive()
	await _until_done(560)


func _walk() -> void:
	_place(8.5)
	await _wait(150)


func _combo() -> void:
	_place(2.8)
	_blow("lash", 2)
	await _until_done()


func _lash() -> void:
	_place(2.8)
	await _wait(40)
	_blow("lash", 0)
	await _until_done()
	await _wait(50)


func _hook() -> void:
	_place(6.2)
	_blow("hook", 0)
	await _until_done()
	await _wait(20)


func _guard() -> void:
	_place(2.0)
	_hero.visual.rotation.y = 0.0
	_boss._begin(Chainer.Act.GUARD)
	_boss.visual.roam(&"guard", 1.0, 0.09, 0.0)
	await _wait(14)
	_hero._start_attack(_hero.hero.combo[0], Vector3.FORWARD)
	await _until_done()
	await _wait(20)


func _step() -> void:
	_place(4.5)
	for side: float in [1.0, -1.0]:
		_boss._side = side
		_boss._begin(Chainer.Act.STEP)
		_boss.visual.play(&"step_l" if side > 0.0 else &"step_r", Chainer.STEP_TICKS, 0.08)
		await _until_done()


func _roar() -> void:
	_place(3.4)
	_boss.health.damage(_boss.health.health / 2 + 1)
	await _wait(3)
	await _until_done()


func _whirl() -> void:
	_place(5.0)
	_blow("whirl", 0)
	await _until_done()


func _death() -> void:
	_place(2.6)
	_boss.hurtbox.invulnerable = false
	_boss.hurtbox.take(Hit.new(1000000, Vector3.FORWARD, 2.0))
	await _wait(200)
