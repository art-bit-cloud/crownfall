extends TestCase
## Weapons, wings, spells, pictures and limp bodies of the classes.

var _arena: Arena


func _open(hero: HeroClass) -> void:
	Session.reset()
	Session.choose(hero)
	HitStop.clear()
	Settings.using_controller = false
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	tree.root.add_child(_arena)
	tree.physics_frame.connect(HitStop.advance)
	await wait_ticks(10)


func _close() -> void:
	tree.physics_frame.disconnect(HitStop.advance)
	Input.action_release(&"attack")
	Input.action_release(&"spin")
	HitStop.clear()
	_arena.queue_free()
	Session.reset()
	await tree.process_frame


func _dummy(where: Vector3, life: int = 100000) -> Enemy:
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.setup(_arena.player, _arena.director, _arena.effects, 1.0, 1.0)
	enemy.position = where
	_arena.get_node("Enemies").add_child(enemy)
	enemy.set_physics_process(false)
	enemy.health.setup(life)
	return enemy


func _press(action: StringName) -> void:
	Input.action_press(action)
	await wait_ticks(1)
	Input.action_release(action)


func _class(id: StringName) -> HeroClass:
	return Session.find_class(String(id))


func test_wings_and_looks_come_back_from_a_save() -> void:
	Session.reset()
	for pair: GearData in Session.GEAR.of_kind(GearData.Kind.WINGS):
		Session.wear_wings(pair)
		Session.hide_wings(true)
		Session.wear_skin(ItemData.Slot.WEAPON, GearSkin.find(&"ruin"))
		var before: Dictionary = Session.to_data()
		Session.reset()
		check(Session.wings == null, "a new game starts with no wings")
		Session.from_data(before)
		check(Session.wings == pair and Session.hides_wings and Session.shown_wings() == null, "%s came back hidden" % pair.id)
		check(Session.to_data()["skins"] == before["skins"] and Session.worn_skin(ItemData.Slot.WEAPON) == GearSkin.find(&"ruin"), "the skin came back")
	Session.from_data({"class": "warrior", "wings": "does_not_exist", "looks": {"warrior": "nothing"}})
	check(Session.wings == null and Session.worn_skins.is_empty(), "unknown gear is left out")
	Session.reset()


func test_every_class_changes_wings_while_playing() -> void:
	var pairs: Array[GearData] = Session.GEAR.of_kind(GearData.Kind.WINGS)
	check(pairs.size() == 3, "three pairs of wings")
	for hero: HeroClass in Session.CLASSES:
		await _open(hero)
		var skeleton: Skeleton3D = _arena.player.visual.skeleton()
		var plain: int = skeleton.find_children("*", "Wings", true, false).size()
		for pair: GearData in pairs:
			Session.wear_wings(pair)
			await wait_ticks(3)
			check(skeleton.find_children("*", "Wings", true, false).size() == 1, "%s wears %s" % [hero.id, pair.id])
		Session.wear_wings(null)
		await wait_ticks(3)
		check(plain == 0 and skeleton.find_children("*", "Wings", true, false).is_empty(), "%s takes them off" % hero.id)
		await _close()


## Without a place of his own, a class would carry them at his feet.
func test_every_class_has_a_place_for_each_pair_of_wings() -> void:
	for pair: GearData in Session.GEAR.of_kind(GearData.Kind.WINGS):
		for hero: HeroClass in Session.CLASSES:
			var place: GearFit = pair.place_for(hero.id)
			check(place.hero == hero.id and place.offset.y > 1.1 and place.offset.y < 1.6, "%s has no place on the back of %s" % [pair.id, hero.id])


func test_wings_follow_the_trunk_and_give_room_to_the_sword() -> void:
	var player: Player = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
	tree.root.add_child(player)
	player.set_physics_process(false)
	var visual: CharacterVisual = player.visual
	var skeleton: Skeleton3D = visual.skeleton()
	var spine: int = skeleton.find_bone("spine")
	visual.hold_gear(Session.GEAR.find(&"ruin"), &"warrior")
	for pair: GearData in Session.GEAR.of_kind(GearData.Kind.WINGS):
		visual.wear_wings(pair, &"warrior", false)
		for sex: StringName in BodyLook.SEXES:
			for rarity: int in [-1, Rarity.RARE, Rarity.EPIC]:
				var look: BodyLook = BodyLook.make(sex, &"short", false)
				visual.take_look(look)
				visual.wear(rarity)
				check(visual._wings_fit.rooms.has(look.set_path(rarity).get_file().get_basename()), "%s has no place for %s %d" % [pair.id, sex, rarity])
		var holder: Node3D = visual._wings.get_parent() as Node3D
		visual.sheathe(false)
		visual.play(&"idle", 0, 0.0)
		await wait_ticks(40)
		var in_hand: Transform3D = holder.transform
		visual.play(&"run", 0, 0.0)
		await wait_ticks(20)
		check(holder.transform.is_equal_approx(in_hand), "%s: the root leaves the trunk in the run" % pair.id)
		check((holder.get_parent() as BoneAttachment3D).bone_name == skeleton.get_bone_name(spine), "%s: the root is not on the trunk" % pair.id)
		visual.sheathe(true)
		visual.play(&"relax", 0, 0.0)
		await wait_ticks(40)
		check(holder.transform.origin.distance_to(in_hand.origin) > 0.05, "%s: no room for the sword on the back" % pair.id)
	player.queue_free()
	await tree.process_frame


