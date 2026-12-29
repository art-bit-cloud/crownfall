extends TestCase
## Vharog in his own arena: the numbers of each blow, the poison, the change, the end and the feet.

const BLOWS: Dictionary[String, Array] = {
	"thrust": [32, 6, 30], "lunge": [53, 16, 46], "parry": [25, 10, 42], "riposte": [18, 4, 26], "seed": [44, 1, 37],
	"leap": [84, 7, 70], "lash": [43, 10, 53], "spew": [64, 60, 61], "wrath": [57, 8, 64], "tide": [96, 1, 76],
}
const KING_BLOWS: Array[String] = ["leap", "lash", "spew", "wrath", "tide"]

var _lab: VharogLab
var _boss: Vharog
var _hero: Player
var _took: Array[int] = []


func _open(king: bool = false) -> void:
	seed(11)
	Session.reset()
	Settings.using_controller = false
	_lab = (load("res://scenes/lab/vharog_lab.tscn") as PackedScene).instantiate()
	tree.root.add_child(_lab)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_hero = _lab.player
	_hero.has_controls = false
	_hero.health.setup(1000000)
	_took.clear()
	_hero.hurtbox.hit_taken.connect(func(hit: Hit) -> void: _took.append(hit.damage))
	_begin(king)
	await wait_ticks(4)


func _begin(king: bool) -> void:
	_boss = _lab.boss
	_boss.is_awake = true
	_boss.rests = 1000000
	if king:
		_boss._become_king()
		_boss._loop("idle", 0.0)


func _close() -> void:
	HitStop.clear()
	Engine.time_scale = 1.0
	_lab.free()
	await tree.process_frame


func _face(boss: Vector3, hero: Vector3) -> void:
	_boss.global_position = boss
	_hero.global_position = hero
	_hero.velocity = Vector3.ZERO
	var way: Vector3 = hero - boss
	_boss.visual.rotation.y = atan2(-way.x, -way.z)
	_boss.limbs.forget()
	# The short safety of who has just stood up is not what is measured here.
	_hero.hurtbox.invulnerable = false
	_hero._hurt_safe = 0
	await wait_ticks(2)


func _strike(blow: String) -> AttackData:
	var attack: AttackData = load("res://data/attacks/vharog_%s.tres" % blow)
	_boss._strike_with(attack)
	_boss.rests = 1000000
	return attack


func _finish(limit: int = 420) -> void:
	for i: int in limit:
		if _boss.state == Enemy.State.CHASE and _boss.act == Vharog.Act.NONE:
			return
		await wait_ticks(1)


func test_the_numbers_of_the_blows_are_the_ones_of_the_brief() -> void:
	for blow: String in BLOWS:
		var attack: AttackData = load("res://data/attacks/vharog_%s.tres" % blow)
		check([attack.startup_ticks, attack.active_ticks, attack.recovery_ticks] == BLOWS[blow] , "%s has its ticks" % blow)
		var clip: Dictionary = VharogClips.ALL[&"king" if blow in KING_BLOWS else &"noble"][blow]
		check(absi(int(clip["ticks"]) - attack.total_ticks()) <= 2, "%s: the clip is as long as the blow (%d, %d)" % [blow, clip["ticks"], attack.total_ticks()])
		check(absi(int(clip["contact"]) - attack.startup_ticks - 1) <= 2, "%s: contact within 2 ticks" % blow)


