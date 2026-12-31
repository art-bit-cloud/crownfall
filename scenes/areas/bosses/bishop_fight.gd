class_name BishopFight
extends Node3D
## The Bispo de Cera on his terrace, at the end of his quests. The gate behind the hero leads back to the Sky Lobby whenever nobody fights.
## A fall costs only the fight, as with the first king. When he melts, his part of the crown is won.

signal bishop_fell

enum Part { WAIT, FIGHT, FALLEN }

const BISHOP: PackedScene = preload("res://scenes/enemies/bosses/wax_bishop.tscn")
const DATA: EnemyData = preload("res://data/enemies/wax_bishop.tres")
const DROPS: DropTable = preload("res://data/loot/boss.tres")
const AWAY: Vector3 = Vector3(-1600.0, 0.0, 1600.0)
const HERO: Vector3 = Vector3(0.0, 0.05, 10.0)
const SEAT: Vector3 = Vector3(0.0, 0.05, -4.5)
## To one side of the hero: right behind him the camera would look from inside it.
const GATE: Vector3 = Vector3(8.6, 0.0, 11.8)
## The camera nearer the floor than in the kingdom: here there is a horizon to see.
const VIEW: float = -18.0
const LENS: float = 9.0
## The damage of his heaviest blow (bishop_slam.tres). The others keep their size beside it.
const HEAVIEST: float = 190.0
const FALL_SECONDS: float = 2.6
const COINS: int = 12
const GOLD: int = 25

var part: Part = Part.WAIT
var bishop: WaxBishop
var bishop_level: int = 0
var valley: WaxValley = WaxValley.new()
var is_at_gate: bool = false
var gate: Passage = Passage.new()

var _player: Player
var _arena: Arena
var _hud: Hud
var _rig: CameraRig
var _music: Music
var _fall_left: float = 0.0
var _old_view: float
var _old_lens: float


func begin(player: Player, arena: Arena, hud: Hud, rig: CameraRig, music: Music) -> void:
	_player = player
	_arena = arena
	_hud = hud
	_rig = rig
	_music = music
	position = AWAY
	# the ground is painted from the middle of the terrace, so it has to know its place before it is built
	add_child(valley)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 45.0
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	add_child(key)
	add_child(rim)
	valley.lights(key, rim)
	gate.position = GATE
	gate.rotation.y = atan2(-GATE.x, -GATE.z)
	add_child(gate)
	arena.effects.surface_at = func(_where: Vector3) -> StringName: return &"stone"
	player.visual.stepped.connect(_on_stepped)
	_old_view = rig.lock_pitch
	_old_lens = rig.lens_up
	rig.lock_pitch = VIEW
	rig.lens_up = LENS
	_call_bishop()


func _exit_tree() -> void:
	if _player == null:
		return
	_rig.lock_pitch = _old_view
	_rig.lens_up = _old_lens
	if _player.visual.stepped.is_connected(_on_stepped):
		_player.visual.stepped.disconnect(_on_stepped)
	if is_at_gate:
		_hud.show_near(&"", false)


func air() -> Environment:
	var made: Environment = valley.air()
	made.volumetric_fog_enabled = Settings.graphics_quality > 0
	return made


func hero_place() -> Vector3:
	return to_global(HERO)


func _call_bishop() -> void:
	# only the level makes him stronger, not the stretch of the hunt
	bishop_level = Session.quest.enemy_level()
	bishop = _arena.spawn_enemy(_arena.to_local(to_global(SEAT)), BISHOP, Formulas.boss_health(bishop_level) / DATA.max_health / Arena.wave_health(_arena.wave),
			Formulas.boss_harm(bishop_level) / HEAVIEST / Arena.wave_damage(_arena.wave), true, bishop_level) as WaxBishop
	bishop.visual.rotation.y = PI


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	if _player.is_dead():
		_fall_left = FALL_SECONDS if _fall_left <= 0.0 else _fall_left - delta
		if _fall_left <= 0.0:
			_stand_up()
		return
	# it closes while they fight
	gate.visible = part != Part.FIGHT
	gate.process_mode = Node.PROCESS_MODE_INHERIT if gate.visible else Node.PROCESS_MODE_DISABLED
	match part:
		Part.WAIT:
			if is_instance_valid(bishop) and bishop.is_awake:
				part = Part.FIGHT
				_music.play(&"music_boss")
				_hud.show_boss(bishop, &"BOSS_BISHOP")
		Part.FIGHT:
			if not is_instance_valid(bishop) or not bishop.is_alive():
				_win()
	var at: Vector3 = to_local(_player.global_position)
	var is_near: bool = part != Part.FIGHT and Vector2(at.x - GATE.x, at.z - GATE.z).length() < Passage.REACH
	if is_near != is_at_gate:
		is_at_gate = is_near
		_hud.show_near(&"WORLD_GATE" if is_at_gate else &"", true)


func _win() -> void:
	part = Part.FALLEN
	_music.win()
	var where: Vector3 = to_global(Vector3(0.0, 0.05, 2.0))
	for i: int in COINS:
		_arena.drop(Pickup.Kind.GOLD, where + Vector3(1.8, 0.0, 0.0).rotated(Vector3.UP, TAU * i / COINS), Session.quest.more_gold(GOLD))
	# as every boss: a piece of a set, and now and then a weapon or an amulet
	for item: ItemInstance in Session.roll_drops(DROPS, bishop_level):
		_arena.drop(Pickup.Kind.ITEM, where, 0, item)
	bishop_fell.emit()


func _stand_up() -> void:
	_arena.clear_enemies()
	_arena.collect_all()
	_player.respawn(hero_place())
	_player.set_armed(true)
	_player.visual.rotation.y = ViewMath.facing_yaw(Vector3.FORWARD)
	_rig.look_to(Vector3.FORWARD, VIEW)
	if part == Part.FALLEN:
		return
	part = Part.WAIT
	_hud.set_calm(false, false)
	_music.play(&"music_camp")
	_call_bishop()


func _on_stepped(is_running: bool) -> void:
	_arena.effects.play_at(&"footstep_stone", _player.global_position, 1.0 if is_running else 0.92)