func test_souls_leave_the_staff_and_hit_from_afar() -> void:
	await _open(_class(&"necromancer"))
	var enemy: Enemy = _dummy(Vector3(0.0, 0.0, -7.0))
	var before: int = enemy.health.health
	await wait_ticks(3)
	await _press(&"attack")
	var tip: Vector3 = Vector3.INF
	for i: int in 40:
		await wait_ticks(1)
		for shot: Node in tree.root.find_children("*", "SoulShot", true, false):
			if tip == Vector3.INF:
				tip = (shot as SoulShot).global_position
	check(tip != Vector3.INF, "a soul flew")
	check(tip.distance_to(_arena.player.global_position) < 3.0 and tip.y > 0.8, "it left the staff, not the ground: %s" % tip)
	await wait_ticks(60)
	check(enemy.health.health < before, "it reached the enemy")
	check(tree.root.find_children("*", "SoulShot", true, false).is_empty(), "no soul is left behind")
	await _close()


func test_the_pose_of_the_blow_is_there_when_it_counts() -> void:
	for hero: HeroClass in Session.CLASSES:
		await _open(hero)
		var player: AnimationPlayer = _arena.player.visual.find_children("*", "AnimationPlayer", true, false)[0]
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
		for attack: AttackData in hero.combo:
			_arena.player.call(&"_start_attack", attack, Vector3.FORWARD)
			await wait_ticks(attack.startup_ticks)
			var share: float = player.current_animation_position / player.current_animation_length
			var wanted: float = attack.contact if attack.contact > 0.0 else float(attack.startup_ticks) / (attack.startup_ticks + attack.active_ticks + attack.recovery_ticks)
			check_near(share, wanted, 0.08, "%s, %s strikes on time" % [hero.id, attack.animation])
		await _close()


func test_blows_push_by_weight() -> void:
	var attack: AttackData = _class(&"warrior").combo[2]
	var small: Impact = Impact.of(attack, 1.0, false, false)
	var big: Impact = Impact.of(attack, 5.0, false, false)
	var critical: Impact = Impact.of(attack, 1.0, true, true)
	check(big.push < small.push and big.lean < small.lean, "the heavy one moves less")
	check(critical.stop_ticks > small.stop_ticks and critical.stop_ticks <= Impact.MAX_STOP and critical.shake > small.shake, "a critical is felt more, within the limit")


func test_pictures_have_a_limit_and_can_be_off() -> void:
	await _open(_class(&"ninja"))
	var quality: int = Settings.effects_quality
	for level: int in 4:
		Settings.effects_quality = level
		for i: int in 80:
			_arena.effects.card(&"ninja", &"attack_1", Vector3.ZERO)
		var cards: FxCards = tree.root.find_children("*", "FxCards", true, false)[0]
		check(cards.count() <= [8, 16, 32, 48][level], "at most %d at level %d, got %d" % [[8, 16, 32, 48][level], level, cards.count()])
		await wait_ticks(120)
	Settings.shows_effects = false
	var before: int = (tree.root.find_children("*", "FxCards", true, false)[0] as FxCards).count()
	_arena.effects.card(&"ninja", &"attack_1", Vector3.ZERO)
	check((tree.root.find_children("*", "FxCards", true, false)[0] as FxCards).count() == before, "nothing appears when they are off")
	Settings.shows_effects = true
	Settings.effects_quality = quality
	await _close()


