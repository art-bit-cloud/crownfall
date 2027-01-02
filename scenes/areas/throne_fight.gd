class_name ThroneFight
extends Node3D
## What happens in the court of the first king: he waits seated, rises when the hero comes near, and when he falls the door behind the
## throne opens, down to the dungeon and from there to the light of the Captive Sky. A fall costs only the way from the gate.

signal king_fell
## The hero went through the breach at the end of the dungeon.
signal passed

enum Part { WAIT, SCENE, FIGHT, FALLEN, OPEN }

const KING: PackedScene = preload("res://scenes/enemies/first_king.tscn")
## Beside the king of the hunts: the hero has only just begun.
const HEALTH: float = 0.30
const HARM: float = 0.68
const MINIONS: int = 3
## The line of the court, south of the throne, where the king notices who comes.
const NOTICE: float = 11.0
const FALL_SECONDS: float = 2.6
## In a rematch he is as strong as the kings who came after him, and the way back stands at the side of the court.
const REMATCH_HEALTH: float = 0.5
const REMATCH_HARM: float = 0.8
const GATE: Vector3 = Vector3(12.5, 0.0, 10.5)
const DOOR_WAIT: float = 3.4
const DOOR_HIGH: float = 4.6
const DOOR_SECONDS: float = 3.2
## Where his feet would be if he stood where he sits, and his way to the floor.
const SEAT: Vector3 = Vector3(3.0, 1.52, -3.55)
const WAY: Array[Vector3] = [Vector3(3.0, 1.93, -2.55), Vector3(3.0, 1.62, -2.0), Vector3(3.0, 1.2, -1.2), Vector3(3.0, 0.62, -0.4), Vector3(3.0, 0.62, 0.5), Vector3(3.0, 0.02, 1.9), Vector3(3.0, 0.02, 3.2)]
## The mist that closes the stairs while they fight.
const MIST: Material = preload("res://assets/map/materials/mist.tres")
const YARD: AABB = AABB(Vector3(-20.0, -1.0, -5.0), Vector3(36.0, 4.0, 18.0))
const VIOLET: Color = Color(0.50, 0.36, 1.0)

var part: Part = Part.WAIT
var is_rematch: bool = false
var is_at_gate: bool = false
var gate: Passage
var king: FirstKing
var scene: KingScene

var _court: ThroneCourt
var _player: Player
var _arena: Arena
var _hud: Hud
var _rig: CameraRig
var _bars: StoryBars
var _music: Music
var _door: Node3D
var _door_shape: CollisionShape3D
var _curtain: StaticBody3D
var _leak: OmniLight3D = OmniLight3D.new()
var _fall_left: float = 0.0
var _wait: float = 0.0
var _is_over: bool = false
var _is_telling: bool = false


func begin(court: ThroneCourt, player: Player, arena: Arena, hud: Hud, rig: CameraRig, bars: StoryBars, music: Music, has_fallen: bool) -> void:
	_court = court
	_player = player
	_arena = arena
	_hud = hud
	_rig = rig
	_bars = bars
	_music = music
	global_transform = court.global_transform
	_make_door()
	if has_fallen:
		part = Part.OPEN
		_lift_door(0.0)
	else:
		_make_curtain()
		if is_rematch:
			_make_gate()
		_call_king()


func _make_door() -> void:
	_door = Node3D.new()
	add_child(_door)
	_door.position = ThroneCourt.DOOR
	var leaf: MeshInstance3D = MeshInstance3D.new()
	leaf.mesh = load("res://assets/map/meshes/gate_door.res")
	leaf.position = Vector3(0.0, 0.0, 0.45)
	leaf.scale = Vector3(1.12, 1.0, 1.0)
	_door.add_child(leaf)
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1 | CameraRig.CAMERA_LAYER
	body.collision_mask = 0
	_door_shape = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(4.4, 6.0, 0.7)
	_door_shape.shape = box
	body.add_child(_door_shape)
	add_child(body)
	body.position = ThroneCourt.DOOR + Vector3.UP * 3.0
	_leak.light_color = VIOLET
	_leak.light_energy = 0.0
	_leak.omni_range = 9.0
	_leak.position = ThroneCourt.DOOR + Vector3(0.0, 1.8, 1.2)
	add_child(_leak)


func _make_gate() -> void:
	gate = Passage.new()
	gate.position = GATE
	gate.rotation.y = atan2(3.0 - GATE.x, 3.0 - GATE.z)
	add_child(gate)


func _watch_gate(at: Vector3) -> void:
	gate.visible = part == Part.WAIT or part == Part.FALLEN
	gate.process_mode = Node.PROCESS_MODE_INHERIT if gate.visible else Node.PROCESS_MODE_DISABLED
	var is_near: bool = gate.visible and Vector2(at.x - GATE.x, at.z - GATE.z).length() < Passage.REACH
	if is_near != is_at_gate:
		is_at_gate = is_near
		_hud.show_near(&"THRONES_BACK" if is_at_gate else &"", true)


func _exit_tree() -> void:
	Grade.lean(&"dungeon", 0.0)
	if is_at_gate:
		_hud.show_near(&"", false)


func _make_curtain() -> void:
	_curtain = StaticBody3D.new()
	_curtain.collision_mask = 0
	_curtain.position = Vector3(3.0, 0.0, -8.0)
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(14.0, 12.0, 0.5)
	shape.shape = box
	_curtain.add_child(shape)
	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(13.0, 4.2)
	quad.orientation = PlaneMesh.FACE_Z
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.mesh = quad
	sheet.position = Vector3(0.0, 1.9, 0.3)
	sheet.material_override = MIST.duplicate()
	(sheet.material_override as ShaderMaterial).set_shader_parameter(&"strength", 0.8)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_curtain.add_child(sheet)
	add_child(_curtain)


