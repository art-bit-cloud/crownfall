extends Node
## Pictures of the fight with the king of the circus. Usage: tools/film.sh -- jester_look <tag> [part of a name] --film   They go to build/captures.

const FAR: Vector3 = CircusLab.FAR
## Name, blow, where the hero stands, in which ticks, and how far the free eye is at his side. Zero: the camera of the game.
const BLOWS: Array[Array] = [
	["slash", Vector3(0.0, 0.05, 2.6), [30, 47, 79, 113], 5.5],
	["leap", Vector3(0.0, 0.05, 8.0), [30, 55, 68, 90], 9.0],
	["spin", Vector3(0.0, 0.05, 3.0), [40, 54, 68, 100], 6.5],
	["vanish", Vector3(0.0, 0.05, 5.0), [30, 58, 134, 172], 0.0],
	["throw", Vector3(0.0, 0.05, 7.0), [40, 58, 66, 76, 90], 9.0],
	["rush", Vector3(0.0, 0.05, 6.0), [30, 42, 47, 54, 90], 9.0],
	["juggle", Vector3(0.0, 0.05, 7.0), [40, 60, 84, 110, 134], 9.0],
	["cannon", Vector3(0.0, 0.05, 6.0), [40, 70, 112, 134, 142, 165], 12.0],
	["box", Vector3(0.0, 0.05, 4.0), [52, 98, 111, 118, 150], 4.5],
]

var _lab: CircusLab
var _eye: Camera3D = Camera3D.new()
var _tag: String


func _ready() -> void:
	get_window().unfocusable = true
	get_tree().create_timer(100.0).timeout.connect(get_tree().quit)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_tag = args[1]
	var only: String = args[2] if args.size() > 2 and not args[2].begins_with("--") else ""
	seed(3)
	_lab = (load("res://scenes/lab/circus_lab.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(_lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_lab.go_in()
	_lab.fight()
	_lab.player.has_controls = false
	_eye.fov = 50.0
	add_child(_eye)
	if only in ["", "hello"]:
		for tick: int in [70, 140]:
			await _wait(70)
			await _shot("hello_%d" % tick)
	_lab.king._hello = 0
	for blow: Array in BLOWS:
		if only in ["", blow[0]]:
			await _film(blow)
	if only in ["", "gates"]:
		_place(Vector3(0.0, 0.05, 5.0))
		for side: float in [1.0, -1.0]:
			_eye.look_at_from_position(FAR + Vector3(2.0, 2.4, side * 3.0), FAR + Vector3(0.0, 1.0, side * 16.0))
			_eye.make_current()
			await _wait(20)
			await _shot("gate_%d" % side)
	if only in ["", "copies"]:
		await _copies()
	get_tree().quit()


func _wait(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _place(hero: Vector3) -> void:
	var king: JesterKing = _lab.king
	king.clean()
	king._change_state(Enemy.State.CHASE)
	king.hurtbox.invulnerable = false
	king.rests = 1000000
	king.global_position = FAR + Vector3(0.0, 0.05, 0.0)
	king.visual.rotation.y = PI
	_lab.player.respawn(FAR + hero)
	_lab.player.health.setup(1000000)
	_lab.player.visual.rotation.y = 0.0
	_lab.rig.look_to(Vector3.FORWARD, CircusLab.VIEW)


func _aim(side: float, hero: Vector3) -> void:
	if side == 0.0:
		(_lab.get_node("CameraRig/Camera3D") as Camera3D).make_current()
		return
	_eye.look_at_from_position(FAR + Vector3(side, 2.0, hero.z * 0.5 + 1.0), FAR + Vector3(0.0, 1.3, hero.z * 0.5))
	_eye.make_current()


func _film(blow: Array) -> void:
	_place(blow[1])
	await _wait(20)
	_aim(blow[3], blow[1])
	_lab.king.strike_with(load("res://data/attacks/jester_%s.tres" % blow[0]) as BossAttack)
	var gone: int = 0
	for tick: int in blow[2]:
		await _wait(tick - gone)
		gone = tick
		await _shot("%s_%d" % [blow[0], tick])
	await _wait(60)


func _copies() -> void:
	_place(Vector3(0.0, 0.05, 5.0))
	_aim(0.0, Vector3.ZERO)
	await _wait(30)
	_lab.bring_to(0.5)
	await _wait(60)
	await _shot("change")
	while _lab.king.state == Enemy.State.ROAR:
		await _wait(1)
	_place(Vector3(0.0, 0.05, 3.0))
	_lab.king._fill_the_ring()
	await _wait(12)
	await _shot("copies_0")
	for i: int in 16:
		await _wait(12)
		await _shot("dance_%d" % i)
	_eye.look_at_from_position(FAR + Vector3(0.0, 7.0, 13.0), FAR + Vector3(0.0, 0.5, 2.0))
	_eye.make_current()
	await _wait(30)
	await _shot("copies_1")
	# the real one and a false one, face to face with the eye
	for who: JesterKing in [_lab.king, _lab.king.copies[0]]:
		var ahead: Vector3 = who.get_facing()
		_eye.look_at_from_position(who.global_position + ahead * 3.4 + Vector3.UP * 1.5, who.global_position + Vector3.UP * 1.35)
		await _wait(3)
		await _shot("face_%s" % ("false" if who.is_copy() else "real"))
	_lab.king.copies[0].light()
	await _wait(24)
	await _shot("fuse")
	_lab.king.hurtbox.take(Hit.new(50, Vector3.FORWARD, 1.0))
	var king: JesterKing = _lab.king
	await _wait(20)
	_eye.look_at_from_position(king.global_position + king.get_facing() * 4.0 + Vector3(1.6, 1.6, 0.0), king.global_position + Vector3.UP)
	for tick: int in 4:
		await _wait(24)
		print("found ", king.state, " ", king.visual.current_clip(), " ", king._hurt_ticks)
		await _shot("found_%d" % tick)
	king._change_state(Enemy.State.CHASE)
	king.health.damage(king.health.health)
	await _wait(100)
	await _shot("dead")


func _shot(what: String) -> void:
	await RenderingServer.frame_post_draw
	var picture: Image = get_viewport().get_texture().get_image()
	var dark: bool = picture.get_pixel(480, 270).get_luminance() + picture.get_pixel(480, 400).get_luminance() + picture.get_pixel(200, 270).get_luminance() < 0.02
	var eye: Camera3D = get_viewport().get_camera_3d()
	print(what, " BLACK" if dark else " ok", " eye ", eye.global_position - FAR, " basis ", eye.global_basis.is_finite(), " hero ", _lab.player.global_position - FAR)
	picture.save_jpg("res://build/captures/jester_%s_%s.jpg" % [_tag, what], 0.9)