func test_every_picture_of_the_attacks_exists() -> void:
	for hero: HeroClass in Session.CLASSES:
		for attack: AttackData in hero.combo + hero.skills():
			for sheet: StringName in [attack.fx_cast, attack.fx_hit]:
				check(sheet == &"" or (FxCatalog.SHEETS[hero.id] as Dictionary).has(sheet), "%s of %s" % [sheet, hero.id])
		for sheet: StringName in FxCatalog.SHEETS[hero.id]:
			check(ResourceLoader.exists(FxCatalog.path_of(hero.id, sheet)), "%s/%s is in the project" % [hero.id, sheet])


func test_the_test_hall_opens_and_plays() -> void:
	Session.reset()
	HitStop.clear()
	var saving: bool = Session.is_saving
	var lab: ClassLab = (load("res://scenes/lab/class_lab.tscn") as PackedScene).instantiate()
	tree.root.add_child(lab)
	await wait_ticks(5)
	for hero: HeroClass in Session.CLASSES:
		lab.take(hero)
		await wait_ticks(3)
		check(lab.player.hero == hero, "%s is there" % hero.id)
		lab.combo()
		await wait_ticks(20)
		for clip: StringName in ClassLab.MOVES:
			check(lab.player.visual.has_clip(clip), "%s has %s" % [hero.id, clip])
	lab.queue_free()
	await tree.process_frame
	Session.is_saving = saving
	HitStop.clear()
	Session.reset()


func test_the_algoz_vanishes_and_comes_out_behind() -> void:
	await _open(_class(&"algoz"))
	var player: Player = _arena.player
	var enemy: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, -3.0))
	var before: float = enemy.global_position.z
	await _press(&"spin")
	await wait_ticks(13)
	check(not player.visual.visible and player.is_invulnerable(), "nobody sees or touches him on the way")
	await wait_ticks(10)
	check(player.visual.visible and not player.is_invulnerable(), "he is back before the blow")
	check(player.global_position.z < before - 0.8, "on the other side, got %.2f" % (before - player.global_position.z))
	await wait_ticks(12)
	check(enemy.health.health < 100000, "the blow from behind lands")
	await _close()


func test_the_algoz_does_not_cross_walls() -> void:
	await _open(_class(&"algoz"))
	var player: Player = _arena.player
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(8.0, 4.0, 0.4)
	shape.shape = box
	wall.add_child(shape)
	_arena.add_child(wall)
	wall.global_position = player.global_position + Vector3(0.0, 1.0, -3.7)
	_dummy(player.global_position + Vector3(0.0, 0.0, -2.8))
	await wait_ticks(2)
	await _press(&"spin")
	await wait_ticks(30)
	check(player.global_position.z > wall.global_position.z, "still on this side of the wall")
	check(player.visual.visible, "and seen again")
	await _close()


func test_the_algoz_throws_and_meets_the_body_on_the_other_side() -> void:
	await _open(_class(&"algoz"))
	var player: Player = _arena.player
	var enemy: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, -2.2))
	enemy.set_physics_process(true)
	enemy.call(&"_change_state", Enemy.State.CHASE)
	await _press(&"skill_3")
	await wait_ticks(35)
	check(enemy.state == Enemy.State.HELD and enemy.global_position.y > 0.8, "it flies, got %.2f" % enemy.global_position.y)
	var first: int = enemy.health.health
	await wait_ticks(35)
	check(enemy.health.health < first and enemy.state != Enemy.State.HELD, "the second blow meets it")
	await _close()


func test_whoever_stops_the_algoz_sees_him_again() -> void:
	await _open(_class(&"algoz"))
	var player: Player = _arena.player
	await _press(&"spin")
	await wait_ticks(13)
	check(not player.visual.visible, "gone")
	player.call(&"_change_state", Player.State.MOVE)
	check(player.visual.visible and not player.is_invulnerable(), "back")
	await _close()


func test_the_last_ability_of_the_algoz_hits_all_around() -> void:
	await _open(_class(&"algoz"))
	var player: Player = _arena.player
	var ahead: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, -2.5))
	var behind: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, 3.0))
	await _press(&"skill_4")
	await wait_ticks(50)
	check(ahead.health.health == 100000 and player.is_invulnerable(), "still in the air, and safe")
	await wait_ticks(20)
	check(ahead.health.health < 100000 and behind.health.health < 100000, "both take it")
	await _close()


func test_the_dodge_of_the_algoz_is_a_shadow_with_the_same_rules() -> void:
	await _open(_class(&"algoz"))
	var player: Player = _arena.player
	var from: Vector3 = player.global_position
	await _press(&"dodge")
	await wait_ticks(9)
	check(player.state == Player.State.DODGE and not player.visual.visible, "in the ground on the way")
	check(player.is_invulnerable(), "and safe")
	await wait_ticks(10)
	check(not player.is_invulnerable() and player.visual.visible, "seen again when it may be hit")
	var way: float = Vector2(player.global_position.x - from.x, player.global_position.z - from.z).length()
	check_near(way, Player.DODGE_DISTANCE, 0.15, "the whole way of a dodge")
	await wait_ticks(12)
	check(player.state == Player.State.MOVE and is_zero_approx(player.visual.position.y), "on his feet")
	await _close()


