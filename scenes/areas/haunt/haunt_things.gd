class_name HauntThings
extends CircusPlace
## What fell from the wagons of the circus on its way through the wood: lamps, a wagon, horses, a stage with its audience and a music box.
## Who only watches is here; who gets up is in HauntWalk. The same pieces as in the circus.

## Benches of the second clearing: metres from its middle, and how many sit. They look at the stage.
const BENCHES: Array[Vector3] = [Vector3(-1.6, 1.0, 4), Vector3(1.6, 3.0, 4), Vector3(-1.2, 5.0, 4)]
## The places on them that wait for somebody of the pack.
const TAKEN: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 1)]
const STAGE: Vector2 = Vector2(0.0, -4.5)
## Horses of the third clearing: metres from its middle, turn and how far it fell to its side.
const HORSES: Array[Vector4] = [Vector4(-2.2, -1.5, 0.6, 1.30), Vector4(2.6, 2.4, 2.3, 0.28), Vector4(0.4, -6.0, 1.5, -0.22), Vector4(-3.0, 5.2, 3.6, 1.36)]
## Strings of lamps over the path, with a doll that hangs: the point of the path, and on which side its first post stands.
const STRINGS: Array[int] = [5, 12]
## Lamps that somebody left on the ground, along the path.
const TRACES: Array[Vector2] = [Vector2(3.6, 899.0), Vector2(-13.5, 926.5), Vector2(-20.0, 964.5), Vector2(14.5, 979.0), Vector2(36.5, 1017.0), Vector2(-6.0, 1040.0), Vector2(-30.5, 1068.0)]

var wood: HauntedWood
var _guests: Array[Node3D] = []
var _hung: Array[Node3D] = []
## By clearing: its lamp and the paint that shines with it.
var _signs: Array[Array] = []
var _music: AudioStreamPlayer3D
var _time: float = 0.0


func _ready() -> void:
	dice.seed = 9
	_mix_paints()
	_leave_wagon()
	_raise_stage()
	_drop_horses()
	_leave_box()
	for i: int in STRINGS:
		_hang_string(i)
	for spot: Vector2 in TRACES:
		_stand(&"lamp", _on(spot), dice.randf() * TAU)
		_lamp(_on(spot) + Vector3.UP * 0.35, 1.7, 7.5)
	_add_sounds()


