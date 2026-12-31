extends TestCase
## The four abilities of the Riok: what each one does to the enemies and to the allies.

const RIOK: String = "res://data/classes/riok.tres"

var _arena: Arena
var _hero: HeroClass


func _open() -> void:
	Session.reset()
	_hero = load(RIOK)
	Session.choose(_hero)
	HitStop.clear()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	HitStop.clear()
	_arena.queue_free()
	await tree.process_frame
	await tree.process_frame
	Session.reset()


func _enemy(away: Vector3, scene: PackedScene = Arena.THIEF) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = _arena.player.global_position + away
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(1000000)
	enemy.call(&"_change_state", Enemy.State.CHASE)
	enemy.set_physics_process(false)
	enemy.hurtbox.guard = Callable()
	return enemy


func _ally(away: Vector3) -> AllyHero:
	var ally: AllyHero = AllyHero.make(Session.CLASSES[0], _arena.player, _arena.effects)
	ally.opens = false
	ally.position = _arena.player.global_position + away
	_arena.add_child(ally)
	return ally


func _use(action: StringName, ticks: int) -> void:
	Input.action_press(action)
	await wait_ticks(1)
	Input.action_release(action)
	await wait_ticks(ticks)


func _rites() -> int:
	return _arena.effects.find_children("*", "SkyRite", true, false).size()


func _worn(which: String) -> bool:
	return (_arena.player.visual.skeleton().get_node("Riok_Arm_" + which) as Node3D).visible


func test_the_clips_last_what_the_attacks_say() -> void:
	await _open()
	var player: AnimationPlayer = _arena.player.find_children("*", "AnimationPlayer", true, false)[0]
	for attack: AttackData in _hero.combo + _hero.skills():
		check_near(player.get_animation(attack.animation).length * 60.0, attack.total_ticks(), 1.1, String(attack.animation))
	for i: int in 4:
		check(tr(_hero.key_of(i)) != String(_hero.key_of(i)), "ability %d has a name" % i)
		check(_hero.icon_of(i) != null, "ability %d has a picture" % i)
	await _close()


func test_the_four_blows_land() -> void:
	await _open()
	var enemy: Enemy = _enemy(_arena.player.get_facing() * 2.2)
	await wait_ticks(3)
	for blow: int in 4:
		var before: int = enemy.health.health
		_arena.player._combo_memory = 60
		_arena.player._combo_index = blow
		await _use(&"attack", 80)
		check(enemy.health.health < before, "blow %d" % blow)
	await _close()


func test_the_lent_hand_repeats_a_part_of_the_blow_of_the_ally() -> void:
	await _open()
	var ally: AllyHero = _ally(Vector3(2.5, 0, 0))
	var enemy: Enemy = _enemy(_arena.player.get_facing() * 2.4)
	await _use(&"spin", 70)
	check(not _worn("high_r"), "the arm is not on his back")
	var damage: Array[int] = []
	var last: Array[int] = [enemy.health.health]
	enemy.health.changed.connect(func(now: int, _most: int) -> void:
		damage.append(last[0] - now)
		last[0] = now)
	ally.strike_from(enemy.hurtbox, Session.CLASSES[0].combo[0], Vector3.FORWARD, ally.global_position, 0)
	await wait_ticks(20)
	check(damage.size() == 2, "the ally and the hand, got %d" % damage.size())
	if damage.size() == 2:
		check_near(float(damage[1]) / damage[0], LentHand.SHARE, 0.05, "a part of it")
	damage.clear()
	_arena.player.strike_from(enemy.hurtbox, _hero.combo[0], Vector3.FORWARD, ally.global_position, 0)
	await wait_ticks(20)
	check(damage.size() == 1, "not the blows of the Riok, got %d" % damage.size())
	await wait_ticks(LentHand.LAST + LentHand.FLIGHT * 2)
	check(_worn("high_r") and _rites() == 0, "then it comes back")
	await _close()


func test_the_lent_hand_fights_with_him_when_he_is_alone() -> void:
	await _open()
	var enemy: Enemy = _enemy(_arena.player.get_facing() * 2.4)
	await _use(&"spin", 70)
	var hits: Array[int] = [0]
	enemy.health.changed.connect(func(_now: int, _most: int) -> void: hits[0] += 1)
	_arena.player.strike_from(enemy.hurtbox, _hero.combo[0], Vector3.FORWARD, _arena.player.global_position, 0)
	await wait_ticks(20)
	check(hits[0] == 2, "his blow and the one of the hand, got %d" % hits[0])
	await _close()