func test_each_blow_hurts_inside_of_its_mark_and_not_outside() -> void:
	await _open()
	# blow, inside, outside; from him, he looks to -Z.
	var cases: Array[Array] = [
		["thrust", Vector3(0.0, 0.0, -3.0), Vector3(1.9, 0.0, -2.6)], ["riposte", Vector3(0.0, 0.0, -2.0), Vector3(0.0, 0.0, 2.0)],
		["lunge", Vector3(0.0, 0.0, -5.0), Vector3(1.6, 0.0, -4.0)], ["leap", Vector3(0.0, 0.0, -5.0), Vector3(0.0, 0.0, 3.6)],
		["lash", Vector3(0.0, 0.0, -4.5), Vector3(1.3, 0.0, -4.0)], ["wrath", Vector3(0.6, 0.0, -2.6), Vector3(0.0, 0.0, 1.6)],
		["spew", Vector3(0.0, 0.0, -3.5), Vector3(2.6, 0.0, -1.6)],
	]
	for case: Array in cases:
		var king: bool = case[0] in KING_BLOWS
		for inside: bool in [true, false]:
			_lab.restart()
			_begin(king)
			var here: Vector3 = Vector3(0.0, 0.05, 1.0)
			var spot: Vector3 = here + case[1 if inside else 2]
			await _face(here, here + Vector3(0.0, 0.0, -5.0 if case[0] == "leap" else -3.0))
			_took.clear()
			var attack: AttackData = _strike(case[0])
			await wait_ticks(floori(attack.startup_ticks * attack.aim_share) + 1)
			_hero.global_position = spot
			_hero.velocity = Vector3.ZERO
			var first: int = -1
			for i: int in attack.total_ticks():
				if not _took.is_empty() and first < 0:
					first = _boss._state_ticks
				await wait_ticks(1)
				if _boss.state != Enemy.State.ATTACK:
					break
			if inside:
				check(not _took.is_empty(), "%s hurts who stays in the mark" % case[0])
				check(case[0] in ["lunge", "lash"] or absi(first - attack.startup_ticks - 1) <= 2, "%s hurts at its first tick (%d)" % [case[0], first])
				check(_took.size() == 1 or case[0] == "spew", "%s hurts once (%d)" % [case[0], _took.size()])
			else:
				check(_took.is_empty(), "%s spares who left the mark" % case[0])
	await _close()


func test_parry_stops_only_the_front_and_answers() -> void:
	await _open()
	await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 2.0))
	var before: int = _boss.health.health
	_strike("parry")
	await wait_ticks(10)
	check(_boss.hurtbox.take(Hit.new(100, Vector3(0.0, 0.0, -1.0), 1.0)), "before the window the blow lands")
	await wait_ticks(20)
	check(not _boss.hurtbox.take(Hit.new(100, Vector3(0.0, 0.0, -1.0), 1.0)), "the front is guarded")
	check(_boss.health.health == before - 100, "a guarded blow takes nothing")
	HitStop.clear()
	await wait_ticks(3)
	check(_boss._attack.animation == &"riposte", "answers with the handle")
	await wait_ticks(4)
	check(_took.is_empty(), "the answer warns first")
	await _finish()
	check(_took.size() == 1, "the answer hits once")
	_boss.visual.rotation.y = PI
	_strike("parry")
	await wait_ticks(30)
	check(_boss.hurtbox.take(Hit.new(100, Vector3(1.0, 0.0, 0.0), 1.0)), "the flank is open")
	await _close()


func test_poison_is_counted_by_pulse_and_never_more_than_two_pools() -> void:
	await _open()
	await _face(Vector3(0.0, 0.05, -8.0), Vector3(0.0, 0.05, 4.0))
	var here: Vector3 = _hero.global_position
	for i: int in 4:
		_boss.stage.pool(here + Vector3(0.2 * i, 0.0, 0.0), 1.4, 300, 20)
	await wait_ticks(2)
	check(_boss.stage.dangers() == 2, "two pools at most")
	var before: int = _hero.health.health
	await wait_ticks(150)
	var lost: int = before - _hero.health.health
	check(lost >= 60 and lost <= 120 and lost % 20 == 0, "one dose for each pulse, in two pools too (%d)" % lost)
	_hero.global_position = here + Vector3(5.0, 0.0, 0.0)
	await wait_ticks(3)
	before = _hero.health.health
	await wait_ticks(70)
	check(_hero.health.health == before, "outside nothing hurts")
	await wait_ticks(120)
	check(_boss.stage.dangers() == 0, "the pools end by themselves")
	await _close()


func test_seed_flies_and_leaves_a_pool() -> void:
	await _open()
	await _face(Vector3(0.0, 0.05, -4.0), Vector3(0.0, 0.05, 2.0))
	_strike("seed")
	await wait_ticks(60)
	_hero.global_position = Vector3(5.0, 0.05, 2.0)
	await wait_ticks(80)
	check(_took.is_empty(), "who leaves is not hit")
	check(tree.get_nodes_in_group(VharogZone.GROUP).size() == 1, "a pool where it fell")
	await _close()