func _call_king() -> void:
	var health: float = HEALTH
	var harm: float = HARM
	if is_rematch:
		# as the Bispo de Cera: only the Danger and the world make him stronger, not the stretch of the hunt
		var wave: int = _arena.wave
		var danger: int = Arena.wave_danger(wave)
		health = WorldLevel.health() * REMATCH_HEALTH * Formulas.danger_health(danger) / Arena.wave_health(wave)
		harm = WorldLevel.harm() * REMATCH_HARM * Formulas.danger_damage(danger) / Arena.wave_damage(wave)
	king = _arena.spawn_enemy(_arena.to_local(_court.to_global(SEAT)), KING, health, harm) as FirstKing
	var way: PackedVector3Array = []
	for point: Vector3 in WAY:
		way.append(_court.to_global(point))
	king.sit(_court.to_global(SEAT), Vector3.BACK, way)
	king.called_help.connect(_call_minions)


func _physics_process(delta: float) -> void:
	if _player == null or _is_over:
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0:
			_stand_up()
		return
	var at: Vector3 = _court.to_local(_player.global_position)
	if gate != null:
		_watch_gate(at)
	match part:
		Part.WAIT:
			if at.z < NOTICE and at.y < 2.0:
				_notice()
		Part.SCENE:
			if scene == null and king.is_ready():
				_fight()
		Part.FIGHT:
			if not is_instance_valid(king) or not king.is_alive():
				_win()
		Part.FALLEN:
			_wait -= delta
			if _wait <= 0.0 and not is_rematch:
				_open()
		Part.OPEN:
			Grade.lean(&"dungeon", 1.0 if at.z < ThroneCourt.DOOR.z else 0.0)
			if _is_telling and at.z < ThroneCourt.DOOR.z:
				_is_telling = false
				_hud.show_lesson(&"", [] as Array[Array], &"", false)
				_hud.say_place(&"PLACE_DUNGEON")
			if at.z < ThroneCourt.END and at.y < 3.0:
				_is_over = true
				passed.emit()


## The first time it is a scene. After a fall he only gets up.
func _notice() -> void:
	part = Part.SCENE
	if is_rematch or Session.campaign.has_seen(&"throne"):
		king.rise()
		return
	scene = KingScene.new()
	scene.setup(_court, king, _player, _rig, _bars)
	add_child(scene)
	_hud.hide()
	_player.visual.rotation.y = ViewMath.facing_yaw(Vector3.FORWARD)
	_rig.look_to(Vector3.FORWARD, Main.SQUARE_PITCH)
	scene.ended.connect(_on_scene_ended)
	scene.play()


func _on_scene_ended() -> void:
	Session.campaign.see(&"throne")
	if not _player.is_armed:
		_player.draw_weapon()
	_hud.show()
	scene.queue_free()
	scene = null


func _fight() -> void:
	part = Part.FIGHT
	king.begin_fight()
	_music.play(&"music_boss")
	_arena.boss_came.emit(king)


func _call_minions() -> void:
	for i: int in MINIONS:
		var where: Vector3 = _court.to_local(king.global_position) + Vector3(4.0, 0.0, 0.0).rotated(Vector3.UP, TAU * i / MINIONS)
		where = where.clamp(YARD.position, YARD.end)
		# nobody rises inside the throne
		if Vector2(where.x - 3.0, where.z + 2.6).length() < 6.0:
			where.z = 4.5
		where.y = 0.05
		var minion: Enemy = _arena.spawn_enemy(_arena.to_local(_court.to_global(where)))
		if minion != null:
			minion.is_minion = true
			minion.seat = TAU * i / MINIONS


func _win() -> void:
	part = Part.FALLEN
	_wait = DOOR_WAIT
	for enemy: Node in get_tree().get_nodes_in_group(&"enemies"):
		if enemy != king:
			# whom he called goes away with him
			_arena.effects.unearth((enemy as Node3D).global_position, 0.7)
			enemy.remove_from_group(&"enemies")
			enemy.queue_free()
	_music.win()
	king_fell.emit()


func _open() -> void:
	part = Part.OPEN
	_arena.effects.play_at(&"gate_open", _court.to_global(ThroneCourt.DOOR))
	_arena.effects.quake(_player.global_position, 2.0)
	_lift_door(DOOR_SECONDS)
	_is_telling = true
	_hud.show_lesson(&"", [["", &"LESSON_PASSAGE", false]] as Array[Array], &"", true)
	if _curtain != null:
		_curtain.queue_free()
		_curtain = null


func _lift_door(seconds: float) -> void:
	_door_shape.set_deferred(&"disabled", true)
	if seconds <= 0.0:
		_door.position.y = ThroneCourt.DOOR.y + DOOR_HIGH
		_door.hide()
		_leak.light_energy = 2.4
		return
	var lift: Tween = create_tween()
	lift.tween_property(_door, ^"position:y", ThroneCourt.DOOR.y + DOOR_HIGH, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	lift.parallel().tween_property(_leak, ^"light_energy", 2.4, seconds)
	lift.tween_callback(_door.hide)


func _stand_up() -> void:
	_arena.clear_enemies()
	_arena.collect_all()
	_player.respawn(_court.spawn_point() if part != Part.OPEN else _court.to_global(ThroneCourt.DUNGEON_BORN))
	_player.visual.rotation.y = ViewMath.facing_yaw(Vector3.FORWARD)
	_rig.look_to_open(Vector3.FORWARD, Main.SQUARE_PITCH)
	if part == Part.OPEN or part == Part.FALLEN:
		return
	part = Part.WAIT
	_hud.set_calm(false, false)
	_music.play(&"music_camp")
	_call_king()
