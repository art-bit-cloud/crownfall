class_name CircusTent
extends CircusPlace
## The inside of the great tent. The ring is empty, the throne too, and it is dark: the show only begins when somebody steps into the middle.
## It stands far from the town and is only awake while the hero is in it. The ring is at the origin, the door at +Z and the stage at -Z.

## Bulbs of a house that is lit, and the same after the king was reached.
const HOUSE: Color = Color(1.0, 0.76, 0.50)
const ANGER: Color = Color(1.0, 0.24, 0.13)
const HOUSE_LIGHT: float = 4.6
const SAND: Shader = preload("res://scenes/areas/circus/circus_sand.gdshader")
const START: Vector3 = Vector3(0.0, 0.05, 24.4)
const DOOR: float = 26.2
const THRONE: Vector3 = Vector3(0.0, 1.1, -22.6)
const KING_AT: Vector3 = Vector3(0.0, 1.1, -19.4)
const BEHIND: Vector3 = Vector3(0.0, 0.0, 22.0)
const STAGE_FRONT: float = -17.3
## The benches: where the first one starts, how deep and how high each is. The same as in art/circus.py.
const FIRST: float = 16.8
const DEEP: float = 2.0
const LOW: float = 0.9
const RISE: float = 0.6
const ROWS: int = 5
## From where to where they go around, in degrees from +X to the stage.
const SIDES: Array[Vector2] = [Vector2(-73.0, 60.0), Vector2(120.0, 253.0)]
const CROWD_SHARE: Array[float] = [0.4, 0.65, 1.0, 1.0]
## Seconds of the show, from the first step into the middle.
const FOUND: float = 0.9
const LIT: float = 3.4
const CLAP: float = 3.7
const LOST: float = 7.0
const KING: float = 7.7
const NEAR: float = 7.5
const GONE: float = 1.3
## From the last laugh of the show to the fight, and between two claps.
const PAUSE: float = 1.8
const CLAP_REST: float = 5.0
## The ring of the fight: the king stays in it, and dolls stand in the two ways out.
const RING: float = 13.0
const FIGHT_LIGHT: float = 5.5
## Red, but with light enough to read the blows.
const FURY: Color = Color(1.0, 0.42, 0.27)
const GATES: Array[Vector3] = [Vector3(0.0, 0.0, 16.4), Vector3(0.0, 0.0, -14.4)]

## The show is over and he wants to play.
signal called

var guests: MultiMesh
var show_time: float = -1.0
## Since the king was reached on the stage; below zero, he was not.
var last_time: float = -1.0

var _crowd: MultiMeshInstance3D
var _spot: SpotLight3D
var _house: Array[OmniLight3D] = []
var _strings: Array[Node3D] = []
var _burning: int = 0
var _swings: Array[Node3D] = []
var _king: Node3D
var _organ: AudioStreamPlayer3D
var _cues: Dictionary[StringName, bool] = {}
var _crowd_paint: ShaderMaterial
var _watched: Vector3 = THRONE
var _time: float = 0.0
var _is_over: bool = false
var _over_time: float = 0.0
var _foe: JesterKing
var _gates: Node3D
var _clap_rest: float = 0.0


static func air() -> Environment:
	var air: Environment = (load("res://scenes/areas/arena_environment.tres") as Environment).duplicate(true)
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.004, 0.004, 0.006)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.46, 0.52, 0.72)
	air.ambient_light_energy = 0.22
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	air.adjustment_saturation = 0.98
	air.fog_enabled = false
	air.volumetric_fog_enabled = true
	air.volumetric_fog_density = 0.011
	air.volumetric_fog_albedo = Color(0.80, 0.78, 0.74)
	air.volumetric_fog_length = 60.0
	return air


func _ready() -> void:
	dice.seed = 9
	_mix_paints()
	_paints[&"canvas"] = _paint(CANVAS, {&"torn": 0.0, &"patches": 0.10})
	_stand(&"arena", Vector3.ZERO)
	_lay_sand()
	_close_the_way()
	_dress()
	_seat_the_guests()
	_light_up()
	_king = _stand_king()
	_king.hide()
	_organ = _sound("res://assets/audio/circus/organ.wav", THRONE + Vector3.UP * 4.0, -9.0, 16.0, 90.0)
	_organ.stream_paused = true
	_sound("res://assets/audio/circus/whispers.wav", Vector3(18.0, 3.0, 4.0), -7.0, 7.0, 40.0)
	_sound("res://assets/audio/circus/canvas.wav", Vector3(0.0, 18.0, 0.0), -9.0, 14.0, 60.0)