func test_who_is_stopped_in_the_ground_stands_up() -> void:
	await _open(_class(&"algoz"))
	var player: Player = _arena.player
	await _press(&"dodge")
	await wait_ticks(9)
	player.call(&"_change_state", Player.State.KNOCKDOWN)
	check(player.visual.visible and is_zero_approx(player.visual.position.y), "back above the ground")
	await _close()


func test_the_veil_marks_who_was_crossed() -> void:
	await _open(_class(&"reaper"))
	var player: Player = _arena.player
	var crossed: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, -3.0))
	var apart: Enemy = _dummy(player.global_position + Vector3(7.0, 0.0, -3.0))
	await _press(&"spin")
	await wait_ticks(13)
	check(not player.visual.visible, "a shade on the way")
	await wait_ticks(30)
	check(player.visual.visible and player.global_position.z < crossed.global_position.z, "seen again on the other side")
	check(crossed.health.health < 100000 and SoulMark.of(crossed) != null, "the one that he crossed is cut and marked")
	check(apart.health.health == 100000 and SoulMark.of(apart) == null, "the one apart is not")
	await _close()


func test_the_hook_brings_the_light_ones_and_stops_ahead_of_him() -> void:
	await _open(_class(&"reaper"))
	var player: Player = _arena.player
	var from: Vector3 = player.global_position
	var enemy: Enemy = _dummy(from + Vector3(0.8, 0.0, -7.0))
	enemy.set_physics_process(true)
	enemy.call(&"_change_state", Enemy.State.CHASE)
	await _press(&"skill_2")
	await wait_ticks(62)
	var ahead: float = player.global_position.z - enemy.global_position.z
	check(ahead > 0.8 and ahead < 3.2, "at his feet and never behind him, got %.2f" % ahead)
	check(SoulMark.of(enemy) != null, "marked")
	await _close()


func test_the_harvest_takes_only_the_marked_from_afar_and_heals() -> void:
	await _open(_class(&"reaper"))
	var player: Player = _arena.player
	var marked: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, 12.0))
	var free: Enemy = _dummy(player.global_position + Vector3(6.0, 0.0, 11.0))
	SoulMark.put(marked, _arena.effects)
	player.health.health = player.health.max_health / 2
	var before: int = player.health.health
	await _press(&"skill_3")
	await wait_ticks(75)
	check(marked.health.health < 100000 and SoulMark.of(marked) == null, "the soul left, and the mark with it")
	check(free.health.health == 100000, "who has no mark and is far takes nothing")
	check(player.health.health > before, "the soul heals him")
	await _close()


func _souls() -> Array[Node]:
	return _arena.find_children("*", "SoulBurst", true, false)


func test_the_possession_lets_go_when_he_is_stopped() -> void:
	await _open(_class(&"reaper"))
	var player: Player = _arena.player
	var enemy: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, -3.0))
	enemy.set_physics_process(true)
	enemy.call(&"_change_state", Enemy.State.CHASE)
	await _press(&"skill_4")
	await wait_ticks(40)
	check(enemy.state == Enemy.State.HELD and not player.visual.visible, "he is inside")
	check(_souls().size() == 1, "the floor gathers under the body")
	player.call(&"_change_state", Player.State.MOVE)
	await wait_ticks(3)
	check(enemy.state != Enemy.State.HELD and player.visual.visible, "both are free")
	await wait_ticks(30)
	check(_souls().is_empty() and enemy.health.health == 100000, "and what gathered goes out without a blow")
	await _close()


func test_the_possession_bursts_all_around() -> void:
	await _open(_class(&"reaper"))
	var player: Player = _arena.player
	var victim: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, -3.0))
	var near: Enemy = _dummy(player.global_position + Vector3(3.0, 0.0, -4.0))
	await _press(&"skill_4")
	await wait_ticks(50)
	check(near.health.health == 100000 and player.is_invulnerable(), "not yet, and safe")
	await wait_ticks(40)
	check(victim.health.health < 100000 and near.health.health < 100000, "both take it")
	check(SoulMark.of(near) != null, "and the one that lives is marked")
	check(_souls().size() == 1, "one picture for the blow")
	await wait_ticks(280)
	check(_souls().is_empty(), "and nothing of it stays")
	await _close()


