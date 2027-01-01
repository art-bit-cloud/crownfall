class_name Bench
extends Node
## Measures the frame time of the exported game with 12 enemies and 10 beams on screen.
## Usage: Crownfall.exe --disable-vsync -- --bench [--class=ninja] [--quality=0..3] [--graphics=0..3] [--place=court|forest|camp|throne] [--no-effects] [--horde=50] [--mix] [--scars=0..8] [--party] [--no-buffs] [--only=0..3] [--compare] [--compare-rim]. Nothing is saved.

const WARM_UP_FRAMES: int = 240
const FRAMES: int = 1800
## Of a horde, how many die at the same moment and how often, in frames.
const FALLEN: int = 12
const FALL_EVERY: int = 400
## With --party: four heroes, and all of them get every buff again each so many frames.
const BUFFS: Array[BuffData] = [preload("res://data/buffs/guard.tres"), preload("res://data/buffs/might.tres"), preload("res://data/buffs/haste.tres"), preload("res://data/buffs/mend.tres")]
const BUFFS_EVERY: int = 300
## The open court is the place that shows the most.
const PLACE: Vector3 = Vector3(-4.0, 3.05, -44.0)
const PLACES: Dictionary[String, Vector3] = {"court": PLACE, "forest": Vector3(38.0, 0.1, 1.0), "camp": Vector3(0.0, 0.1, 5.0), "throne": Vector3(-38.0, 0.1, 0.0), "cemetery": Vector3(38.0, 3.1, -44.0)}

var arena: Arena

var _place: Vector3 = PLACE
var _times: PackedFloat32Array = []
## Milliseconds of the graphics card, of the drawing in the processor and of the scripts.
var _card_times: PackedFloat32Array = []
var _draw_times: PackedFloat32Array = []
var _script_times: PackedFloat32Array = []
## The light on the edge of the characters goes on and off in the same run.
var _is_comparing_rim: bool = OS.get_cmdline_user_args().has("--compare-rim")
## With --compare the buffs come and go in the same run, so what else the computer does weighs the same on both.
var _is_comparing: bool = OS.get_cmdline_user_args().has("--compare") or _is_comparing_rim
var _with: PackedFloat32Array = []
var _without: PackedFloat32Array = []
var _frame: int = 0
## The three races of the hunt in place of only Ossadas.
var _is_mixed: bool = false
var _horde: int = 0
## Places of broken ground that stay around the hero. Below zero: only what he breaks.
var _scars: int = -1
var _most_limp: int = 0
var _party: Array[Player] = []
## The number of the only buff to give, to know what each one costs.
var _only: int = -1


static func is_wanted() -> bool:
	return OS.get_cmdline_user_args().has("--bench")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Session.is_saving = false
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--class="):
			Session.choose(Session.find_class(word.get_slice("=", 1)))
			arena.player.become(Session.hero)
		elif word.begins_with("--quality="):
			Settings.effects_quality = clampi(int(word.get_slice("=", 1)), 0, 3)
		elif word.begins_with("--graphics="):
			Settings.graphics_quality = clampi(int(word.get_slice("=", 1)), 0, 3)
			Settings.graphics_changed.emit()
		elif word.begins_with("--place="):
			_place = PLACES.get(word.get_slice("=", 1), PLACE)
		elif word.begins_with("--horde="):
			_horde = int(word.get_slice("=", 1))
		elif word == "--mix":
			_is_mixed = true
		elif word.begins_with("--scars="):
			_scars = int(word.get_slice("=", 1))
			arena.effects.scars.works = _scars > 0
		elif word.begins_with("--only="):
			_only = int(word.get_slice("=", 1))
		elif word == "--party":
			_call_party.call_deferred()
		elif word == "--no-effects":
			Settings.shows_effects = false
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	arena.spawns_waves = false
	arena.player.global_position = _place
	arena.player.reset_physics_interpolation()
	for i: int in 10:
		var where: Vector3 = Vector3(cos(i * 0.628), 0.0, sin(i * 0.628)) * 6.0 + _place
		arena.drop(Pickup.Kind.ITEM, where, 0, ItemInstance.new(Session.CATALOG.find(&"chest_eagle"), 1 + i % 3, 1))


## More enemies than the arena ever has, of the four common kinds. Some of them die together from time to time.
func _keep_horde() -> void:
	for i: int in _horde - arena.alive_enemies():
		var enemy: Enemy = ImpactLab.KINDS[i % 4].instantiate()
		enemy.setup(arena.player, arena.director, arena.effects, 1.0, 1.0)
		enemy.position = arena.to_local(_place + Vector3(randf_range(-9.0, 9.0), 0.0, randf_range(-9.0, 9.0)))
		enemy.died.connect(arena._on_enemy_died)
		arena.add_child(enemy)
	if _frame % FALL_EVERY == FALL_EVERY - 1:
		var attack: AttackData = load("res://data/attacks/spin.tres")
		for enemy: Node in get_tree().get_nodes_in_group(&"enemies").slice(0, FALLEN):
			var way: Vector3 = ((enemy as Enemy).global_position - _place).normalized()
			(enemy as Enemy).hurtbox.take(Hit.new(1000000, way, attack.knockback).strike_from(attack, _place))