## The crowd goes before its paint, which the server would still ask for its values.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_crowd):
		_crowd.free()


func _lay_sand() -> void:
	var disc: PlaneMesh = PlaneMesh.new()
	disc.size = Vector2(60.0, 60.0)
	var sand: MeshInstance3D = MeshInstance3D.new()
	sand.mesh = disc
	sand.material_override = _paint(SAND, {&"sand_a": load("res://assets/textures/map/brown_mud_02_a.png"), &"sand_b": load("res://assets/textures/map/brown_mud_02_b.png")})
	add_child(sand)
	_block(Vector3(80.0, 1.0, 80.0), Vector3(0.0, -0.5, 0.0))


## The fence of the benches, the sides of the door and of the stage. Over the fence only the hero is stopped, not the camera.
func _close_the_way() -> void:
	for side: Vector2 in SIDES:
		var pieces: int = 22
		for i: int in pieces:
			var turn: float = deg_to_rad(lerpf(side.x, side.y, (i + 0.5) / pieces))
			var out: Vector3 = Vector3(cos(turn), 0.0, -sin(turn))
			var wide: float = deg_to_rad(side.y - side.x) / pieces * (FIRST + 0.6) + 0.15
			_block(Vector3(0.6, 1.05, wide), out * (FIRST + 0.2) + Vector3.UP * 0.52, turn)
			_block(Vector3(0.6, 9.0, wide), out * (FIRST + 0.2) + Vector3.UP * 5.5, turn, 1)
	for side: float in [-1.0, 1.0]:
		# along the passage to the door
		var from: Vector3 = Vector3(sin(deg_to_rad(17.0)), 0.0, cos(deg_to_rad(17.0)))
		_block(Vector3(0.5, 9.0, 13.0), Vector3(side * from.x * 22.8, 4.5, from.z * 22.8), side * deg_to_rad(17.0))
		# from the benches to the stage, and along it
		_block(Vector3(5.0, 9.0, 0.5), Vector3(side * 9.8, 4.5, -16.2), side * -0.35, 1)
		_block(Vector3(0.5, 9.0, 10.0), Vector3(side * 7.4, 5.0, -21.8), 0.0, 1)
	_block(Vector3(18.0, 9.0, 0.6), Vector3(0.0, 4.5, 27.6))
	_block(Vector3(18.0, 9.0, 0.6), Vector3(0.0, 5.0, -25.2))
	_block(Vector3(15.0, 1.1, 9.4), Vector3(0.0, 0.55, -22.0))
	var ramp: BoxShape3D = BoxShape3D.new()
	ramp.size = Vector3(3.8, 0.3, 2.7)
	var slope: StaticBody3D = StaticBody3D.new()
	slope.collision_layer = 65
	slope.collision_mask = 0
	slope.position = Vector3(0.0, 0.42, -16.2)
	slope.rotation.x = 0.44
	var touch: CollisionShape3D = CollisionShape3D.new()
	touch.shape = ramp
	slope.add_child(touch)
	add_child(slope)


func _dress() -> void:
	_stand_prop(&"throne", THRONE, 0.0, 3.1)
	_block(Vector3(2.4, 4.0, 1.8), THRONE + Vector3.UP * 2.0)
	_stand_prop(&"cannon", Vector3(-11.6, 0.0, -11.0), 0.75, 2.2)
	_block(Vector3(2.0, 2.2, 2.8), Vector3(-11.6, 1.1, -11.0), 0.75)
	_stand_prop(&"box", Vector3(11.8, 0.0, -10.6), -0.8, 1.5)
	_block(Vector3(1.5, 1.4, 1.5), Vector3(11.8, 0.7, -10.6), -0.8)
	for side: float in [-1.0, 1.0]:
		var horse: Node3D = _stand_prop(&"horse", Vector3(side * 5.6, 1.1, -20.4), PI * 0.5 + side * 0.35, 2.3)
		horse.position.y += 0.05
	for spot: Vector3 in [Vector3(-7.0, 15.5, -2.0), Vector3(6.4, 14.6, -5.0), Vector3(1.5, 17.0, 8.0)]:
		var swing: Node3D = _stand(&"trapeze", spot, dice.randf_range(-0.5, 0.5))
		_swings.append(swing)
	for i: int in 2:
		var flyer: Node3D = _doll(Vector3.ZERO, 0.0, 0.74)
		flyer.reparent(_swings[i], false)
		flyer.position = Vector3(0.0, -9.42, 0.22)
		flyer.rotation = Vector3.ZERO