func test_tongue_brings_to_the_belly_and_not_through_walls() -> void:
	await _open(true)
	await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 4.6))
	_strike("lash")
	var nearest: float = 100.0
	for i: int in 110:
		await wait_ticks(1)
		nearest = minf(nearest, _hero.global_position.distance_to(_boss.global_position))
	check(_took.size() == 1, "one bite")
	check(nearest < 2.4 and nearest > 1.3, "stops at the edge of the body (%.2f)" % nearest)
	check(_boss._tongue.out == 0.0 and _boss._caught == null, "lets go")
	_took.clear()
	await _finish()
	await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 4.6))
	var wall: StaticBody3D = _lab._box(Vector3(5.0, 3.0, 0.4), Vector3(0.0, 1.5, 2.6), Vector3.ZERO, null)
	await wait_ticks(2)
	_strike("lash")
	await wait_ticks(100)
	check(_took.is_empty(), "a wall saves")
	wall.queue_free()
	# Interrupted in the middle: whoever was caught is free.
	await _finish()
	await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 5.4))
	_strike("lash")
	for i: int in 60:
		await wait_ticks(1)
		if _boss._caught != null:
			break
	check(_boss._caught != null, "caught")
	_boss.stun(100)
	await wait_ticks(12)
	check(_boss._caught == null and _boss._tongue.out == 0.0, "the interruption lets go")
	await _close()


func test_change_keeps_the_fight_and_cleans_the_floor() -> void:
	await _open()
	await _face(Vector3(2.0, 0.05, -1.0), Vector3(0.0, 0.05, 3.0))
	_boss.stage.pool(_hero.global_position, 1.4, 300, 20)
	_strike("thrust")
	await wait_ticks(20)
	_hero.locked = _boss
	var place: Vector3 = _boss.global_position
	var turned: float = _boss.visual.rotation.y
	_boss.health.damage(_boss.health.health - _boss.health.max_health / 2)
	var life: int = _boss.health.health
	var changes: Array[int] = [0]
	_boss.changed_body.connect(func() -> void: changes[0] += 1)
	await wait_ticks(4)
	check(_boss.state == Enemy.State.ROAR and _boss.stage.dangers() == 0, "the blow and the poison end")
	_took.clear()
	var lost: int = _hero.health.health
	await wait_ticks(88)
	check(not _boss.is_king, "still the noble under the light")
	await wait_ticks(4)
	check(_boss.is_king and _boss._king_visual.visible and not _boss._noble_visual.visible, "one body at a time")
	check(_boss.global_position.distance_to(place) < 0.12, "same place (%.3f)" % _boss.global_position.distance_to(place))
	check(absf(angle_difference(_boss.visual.rotation.y, turned)) < 0.35, "same side")
	check(_boss.health.health == life, "no health comes back")
	check(_hero.locked == _boss and _boss.has_node(^"HealthComponent"), "the aim stays")
	await wait_ticks(118)
	check(_boss.state == Enemy.State.ROAR, "stands a moment before he fights")
	check(_took.is_empty() and _hero.health.health == lost, "the change hurts nobody")
	await wait_ticks(20)
	check(_boss.state != Enemy.State.ROAR and changes[0] == 1, "the fight goes on, once changed")
	_boss.health.damage(1000)
	await wait_ticks(5)
	check(_boss.state != Enemy.State.ROAR, "never again")
	await _close()


func test_change_next_to_a_wall_does_not_leave_him_inside() -> void:
	await _open()
	var wall: StaticBody3D = _lab._box(Vector3(6.0, 3.0, 0.6), Vector3(0.0, 1.5, -5.0), Vector3.ZERO, null)
	await _face(Vector3(0.0, 0.05, -4.2), Vector3(0.0, 0.05, 0.0))
	_lab.bring_to(0.5)
	await wait_ticks(110)
	check(_boss.is_king and _boss.global_position.z - Vharog.KING_RADIUS >= -4.72, "out of the wall (%.2f)" % _boss.global_position.z)
	wall.queue_free()
	await _close()


