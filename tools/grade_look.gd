extends Node
## The places that are not the open world with each proposal of finish, in the same pictures. 0 is the game without them.
## Usage: BIG=1 tools/small.sh -s res://tools/play.gd -- grade_look <tag> <hall|throne|heaven|bishop|duelist|king> [only=0..3 ...]
## Pictures: build/captures/cor_<tag>_<name>_<proposal>.jpg

const SCENES: Dictionary[String, String] = {
	"hall": "res://scenes/areas/lobby_hall.tscn", "throne": "res://scenes/areas/lobby_throne.tscn", "heaven": "res://scenes/areas/lobby_heaven.tscn",
}
## Name in the scene, name of the picture, and what leans.
const VIEWS: Dictionary[String, Array] = {
	"hall": [["enter", "interior_entrada", &""], ["nave", "interior_nave", &""], ["turn", "interior_curva", &""]],
	"throne": [["yard", "noite_patio", &""], ["throne", "chefe_rei", &"boss"], ["dungeon", "masmorra_corredor", &"dungeon"], ["cell", "masmorra_cela", &"dungeon"]],
	"heaven": [["wide", "lobby_largo", &""], ["low", "lobby_baixo", &""]],
}

var _words: PackedStringArray
var _eye: Camera3D = Camera3D.new()


func _ready() -> void:
	get_window().unfocusable = true
	Settings.set_process_input(false)
	get_tree().create_timer(90.0).timeout.connect(get_tree().quit)
	_words = OS.get_cmdline_user_args()
	_eye.fov = 60.0
	_eye.far = 4000.0
	var what: String = _words[2]
	if SCENES.has(what):
		await _place(what)
	else:
		await _boss(what)
	print("GRADE_LOOK done")
	get_tree().quit()


func _place(what: String) -> void:
	var place: LobbySketch = (load(SCENES[what]) as PackedScene).instantiate()
	add_child(place)
	RenderingServer.global_shader_parameter_set(&"damp", Lobby.DAMP)
	Grade.mark((place.get_node(^"WorldEnvironment") as WorldEnvironment).environment, place.profile, place.profile_light)
	add_child(_eye)
	_eye.make_current()
	if what == "throne":
		var king: Node3D = (load("res://assets/models/king.glb") as PackedScene).instantiate()
		add_child(king)
		king.position = Vector3(3.0, 0.0, 1.5)
	await get_tree().create_timer(1.0).timeout
	for view: Array in VIEWS[what]:
		for known: Array in place.views:
			if known[0] == view[0]:
				_eye.look_at_from_position(known[1], known[2])
		for kind: StringName in Grade.OVER:
			Grade.lean(kind, 0.0)
		if view[2] == &"boss":
			# without a fight the finish of the boss is asked by hand
			Grade.set_process(false)
			Grade._wanted[&"boss"] = 1.0
		elif view[2] != &"":
			Grade.lean(view[2], 1.0)
		await _all(view[1], view[2])


func _boss(what: String) -> void:
	var lab: BossLab = (load("res://scenes/lab/boss_lab.tscn") as PackedScene).instantiate()
	lab.which = StringName(what)
	get_tree().root.add_child(lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	(lab.get_node(^"Gui") as CanvasLayer).visible = false
	lab.player.has_controls = false
	lab.player.health.setup(1000000)
	lab.boss.rests = 1000000
	get_tree().root.add_child(_eye)
	_eye.make_current()
	_eye.look_at_from_position(Vector3(0.0, 2.9, 13.2), Vector3(0.0, 1.5, 2.0))
	await get_tree().create_timer(1.2).timeout
	await _all("chefe_" + ("bispo" if what == "bishop" else "duelista"), &"")


func _all(title: String, kind: StringName) -> void:
	for which: int in 4:
		if Array(_words).any(func(word: String) -> bool: return word.begins_with("only=")) and not _words.has("only=%d" % which):
			continue
		Grade.choose(which)
		if which > 0:
			_snap(kind)
		for i: int in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("res://build/captures/cor_%s_%s_%d.jpg" % [_words[1], title, which], 0.93)
	Grade.set_process(true)


func _snap(kind: StringName) -> void:
	Grade.snap()
	if kind == &"boss":
		Grade.leaning[&"boss"] = 1.0
		Grade._page = -1
		Grade._begin(Grade._now())
		Grade._go_on(ColorProfile.SIDE)
		Grade._apply()