## One mesh for all of them. They sit in no order in the list, so that weaker cards show fewer without leaving a side empty.
func _seat_the_guests() -> void:
	var model: Node3D = MODELS[&"dummy"].instantiate()
	var part: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var skin: BaseMaterial3D = part.mesh.surface_get_material(0)
	var box: AABB = part.get_aabb()
	_crowd_paint = _paint(DOLL, {
		&"skin": skin.albedo_texture, &"bumps": skin.normal_texture, &"is_crowd": true, &"watched": THRONE,
		&"neck": box.position + box.size * Vector3(0.5, 0.735, 0.36),
	})
	var foot: Transform3D = Transform3D(Basis.IDENTITY, -Vector3(box.get_center().x, box.position.y, box.get_center().z))
	var places: Array[Transform3D] = []
	for row: int in ROWS:
		var r: float = FIRST + DEEP * row + 1.05
		for side: Vector2 in SIDES:
			var turn: float = deg_to_rad(side.x) + 0.04
			while turn < deg_to_rad(side.y) - 0.04:
				if dice.randf() < 0.86:
					var out: Vector3 = Vector3(cos(turn), 0.0, -sin(turn))
					var size: float = dice.randf_range(0.66, 0.76) / box.size.x
					var stand: Basis = Basis(Vector3.UP, atan2(-out.x, -out.z) + dice.randf_range(-0.12, 0.12)).scaled(Vector3.ONE * size)
					places.append(Transform3D(stand, out * r + Vector3.UP * (LOW + RISE * row)) * foot)
				turn += dice.randf_range(1.15, 1.6) / r
	for i: int in range(places.size() - 1, 0, -1):
		var other: int = dice.randi_range(0, i)
		var kept: Transform3D = places[i]
		places[i] = places[other]
		places[other] = kept
	_crowd = _scatter(part.mesh, places, _crowd_paint, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	guests = _crowd.multimesh
	guests.visible_instance_count = roundi(places.size() * CROWD_SHARE[Settings.graphics_quality])
	model.free()


func _light_up() -> void:
	for i: int in 16:
		var a: float = TAU * (i + 0.5) / 16.0 + PI * 0.5
		var b: float = a + TAU / 16.0
		var string: Node3D = _hang_garland(Vector3(cos(a) * 20.0, 8.6, sin(a) * 20.0), Vector3(cos(b) * 20.0, 8.6, sin(b) * 20.0))
		_burn(string, false)
		_strings.append(string)
	for i: int in 6:
		var turn: float = TAU * (i + 0.5) / 6.0
		var lamp: OmniLight3D = _lamp(Vector3(cos(turn) * 12.5, 7.2, sin(turn) * 12.5), HOUSE_LIGHT, 21.0)
		lamp.light_color = HOUSE
		lamp.light_energy = 0.0
		_house.append(lamp)
	# what is left alight on the stage, from below
	for x: float in [-4.6, 0.0, 4.6]:
		var foot: OmniLight3D = _lamp(Vector3(x, 1.5, -17.6), 1.3, 9.5)
		foot.light_color = ANGER
	# the evening that comes in by the door
	var evening: OmniLight3D = _lamp(Vector3(0.0, 3.6, 25.2), 1.6, 15.0)
	evening.light_color = Color(0.55, 0.70, 1.0)
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0.0, 15.0, 8.0)
	_spot.light_color = Color(1.0, 0.92, 0.76)
	_spot.light_energy = 0.0
	_spot.light_volumetric_fog_energy = 1.2
	_spot.spot_range = 48.0
	_spot.spot_angle = 11.0
	_spot.spot_angle_attenuation = 0.35
	_spot.spot_attenuation = 0.4
	_spot.shadow_enabled = true
	add_child(_spot)


