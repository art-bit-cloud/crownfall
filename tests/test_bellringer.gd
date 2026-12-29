extends TestCase
## The four abilities of the Sineira: what each one does to the enemies and to the group.

const BELLRINGER: int = 6
const WARD: BuffData = preload("res://data/buffs/ward.tres")


var _arena: Arena


func _open(hero: int = BELLRINGER) -> void:
	Session.reset()
	Session.choose(Session.CLASSES[hero])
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


func _enemy(where: Vector3, scene: PackedScene = Arena.THIEF, life: int = 1000000) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = where
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(life)
	enemy.call(&"_change_state", Enemy.State.CHASE)
	return enemy


func _ally(where: Vector3) -> AllyHero:
	var ally: AllyHero = AllyHero.make(Session.CLASSES[5], _arena.player, _arena.effects)
	ally.opens = false
	ally.position = where
	_arena.add_child(ally)
	return ally


func _use(action: StringName, ticks: int) -> void:
	Input.action_press(action)
	await wait_ticks(1)
	Input.action_release(action)
	await wait_ticks(ticks)


func _leave(who: Player, part: float) -> void:
	who.health.health = roundi(who.health.max_health * part)


func test_the_bell_clips_last_what_the_attacks_say() -> void:
	await _open()
	var player: AnimationPlayer = _arena.player.find_children("*", "AnimationPlayer", true, false)[0]
	for attack: AttackData in Session.CLASSES[BELLRINGER].skills():
		check_near(player.get_animation(attack.animation).length * 60.0, attack.total_ticks(), 1.1, String(attack.animation))
	await _close()


func test_the_bell_wave_goes_through_the_line_and_opens_it() -> void:
	await _open()
	var hero: Player = _arena.player
	var ahead: Vector3 = hero.get_facing()
	var near: Enemy = _enemy(hero.global_position + ahead * 3.0)
	var far: Enemy = _enemy(hero.global_position + ahead * 7.0)
	var behind: Enemy = _enemy(hero.global_position - ahead * 5.0)
	for enemy: Enemy in [near, far, behind]:
		enemy.set_physics_process(false)
	await wait_ticks(3)
	await _use(&"spin", 60)
	check(near.health.health < near.health.max_health, "the near one")
	check(far.health.health < far.health.max_health, "the one behind it too")
	check_near(behind.health.health, behind.health.max_health, 0.1, "not who is at her back")
	check(near.breach.is_open() and far.breach.is_open(), "both open")
	await _close()


func test_the_bell_mantle_holds_a_quarter_and_bursts() -> void:
	await _open()
	var hero: Player = _arena.player
	var ally: AllyHero = _ally(hero.global_position + Vector3(0, 0, 2.5))
	await wait_ticks(3)
	await _use(&"skill_2", 30)
	check(hero.status.has(BuffData.Kind.GUARD) and ally.status.has(BuffData.Kind.GUARD), "over the two")
	var enemy: Enemy = _enemy(hero.global_position + Vector3(2.0, 0, 0))
	enemy.set_physics_process(false)
	await wait_ticks(3)
	var before: int = hero.health.health
	hero.health.damage(roundi(hero.health.max_health * 0.2))
	check_near(hero.health.health, before, 0.1, "it takes the blow")
	check_near(enemy.health.health, enemy.health.max_health, 0.1, "whole, it does not burst")
	hero.health.damage(roundi(hero.health.max_health * 0.1))
	await wait_ticks(4)
	check(not hero.status.has(BuffData.Kind.GUARD), "broken")
	check(enemy.health.health < enemy.health.max_health, "and it hurts who was near")
	await _close()


func test_the_bell_vigil_heals_only_inside() -> void:
	await _open()
	var hero: Player = _arena.player
	var ally: AllyHero = _ally(hero.global_position + Vector3(0, 0, 2.5))
	var away: AllyHero = _ally(hero.global_position + Vector3(0, 0, 8.0))
	await wait_ticks(3)
	# Alone it would come after her.
	away.set_physics_process(false)
	for one: Player in [hero, ally, away]:
		_leave(one, 0.3)
	await _use(&"skill_3", 620)
	check_near(float(hero.health.health) / hero.health.max_health, 0.58, 0.03, "eight times on her")
	check_near(float(ally.health.health) / ally.health.max_health, 0.58, 0.03, "and on the ally")
	check_near(float(away.health.health) / away.health.max_health, 0.3, 0.01, "nothing outside")
	await _close()


func test_the_bell_of_the_last_toll_raises_and_lets_nobody_die() -> void:
	await _open()
	var hero: Player = _arena.player
	var ally: AllyHero = _ally(hero.global_position + Vector3(0, 0, 2.5))
	await wait_ticks(3)
	ally.health.damage(ally.health.max_health * 2)
	await wait_ticks(5)
	check(ally.is_dead(), "on the ground")
	await _use(&"skill_4", 60)
	check(not ally.is_dead(), "on the feet")
	check_near(float(ally.health.health) / ally.health.max_health, 0.4, 0.02, "with a part of the health")
	hero.health.damage(hero.health.max_health * 3)
	check(hero.health.health == 1 and not hero.is_dead(), "she does not die")
	await wait_ticks(WARD.ticks)
	check(hero.health.least == 0, "it is over")
	hero.health.damage(10)
	await wait_ticks(2)
	check(hero.is_dead(), "and then she can")
	await _close()


func test_the_bell_stopped_before_the_toll_gives_nothing() -> void:
	await _open()
	var hero: Player = _arena.player
	await wait_ticks(3)
	await _use(&"skill_4", 10)
	hero.respawn(hero.global_position)
	await wait_ticks(80)
	check(hero.health.least == 0 and not hero.status.has(BuffData.Kind.WARD), "nothing")
	await _close()