func test_death_has_priority_and_gives_one_prize() -> void:
	for moment: int in [0, 60, 130]:
		await _open()
		await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 3.0))
		_boss.stage.pool(Vector3(3.0, 0.0, 0.0), 1.4, 300, 20)
		if moment > 0:
			_lab.bring_to(0.5)
			await wait_ticks(moment)
		_boss.hurtbox.take(Hit.new(1000000, Vector3.BACK, 1.0))
		_boss.hurtbox.take(Hit.new(1000000, Vector3.BACK, 1.0))
		_boss.health.damage(100000)
		await wait_ticks(60)
		check(_boss.state == Enemy.State.DEAD, "dead at %d" % moment)
		check(_boss.is_king == (moment > 93), "dies in the body that he had at %d" % moment)
		check(_lab.prizes == 1, "one prize at %d (%d)" % [moment, _lab.prizes])
		check(_boss.stage.dangers() == 0, "no poison is left")
		await _close()


func test_tide_comes_once_and_leaves_dry_ways() -> void:
	await _open(true)
	await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 3.0))
	_lab.bring_to(0.19)
	_boss.rests = 1000000
	await wait_ticks(20)
	_boss.rests = 1000000
	check(_boss.state == Enemy.State.ATTACK and _boss._attack.animation == &"tide", "the tide comes at the last fifth")
	await wait_ticks(100)
	var zones: Array[Node] = tree.get_nodes_in_group(VharogZone.GROUP)
	check(zones.size() >= 3, "floods the outside (%d)" % zones.size())
	for a: Node in zones:
		var one: VharogZone = a as VharogZone
		check(one.global_position.distance_to(_boss.global_position) - one.radius > 2.2, "dry next to him")
		for b: Node in zones:
			if a != b:
				check(one.global_position.distance_to((b as VharogZone).global_position) - one.radius * 2.0 >= 2.2, "dry way between two (%.2f)" % (one.global_position.distance_to((b as VharogZone).global_position) - one.radius * 2.0))
	await wait_ticks(560)
	check(tree.get_nodes_in_group(VharogZone.GROUP).is_empty(), "eight seconds and it is over")
	check(_boss._did_tide and _boss.state != Enemy.State.ATTACK, "only once")
	await _close()


func test_four_players_are_hurt_once_each() -> void:
	await _open(true)
	var others: Array[Player] = []
	for i: int in 3:
		var other: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
		other.effects = _lab.effects
		other.camera = _lab.rig.get_node("Camera3D")
		other.has_controls = false
		_lab.add_child(other)
		other.health.setup(100000)
		others.append(other)
	var counts: Array[int] = [0, 0, 0]
	for i: int in 3:
		others[i].hurtbox.hit_taken.connect(func(_hit: Hit) -> void: counts[i] += 1)
	await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 2.6))
	for i: int in 3:
		others[i].global_position = Vector3(0.9 * (i - 1), 0.05, 3.2 + 0.4 * i)
	_boss.foes.append_array(others)
	_took.clear()
	_strike("wrath")
	await wait_ticks(80)
	check(_took.size() == 1 and counts == [1, 1, 1], "once each (%d %s)" % [_took.size(), counts])
	await _finish()
	_hero.health.damage(10000000)
	await wait_ticks(4)
	_boss._choose_foe()
	check(_boss.player != _hero and _boss.player in others, "another one becomes the target")
	_boss.hurtbox.take(Hit.new(1000000, Vector3.BACK, 1.0))
	await wait_ticks(5)
	check(_lab.prizes == 1, "one prize for the four")
	await _close()


func test_restart_leaves_nothing_behind() -> void:
	await _open(true)
	await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 3.0))
	_boss.stage.pool(Vector3(3.0, 0.0, 0.0), 1.4, 300, 20)
	_strike("spew")
	await wait_ticks(80)
	_lab.restart()
	await wait_ticks(3)
	check(_lab.boss != _boss and not _lab.boss.is_king and _lab.boss.health.health == _lab.boss.health.max_health, "a new noble")
	check(tree.get_nodes_in_group(VharogZone.GROUP).is_empty(), "no poison")
	check(_lab.find_children("*", "VharogStage", true, false).size() == 1 or _lab.effects.get_children().filter(func(n: Node) -> bool: return n is VharogStage).size() == 1, "one stage")
	await _close()