## A string of lamps with or without light.
func _burn(string: Node3D, on: bool) -> void:
	for node: Node in string.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		for i: int in part.mesh.get_surface_count():
			if part.mesh.surface_get_material(i).resource_name == "glow":
				part.set_surface_override_material(i, _paints[&"glow" if on else &"iron"])


func is_lit() -> bool:
	return _burning == _strings.size()


func king_stands() -> bool:
	return _king.visible


func _process(delta: float) -> void:
	_time += delta
	for i: int in _swings.size():
		_swings[i].rotation.x = 0.16 * sin(_time * 0.95 + i * 2.1)
	if hero == null:
		return
	var here: Vector3 = hero.global_position - global_position
	if show_time < 0.0 and Vector2(here.x, here.z).length() < 7.0:
		show_time = 0.0
	elif show_time >= 0.0:
		show_time += delta
	if last_time >= 0.0:
		last_time += delta
	_play(here)
	_watched = _watched.lerp(here + global_position if show_time > FOUND * 0.6 else THRONE + global_position, 1.0 - exp(-6.0 * delta))
	_crowd_paint.set_shader_parameter(&"watched", _watched)
	for swing: int in 2:
		_look_at_hero(_swings[swing].get_child(-1))
	if is_instance_valid(_gates):
		for doll: Node3D in _gates.get_children():
			_look_at_hero(doll)
	_clap_rest -= delta
	if _is_over and not has_fight():
		_over_time += delta
		if _cue(&"called", _over_time >= PAUSE):
			called.emit()
	if _king.visible:
		var way: Vector3 = here - _king.position
		_king.rotation.y = atan2(way.x, way.z)


## True only the first time that its moment comes.
func _cue(cue: StringName, now: bool) -> bool:
	if not now or _cues.has(cue):
		return false
	_cues[cue] = true
	return true


func _play(here: Vector3) -> void:
	if _cue(&"found", show_time >= 0.0):
		_cry(&"clunk", _spot.global_position, 4.0)
	# the lamps catch in pairs, from the door to the stage
	var due: int = clampi(int((show_time - FOUND) / (LIT - FOUND) * 8.0) * 2, 0, _strings.size())
	while _burning < due:
		_burn(_strings[_burning / 2], true)
		_burn(_strings[-1 - _burning / 2], true)
		_burning += 2
		_cry(&"pop", _strings[_burning / 2 - 1].global_position, -4.0)
	if _cue(&"clap", show_time >= CLAP):
		_cry(&"applause", global_position + Vector3(0.0, 4.0, 0.0), 2.0)
	if _cue(&"lost", show_time >= LOST):
		_cry(&"clunk", _spot.global_position, 2.0)
	if _cue(&"king", show_time >= KING):
		_king.position = KING_AT
		_king_does(_king, &"hello")
		_king.show()
		_organ.stream_paused = false
		_cry(&"clunk", _spot.global_position, 4.0)
		_cry(&"giggle", _king.global_position + Vector3.UP * 2.0, 4.0)
	if _cue(&"reached", show_time >= KING + 1.0 and here.distance_to(KING_AT) < NEAR):
		last_time = 0.0
		_king.hide()
		_organ.stream_paused = true
		_cry(&"hush", THRONE + global_position, 0.0)
	if _cue(&"behind", last_time >= GONE):
		(_paints[&"glow"] as StandardMaterial3D).emission = BLOOD
		(_paints[&"glow"] as StandardMaterial3D).albedo_color = Color(1.0, 0.25, 0.12)
		for lamp: OmniLight3D in _house:
			lamp.light_color = ANGER
		_king.position = BEHIND
		_king_does(_king, &"laugh")
		_king.show()
		_organ.stream_paused = false
		_organ.pitch_scale = 0.72
		_cry(&"giggle", BEHIND + global_position + Vector3.UP * 2.0, 5.0)
	if last_time >= GONE and _king.visible and here.distance_to(BEHIND) < NEAR + 2.0:
		_king.hide()
		_is_over = true
		_organ.stream_paused = true
		_cry(&"giggle", _spot.global_position, 2.0)
	_shine(here)