func test_tear_pulls_opens_and_shields_the_group() -> void:
	await _open()
	var ally: AllyHero = _ally(Vector3(2.5, 0, 0))
	var enemy: Enemy = _enemy(_arena.player.get_facing() * 7.0)
	await wait_ticks(3)
	await _use(&"skill_2", 60)
	check(enemy.global_position.distance_to(_arena.player.global_position) < 3.0, "near him: %.1f" % enemy.global_position.distance_to(_arena.player.global_position))
	check(enemy.breach.is_open(), "the breach is open")
	check(_arena.player.status.has(BuffData.Kind.GUARD) and ally.status.has(BuffData.Kind.GUARD), "the shield is of both")
	await wait_ticks(40)
	check(_worn("low_r") and _worn("low_l") and _rites() == 0, "the arms are back")
	await _close()


func test_tear_with_nobody_there_gives_the_arms_back() -> void:
	await _open()
	await _use(&"skill_2", 90)
	check(_worn("low_r") and _worn("low_l") and _rites() == 0, "the arms are back")
	check(not _arena.player.status.has(BuffData.Kind.GUARD), "and nothing was torn")
	await _close()


func test_the_tithe_pays_whoever_strikes_but_not_for_ever() -> void:
	await _open()
	var ally: AllyHero = _ally(Vector3(2.5, 0, 0))
	var marked: Enemy = _enemy(_arena.player.get_facing() * 5.0)
	var other: Enemy = _enemy(_arena.player.get_facing() * -9.0)
	await wait_ticks(3)
	await _use(&"skill_3", 60)
	check(not _worn("high_l"), "the hand is over him")
	ally.health.health = roundi(ally.health.max_health * 0.3)
	var blow: AttackData = Session.CLASSES[0].combo[0]
	var low: int = ally.health.health
	ally.strike_from(other.hurtbox, blow, Vector3.FORWARD, ally.global_position, 0)
	await wait_ticks(3)
	check(ally.health.health == low, "nothing for the other enemy")
	ally.strike_from(marked.hurtbox, blow, Vector3.FORWARD, ally.global_position, 0)
	await wait_ticks(3)
	check_near(float(ally.health.health - low) / ally.health.max_health, 0.02, 0.01, "a little of the health")
	for i: int in 16:
		ally.strike_from(marked.hurtbox, blow, Vector3.FORWARD, ally.global_position, 0)
		await wait_ticks(Tithe.EVERY + 1)
	check(ally.health.health <= roundi(ally.health.max_health * 0.61), "never more than the limit of the healing")
	marked.health.damage(100000000)
	await wait_ticks(Tithe.FLIGHT + 5)
	check(_worn("high_l") and _rites() == 0, "without him, the hand comes back")
	await _close()


func test_the_eight_hands_crush_close_and_hold_each_one_once() -> void:
	await _open()
	var ally: AllyHero = _ally(Vector3(2.5, 0, 0))
	var ahead: Vector3 = _arena.player.get_facing()
	var pack: Array[Enemy] = [_enemy(ahead * 3.0), _enemy(ahead * 6.0), _enemy(ahead * 3.0 + Vector3(3.0, 0, 0))]
	var away: Enemy = _enemy(ahead * -9.0)
	await wait_ticks(3)
	pack[0].breach.open(ally.status, Breach.next_cast())
	await _use(&"skill_4", 40)
	check(pack[0].health.health == pack[0].health.max_health, "first they rise")
	await wait_ticks(20)
	for i: int in pack.size():
		check(pack[i].health.health < pack[i].health.max_health, "the number %d" % i)
	check(away.health.health == away.health.max_health, "not the one far away")
	check(not pack[0].breach.is_open(), "the breach is closed")
	await wait_ticks(20)
	ally.status.clear_mended()
	ally.health.damage(100000000)
	check(not ally.is_dead(), "a hand holds him")
	await wait_ticks(EightHands.SAFE + 5)
	ally.health.damage(100000000)
	check(ally.is_dead(), "only once")
	check(not _arena.player.is_dead() and _arena.player.status.has(BuffData.Kind.WARD), "each one has his own")
	await wait_ticks(460)
	check(_rites() == 0, "and nothing stays")
	await _close()


func test_the_choice_of_class_fits_above_the_keys() -> void:
	Session.reset()
	var frame: Control = Control.new()
	frame.size = Vector2(1920, 1080)
	frame.theme = load("res://ui/theme.tres")
	tree.root.add_child(frame)
	var screen: ClassScreen = ClassScreen.new()
	screen.ask(Session.CLASSES[0], Callable())
	frame.add_child(screen)
	var box: VBoxContainer = screen.find_children("*", "VBoxContainer", true, false)[0]
	for hero: HeroClass in Session.CLASSES:
		screen._show(hero)
		await tree.process_frame
		await tree.process_frame
		var tall: float = box.get_combined_minimum_size().y
		check(tall <= 1080.0 - 92.0, "%s needs %.0f of 988" % [hero.id, tall])
	check(Session.CLASSES.has(load(RIOK)), "and he is in it")
	frame.queue_free()
	await tree.process_frame