func _call_party() -> void:
	_party = [arena.player]
	for i: int in 3:
		var ally: AllyHero = AllyHero.make(Session.CLASSES[[5, 3, 4][i]], arena.player, arena.effects)
		ally.position = _place + Vector3(cos(i * 2.1), 0.0, sin(i * 2.1)) * 2.5
		arena.add_child(ally)
		_party.append(ally)


## Everybody runs from side to side, and each buff comes from another hero.
func _move_party() -> void:
	Input.action_press(&"move_left" if _frame % 120 < 60 else &"move_right")
	Input.action_release(&"move_right" if _frame % 120 < 60 else &"move_left")
	for one: Player in _party:
		one.health.heal(1000)
	if _is_comparing:
		if _frame % FALL_EVERY == 0:
			for one: Player in _party:
				one.status.clear()
		if _frame % (FALL_EVERY * 2) == 0:
			_give_buffs()
	elif _frame % BUFFS_EVERY == 20 and not OS.get_cmdline_user_args().has("--no-buffs"):
		_give_buffs()


func _give_buffs() -> void:
	for one: Player in _party:
		one.status.clear()
		one.health.health = one.health.max_health / 2
	for i: int in BUFFS.size():
		if _only < 0 or _only == i:
			_party[i].status.share(BUFFS[i])


func _process(delta: float) -> void:
	get_tree().paused = false
	if not _party.is_empty():
		_move_party()
	arena.player.health.heal(1000)
	_most_limp = maxi(_most_limp, RagdollManager.count())
	if _horde > 0:
		_keep_horde()
	while _horde == 0 and arena.alive_enemies() < Arena.MAX_ACTIVE:
		var scene: PackedScene = [Arena.THIEF, Arena.ZOMBIE, Arena.MINOTAUR][arena.alive_enemies() % 3] if _is_mixed else Arena.THIEF
		arena.spawn_enemy(_place + Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0)), scene)
	if _frame % 240 == 30:
		Input.action_press(&"attack")
	elif _frame % 240 == 200:
		Input.action_release(&"attack")
	if _frame % 240 == 0:
		Input.action_press(&"spin")
	elif _frame % 240 == 5:
		Input.action_release(&"spin")
	if _frame < _scars * 5 and _frame % 5 == 0:
		arena.effects.scars.break_at(_place + Vector3(cos(_frame * 0.157), 0.0, sin(_frame * 0.157)) * 6.0, 2.9)
	if _is_comparing_rim:
		var is_on: bool = _frame % (FALL_EVERY * 2) < FALL_EVERY
		RenderingServer.global_shader_parameter_set(&"rim_light", ProjectSettings.get_setting("shader_globals/rim_light")["value"] if is_on else Vector3.ZERO)
	_frame += 1
	if _frame <= WARM_UP_FRAMES:
		return
	_times.append(delta * 1000.0)
	# The first frames of each half still have the end of the other.
	if _is_comparing and _frame % FALL_EVERY > 40:
		if _frame % (FALL_EVERY * 2) < FALL_EVERY:
			_with.append(delta * 1000.0)
		else:
			_without.append(delta * 1000.0)
	var view: RID = get_viewport().get_viewport_rid()
	_card_times.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	_draw_times.append(RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu())
	_script_times.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	if delta > 0.022:
		print("BENCH slow frame %d: %.1f ms, %d limp bodies, %d enemies, %d pipelines" % [_frame, delta * 1000.0, RagdollManager.count(), arena.alive_enemies(),
				Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)])
	if _times.size() < (FRAMES if not _is_comparing else FALL_EVERY * 8):
		return
	if _is_comparing:
		_with.sort()
		_without.sort()
		print("BENCH with: median %.2f, p95 %.2f. Without: median %.2f, p95 %.2f" % [_with[_with.size() / 2], _with[_with.size() * 95 / 100], _without[_without.size() / 2], _without[_without.size() * 95 / 100]])
	_times.sort()
	for part: Array in [["card", _card_times], ["drawing", _draw_times], ["scripts", _script_times]]:
		var sorted: PackedFloat32Array = part[1]
		sorted.sort()
		print("BENCH part %s: median %.2f, p95 %.2f" % [part[0], sorted[sorted.size() / 2], sorted[sorted.size() * 95 / 100]])
	print("BENCH horde %d, at most %d limp bodies at once, %d corpses now" % [_horde, _most_limp, RagdollManager.corpses()])
	print("BENCH %s at %s, graphics %d, effects quality %d, effects %s, %s, %s: median %.2f ms, p95 %.2f ms, worst %.2f ms, %d draw calls, %d thousand triangles, %d MB of video memory" % [
			Session.hero.id, PLACES.find_key(_place), Settings.graphics_quality, Settings.effects_quality, Settings.shows_effects, RenderingServer.get_video_adapter_name(), get_viewport().get_visible_rect().size, _times[_times.size() / 2], _times[_times.size() * 95 / 100], _times[-1],
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])
	get_tree().quit()