## On the ground, by the place in the wood.
func _on(spot: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(spot.x, wood.height(spot.x, spot.y) + up, spot.y)


## Red while its dolls wait, warm when they fell.
func _sign(index: int, off: Vector2) -> void:
	var spot: Vector3 = _on(HauntPlan.glade(index) + off)
	var shine: StandardMaterial3D = (_paints[&"glow"] as StandardMaterial3D).duplicate()
	for node: Node in _stand(&"lamp", spot, 0.4, 1.5).find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		for i: int in part.mesh.get_surface_count():
			if part.get_surface_override_material(i) == _paints[&"glow"]:
				part.set_surface_override_material(i, shine)
	_signs.append([_lamp(spot + Vector3.UP * 0.7, 3.4, 13.0), shine])
	calm(index, false)


func calm(index: int, is_calm: bool) -> void:
	(_signs[index][0] as OmniLight3D).light_color = WARM if is_calm else BLOOD
	(_signs[index][1] as StandardMaterial3D).emission = WARM if is_calm else BLOOD
	(_signs[index][1] as StandardMaterial3D).albedo_color = Color(1.0, 0.72, 0.36) if is_calm else Color(1.0, 0.25, 0.12)
	if index == HauntPlan.GLADES.size() - 1 and _music != null:
		hush(is_calm)


## The music box plays only for who did not wake anybody yet.
func hush(on: bool) -> void:
	_music.stream_paused = on


func _leave_wagon() -> void:
	var where: Vector3 = _on(HauntPlan.glade(0) + Vector2(0.4, -0.2), -0.18)
	var wagon: Node3D = _stand_prop(&"wagon", where, 0.9, 5.6)
	# a wheel is gone
	wagon.rotate_object_local(Vector3.RIGHT, 0.13)
	_block(Vector3(5.0, 3.6, 2.5), where + Vector3.UP * 1.8, 0.9)
	_sign(0, Vector2(2.6, 2.6))


func _raise_stage() -> void:
	var middle: Vector2 = HauntPlan.glade(1)
	var boards: BoxMesh = BoxMesh.new()
	boards.size = Vector3(5.0, 0.34, 2.6)
	var stage: MeshInstance3D = MeshInstance3D.new()
	stage.mesh = boards
	stage.material_override = _paints[&"wood"]
	stage.position = _on(middle + STAGE, 0.10)
	stage.rotation = Vector3(0.0, 0.0, 0.035)
	add_child(stage)
	_block(boards.size, stage.position)
	var star: Node3D = _doll(_on(middle + STAGE, 0.27), 0.0, 0.78)
	_give_seat(star)
	_guests.append(star)
	for row: int in BENCHES.size():
		_seat(row, middle)
	var tent: Vector3 = _on(middle + Vector2(-9.0, -10.5))
	_stand(&"stall", tent, 0.7, 1.15)
	_drum(2.8, 4.0, tent)
	_sign(1, STAGE + Vector2(3.4, 0.9))


## A bench and who watches from it, with their backs to whoever comes from behind.
func _seat(row: int, middle: Vector2) -> void:
	var many: int = int(BENCHES[row].z)
	var where: Vector3 = _on(middle + Vector2(BENCHES[row].x, BENCHES[row].y))
	var plank: BoxMesh = BoxMesh.new()
	plank.size = Vector3(many * 0.95 + 0.5, 0.09, 0.42)
	var parts: Array[Array] = [[plank, Vector3.UP * 0.40]]
	for side: float in [-1.0, 1.0]:
		var leg: BoxMesh = BoxMesh.new()
		leg.size = Vector3(0.12, 0.5, 0.38)
		parts.append([leg, Vector3(side * many * 0.42, 0.12, 0.0)])
	for one: Array in parts:
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = one[0]
		part.material_override = _paints[&"wood"]
		part.position = where + one[1]
		add_child(part)
	for i: int in many:
		if Vector2i(row, i) in TAKEN:
			continue
		_guests.append(_doll(where + Vector3((i - (many - 1) * 0.5) * 0.95, 0.0, -0.20), PI + dice.randf_range(-0.12, 0.12), dice.randf_range(0.66, 0.74)))


func _drop_horses() -> void:
	var middle: Vector2 = HauntPlan.glade(2)
	for one: Vector4 in HORSES:
		var spot: Vector2 = middle + Vector2(one.x, one.y)
		var horse: Node3D = _stand_prop(&"horse", _on(spot, 0.45 if absf(one.w) > 1.0 else -0.05), one.z, 1.9)
		horse.rotate_object_local(Vector3.RIGHT, one.w)
		_block(Vector3(1.7, 1.2, 0.7), _on(spot, 0.6), one.z)
	_sign(2, Vector2(0.6, 0.6))


func _leave_box() -> void:
	var where: Vector3 = _on(HauntPlan.glade(3))
	_stand_prop(&"box", where, 0.5, 1.25)
	_block(Vector3(1.1, 1.0, 1.1), where + Vector3.UP * 0.5, 0.5)
	_music = _sound("res://assets/audio/circus/music_box.wav", where + Vector3.UP, -5.0, 9.0, 75.0)
	_music.pitch_scale = 0.62
	_sign(3, Vector2(1.5, 1.2))


func _hang_string(at: int) -> void:
	var middle: Vector2 = HauntPlan.TRAIL[at]
	var side: Vector2 = (HauntPlan.TRAIL[at + 1] - middle).normalized().orthogonal() * 4.0
	var ends: Array[Vector3] = []
	for way: float in [1.0, -1.0]:
		var foot: Vector3 = _on(middle + side * way)
		# the arm looks at the path
		_stand(&"post", foot, atan2(side.y * way, -side.x * way))
		_drum(0.16, 5.0, foot, 1)
		ends.append(foot + Vector3.UP * 5.1)
	_lamp(ends[0] + Vector3(-side.x * 0.22, -0.7, -side.y * 0.22), 2.2, 9.0)
	_hang_garland(ends[0], ends[1])
	var high: float = (ends[0].y + ends[1].y) * 0.5 - 0.85
	var puppet: Node3D = _doll(_on(middle, 2.3), 0.0, 0.74)
	for string: Vector2 in [Vector2(-0.26, 0.55), Vector2(0.26, 0.55), Vector2(0.0, 1.4)]:
		var line: CylinderMesh = CylinderMesh.new()
		line.top_radius = 0.012
		line.bottom_radius = 0.012
		line.height = maxf(high - puppet.position.y - string.y, 0.1)
		line.radial_segments = 5
		var thread: MeshInstance3D = MeshInstance3D.new()
		thread.mesh = line
		thread.material_override = _paints[&"rope"]
		thread.position = Vector3(string.x, string.y + line.height * 0.5, 0.0)
		puppet.add_child(thread)
	_hung.append(puppet)


func _add_sounds() -> void:
	_sound("res://assets/audio/circus/whispers.wav", _on(HauntPlan.glade(1), 1.2), -5.0, 5.0, 26.0)
	_sound("res://assets/audio/circus/creak.wav", _on(HauntPlan.TRAIL[STRINGS[0]], 4.0), -9.0, 5.0, 26.0)
	_sound("res://assets/audio/circus/creak.wav", _on(HauntPlan.TRAIL[STRINGS[1]], 4.0), -9.0, 5.0, 26.0)
	var wind: AudioStreamPlayer = AudioStreamPlayer.new()
	wind.stream = load("res://assets/audio/circus/wind.wav")
	wind.volume_db = -12.0
	wind.bus = &"Ambience"
	wind.autoplay = true
	add_child(wind)


## A box under who waits for the hero. It stays when he gets up.
func give_box(where: Vector3, turn: float) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = where
	holder.rotation.y = turn
	add_child(holder)
	_give_seat(holder)


## Somebody laughs, from where nobody is.
func laugh(where: Vector3) -> void:
	_cry(&"giggle", where, 2.0)


func _process(delta: float) -> void:
	_time += delta
	for i: int in _lamps.size():
		# weak flames; now and then one almost dies
		var beat: float = 0.86 + 0.14 * sin(_time * (7.0 + i % 5) + i * 3.1) * sin(_time * 3.7 + i)
		_lamps[i].light_energy = (_lamps[i].get_meta(&"energy") as float) * beat * (1.0 - 0.85 * smoothstep(0.965, 0.99, sin(_time * 0.31 + i * 1.73)))
	for i: int in _hung.size():
		_hung[i].rotation = Vector3(0.05 * sin(_time * 0.8 + i), _hung[i].rotation.y, 0.07 * sin(_time * 0.63 + i * 2.0))
	var eye: Camera3D = get_viewport().get_camera_3d()
	if hero == null or eye == null:
		return
	for guest: Node3D in _guests + _hung:
		if guest.global_position.distance_to(hero.global_position) < 50.0 and is_unseen(eye, guest.global_position):
			_look_at_hero(guest)