func test_loops_end_with_their_state() -> void:
	await _open(true)
	await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 3.0))
	var before: bool = Settings.shows_effects
	Settings.shows_effects = true
	for blow: String in ["lash", "spew", "tide"]:
		_strike(blow)
		await wait_ticks(25)
		check(_loops(&"papo") == (1), "%s fills the bag" % blow)
		_boss.stun(60)
		await wait_ticks(4)
		check(_loops(&"papo") == 0, "%s: the loop ends when he is stopped" % blow)
		check(not _boss._jet.is_open, "no jet")
		await _finish()
	_strike("spew")
	await wait_ticks(90)
	_boss.hurtbox.take(Hit.new(1000000, Vector3.BACK, 1.0))
	await wait_ticks(100)
	for sheet: StringName in [&"papo", &"poca", &"mare"]:
		check(_loops(sheet) == 0, "%s is over" % sheet)
	Settings.shows_effects = before
	await _close()


func _loops(sheet: StringName) -> int:
	var amount: int = 0
	for card: FxCards.Card in _boss.stage.cards._live:
		if card.repeats and card.material.get_shader_parameter(&"sheet") == _boss.stage.cards._sheets[FxCatalog.path_of(&"vharog", sheet)]:
			amount += 1
	return amount


## Reads the bones as they are drawn, after everything that moves them, in every drawn frame.
class Probe:
	extends SkeletonModifier3D

	var limbs: VharogLimbs
	var worst: Array[float] = [0.0, 0.0]
	var steps: int = 0
	var frames: int = 0
	var _began: Array[Vector3] = [Vector3.INF, Vector3.INF]

	func _process_modification_with_delta(_delta: float) -> void:
		frames += 1
		var body: Skeleton3D = get_skeleton()
		for side: int in 2:
			if not limbs.is_holding(side):
				_began[side] = Vector3.INF
				continue
			var ball: Vector3 = body.get_global_transform_interpolated() * body.get_bone_global_pose(body.find_bone("toe_" + VharogLimbs.NAMES[side])).origin
			ball.y = 0.0
			if not _began[side].is_finite():
				_began[side] = ball
				steps += 1
			worst[side] = maxf(worst[side], ball.distance_to(_began[side]))


## The place of a sole that carries weight does not change: 3 cm at most on a flat floor.
func test_soles_stay_where_they_land() -> void:
	for king: bool in [false, true]:
		await _open(king)
		await _face(Vector3(0.0, 0.05, -11.0), Vector3(0.0, 0.05, 4.0))
		var probe: Probe = Probe.new()
		probe.limbs = _boss.limbs
		_boss.visual.skeleton().add_child(probe)
		await wait_ticks(260)
		var walk: float = maxf(probe.worst[0], probe.worst[1])
		probe.worst = [0.0, 0.0]
		_hero.global_position = Vector3(-6.0, 0.05, -9.0)
		await wait_ticks(200)
		var turn: float = maxf(probe.worst[0], probe.worst[1])
		var form: String = "king" if king else "noble"
		print("     %s: walking %.3f m, turning and going around %.3f m, %d steps, %d frames" % [form, walk, turn, probe.steps, probe.frames])
		check(probe.steps > 8, "walked (%d)" % probe.steps)
		check(walk <= 0.03, "%s: a sole slid %.3f m walking" % [form, walk])
		check(turn <= 0.03, "%s: a sole slid %.3f m turning" % [form, turn])
		await _close()