func test_the_dance_goes_to_each_one_throws_them_and_comes_back() -> void:
	await _open(_class(&"ninja"))
	var player: Player = _arena.player
	var from: Vector3 = player.global_position
	var pack: Array[Enemy] = [_dummy(from + Vector3(-2.0, 0.0, -4.0)), _dummy(from + Vector3(0.0, 0.0, -5.0)), _dummy(from + Vector3(2.0, 0.0, -4.0))]
	await _press(&"spin")
	var farthest: float = 0.0
	for tick: int in 110:
		await wait_ticks(1)
		farthest = maxf(farthest, player.global_position.distance_to(from))
	check(farthest > 3.0, "her body goes there, got %.2f" % farthest)
	check(player.global_position.distance_to(from) < 0.5, "and comes back to where she left, got %.2f" % player.global_position.distance_to(from))
	for enemy: Enemy in pack:
		check(enemy.health.health < 100000, "each one of the group is cut")
	await _close()


func test_nobody_sees_her_in_the_veil_until_she_strikes() -> void:
	await _open(_class(&"ninja"))
	var player: Player = _arena.player
	var enemy: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, -5.0))
	await _press(&"skill_2")
	await wait_ticks(40)
	check(player.is_unseen() and enemy.has_lost_player(), "unseen")
	await wait_ticks(300)
	check(player.is_unseen(), "still, after five seconds")
	await _press(&"attack")
	await wait_ticks(45)
	check(not player.is_unseen(), "the blow gives her away")
	await _close()


func test_the_half_moon_marks_and_takes_her_to_the_back() -> void:
	await _open(_class(&"ninja"))
	var player: Player = _arena.player
	var enemy: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, -6.0))
	enemy.look_at(player.global_position)
	await _press(&"skill_3")
	await wait_ticks(50)
	check(enemy.health.health < 100000, "the blade cuts")
	var before: int = enemy.health.health
	await _press(&"skill_3")
	await wait_ticks(45)
	check(player.global_position.distance_to(enemy.global_position) < 3.5, "she is with the marked one")
	check(enemy.health.health < before, "and cuts again")
	await _close()


func test_a_blow_in_the_back_takes_more() -> void:
	var taken: Array[int] = []
	for turned: bool in [false, true]:
		await _open(_class(&"ninja"))
		var player: Player = _arena.player
		var enemy: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, -1.6))
		var away: Vector3 = enemy.global_position - player.global_position
		enemy.look_at(enemy.global_position + (away if turned else -away))
		# The same luck for both.
		seed(7)
		await _press(&"attack")
		await wait_ticks(30)
		taken.append(100000 - enemy.health.health)
		await _close()
	check(taken[0] > 0 and taken[1] > taken[0] * 1.2, "front %d, back %d" % taken)


func test_the_smoke_blinds_and_helps_only_inside() -> void:
	await _open(_class(&"ninja"))
	var player: Player = _arena.player
	var enemy: Enemy = _dummy(player.global_position + Vector3(0.0, 0.0, -3.0))
	enemy.set_physics_process(true)
	await _press(&"skill_4")
	await wait_ticks(60)
	check(enemy.has_lost_player() and not player.is_unseen(), "blind, and she is not invisible")
	check(player.status.power() > 1.1 and player.status.pace() > 1.05, "stronger and faster inside")
	player.global_position += Vector3(0.0, 0.0, 9.0)
	enemy.global_position += Vector3(0.0, 0.0, -9.0)
	await wait_ticks(60)
	check(not enemy.has_lost_player(), "out of it, each one sees the other")
	check(player.skill_ticks[3] > 3000, "it takes a long time to come back")
	await _close()


func test_the_potion_heals_at_once_and_a_blow_cuts_the_drinking() -> void:
	for hero: HeroClass in Session.CLASSES:
		await _open(hero)
		var player: Player = _arena.player
		player.health.damage(player.health.max_health / 2)
		var hurt: int = player.health.health
		await _press(&"potion")
		await wait_ticks(2)
		check(player.health.health > hurt and player.potion_ticks > 0, "%s: the life comes with the button" % hero.id)
		var pose: DrinkPose = player.visual.drink_pose()
		await wait_ticks(20)
		check(pose.is_drinking() and player.state == Player.State.MOVE, "%s drinks and is free to walk" % hero.id)
		await _press(&"attack")
		await wait_ticks(4)
		check(player.state == Player.State.ATTACK and not pose.is_drinking(), "%s: the blow does not wait for the bottle" % hero.id)
		await _close()