func _shine(here: Vector3) -> void:
	var dark: bool = last_time >= 0.0 and last_time < GONE
	var house: float = 0.0 if dark else float(_burning) / _strings.size()
	for i: int in _house.size():
		_house[i].light_energy = HOUSE_LIGHT * house * (0.90 + 0.10 * sin(_time * (6.0 + i) + i * 2.0))
	(_paints[&"glow"] as StandardMaterial3D).emission_energy_multiplier = 0.0 if dark else 6.0
	var on: bool = show_time >= 0.05 and not (show_time >= LOST and show_time < KING) and not dark
	var aim: Vector3 = here + Vector3.UP
	# Among the false ones the lamp does not tell who he is.
	if has_fight() and not _foe.is_gone() and _foe.copies.is_empty():
		aim = _foe.global_position - global_position + Vector3.UP * 1.2
	elif has_fight() and _foe.cannon() != null:
		# the lamp finds it, so that the hero does too
		aim = _foe.cannon().global_position - global_position + Vector3.UP
	if _king.visible:
		aim = _king.position + Vector3.UP * 1.4
	# in the fight his mask has to be read
	_spot.light_energy = 0.0 if not on else FIGHT_LIGHT if has_fight() else 13.0
	# straight below it, the usual up would have no side
	_spot.look_at(global_position + aim, Vector3.RIGHT)


# --- the fight ----------------------------------------------------------------

func has_fight() -> bool:
	return is_instance_valid(_foe) and _foe.is_alive()


## The show was seen already: every lamp is lit and the king is not on the stage.
func skip_show() -> void:
	show_time = KING + 2.0
	last_time = GONE + 1.0
	for cue: StringName in [&"found", &"clap", &"lost", &"king", &"reached", &"behind", &"called"]:
		_cues[cue] = true
	_king.hide()
	_is_over = true
	while _burning < _strings.size():
		_burn(_strings[_burning], true)
		_burning += 1


## The one who was only looked at comes down to the ring. The lab made him.
func begin_fight(foe: JesterKing) -> void:
	skip_show()
	_foe = foe
	foe.ring = global_position
	foe.ring_size = RING
	foe.changed_part.connect(_on_changed_part)
	foe.died.connect(_on_king_died)
	_color(HOUSE)
	_organ.stream_paused = false
	_organ.pitch_scale = 1.0
	_shut()


func cheer() -> void:
	if has_fight() and _clap_rest <= 0.0:
		_clap_rest = CLAP_REST
		_cry(&"applause", global_position + Vector3.UP * 4.0, 1.0)


func _on_changed_part() -> void:
	_color(FURY)
	_organ.pitch_scale = 1.22


func _on_king_died(_who: Enemy) -> void:
	_organ.stream_paused = true
	_color(HOUSE)
	_clap_rest = 0.0
	_open_ways()
	_cry(&"applause", global_position + Vector3.UP * 4.0, 3.0)


func _color(light: Color) -> void:
	var bulb: StandardMaterial3D = _paints[&"glow"]
	bulb.emission = HOUSE if light == HOUSE else BLOOD
	bulb.albedo_color = light
	for lamp: OmniLight3D in _house:
		lamp.light_color = light


## Guests come down to close the ways. They only look.
func _shut() -> void:
	_open_ways()
	_gates = Node3D.new()
	add_child(_gates)
	for gate: Vector3 in GATES:
		var side: float = signf(gate.z)
		var count: int = 7 if side > 0.0 else 9
		for i: int in count:
			var x: float = (i - (count - 1) * 0.5) * 1.5
			var doll: Node3D = _doll(Vector3(x, 0.0, gate.z + side * dice.randf_range(0.7, 1.2)), PI if side > 0.0 else 0.0)
			_give_seat(doll)
			doll.reparent(_gates)
	for gate: Vector3 in GATES:
		var wall: StaticBody3D = StaticBody3D.new()
		wall.collision_layer = 1
		wall.collision_mask = 0
		wall.position = gate + Vector3.UP * 4.5
		var touch: CollisionShape3D = CollisionShape3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(20.0, 9.0, 0.5)
		touch.shape = box
		wall.add_child(touch)
		add_child(wall)
		_gates.set_meta(StringName("wall_%d" % GATES.find(gate)), wall)


func _open_ways() -> void:
	if not is_instance_valid(_gates):
		return
	for i: int in GATES.size():
		(_gates.get_meta(StringName("wall_%d" % i)) as Node).queue_free()
	_gates.queue_free()
	_gates = null