## In the first tick that hurts, the weapon is where the blow is.
func test_the_weapon_is_there_when_it_hurts() -> void:
	await _open()
	for case: Array in [["thrust", false, Vharog.TIP, 2.6, 3.9, 0.5, 1.9], ["lunge", false, Vharog.TIP, 1.6, 3.0, 0.5, 1.9], ["wrath", true, Vharog.MACE_HEAD, 1.5, 3.2, -0.3, 0.7], ["tide", true, Vharog.BUTT * 0.6, -0.5, 1.8, -0.6, 0.9]]:
		_lab.restart()
		_begin(case[1])
		await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 3.0))
		var attack: AttackData = _strike(case[0])
		await wait_ticks(attack.startup_ticks + 2)
		var tip: Vector3 = _boss._weapon_point(case[2])
		var ahead: float = (tip - _boss.global_position).dot(_boss.get_facing())
		print("     %s: %.2f m ahead, %.2f m high" % [case[0], ahead, tip.y])
		check(ahead > case[3] and ahead < case[4] and tip.y > case[5] and tip.y < case[6], "%s: the weapon at %.2f m, %.2f m high" % [case[0], ahead, tip.y])
	await _close()


func test_turns_with_steps_and_waits_at_a_wall() -> void:
	await _open()
	for king: bool in [false, true]:
		_lab.restart()
		_begin(king)
		await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 3.0))
		await wait_ticks(20)
		_hero.global_position = Vector3(0.3, 0.05, -3.0)
		var last: float = _boss.visual.rotation.y
		var fastest: float = 0.0
		var ticks: int = 0
		for i: int in 200:
			await wait_ticks(1)
			fastest = maxf(fastest, absf(angle_difference(last, _boss.visual.rotation.y)))
			last = _boss.visual.rotation.y
			ticks += 1
			if _boss.get_facing().angle_to(_boss._toward()) < 0.5 and _boss.act == Vharog.Act.NONE:
				break
		check(ticks < 150 and ticks > 40, "half a turn in two supports (%d ticks)" % ticks)
		check(fastest < 0.14, "never turns at once (%.3f a tick)" % fastest)
	# With a wall behind him, the hero too near.
	_lab.restart()
	_begin(false)
	var wall: StaticBody3D = _lab._box(Vector3(8.0, 3.0, 0.6), Vector3(0.0, 1.5, -3.0), Vector3.ZERO, null)
	await _face(Vector3(0.0, 0.05, -1.9), Vector3(0.0, 0.05, -0.4))
	var stuck: int = 0
	for i: int in 240:
		await wait_ticks(1)
		_hero.global_position = _boss.global_position + Vector3(0.0, 0.0, 1.4)
		if _boss._pace == "back" and _boss._real_speed < 0.3:
			stuck += 1
	check(stuck < 60, "does not walk against the wall (%d ticks)" % stuck)
	wall.queue_free()
	await _close()


func test_without_pictures_the_marks_stay() -> void:
	await _open(true)
	var before: bool = Settings.shows_effects
	Settings.shows_effects = false
	await _face(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, 3.0))
	for blow: String in ["leap", "lash", "spew", "wrath"]:
		_strike(blow)
		await wait_ticks(5)
		check(is_instance_valid(_boss._warning), "%s still warns" % blow)
		await _finish()
	Settings.shows_effects = before
	await _close()


## The whole fight by himself: nothing breaks and he uses all that he knows.
func test_a_long_fight() -> void:
	await _open()
	_boss.rests = 20
	var used: Dictionary[StringName, bool] = {}
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 3
	var goal: Vector3 = Vector3(0.0, 0.05, 4.0)
	for i: int in 9000:
		await wait_ticks(1)
		if i % 90 == 0:
			goal = Vector3(dice.randf_range(-9.0, 9.0), 0.05, dice.randf_range(-9.0, 9.0))
			_hero.health.setup(1000000)
			_boss.health.damage(520)
		if _hero.state == Player.State.MOVE:
			_hero.global_position = _hero.global_position.move_toward(goal, 0.05)
		if not _boss.is_alive():
			break
		if _boss.state == Enemy.State.ATTACK:
			used[_boss._attack.animation] = true
		check(_boss.global_position.length() < 20.0 and absf(_boss.global_position.y) < 5.0, "in the arena")
	for blow: StringName in [&"thrust", &"lunge", &"parry", &"seed", &"leap", &"lash", &"spew", &"wrath", &"tide"]:
		check(used.has(blow), "used %s" % blow)
	await _close()
