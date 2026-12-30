extends TestCase
## The bar over the enemies and the marks on the floor that are no longer seen.


func _bar(is_elite: bool) -> Array:
	var health: HealthComponent = HealthComponent.new()
	health.setup(100)
	var bar: EnemyBar = EnemyBar.new(is_elite)
	tree.root.add_child(health)
	tree.root.add_child(bar)
	bar.follow(health)
	return [health, bar]


func test_the_common_one_shows_it_only_when_hurt() -> void:
	var made: Array = _bar(false)
	var health: HealthComponent = made[0]
	var bar: EnemyBar = made[1]
	check(not bar.visible, "hidden while whole")
	health.damage(30)
	check(bar.visible, "seen when hurt")
	bar._process(EnemyBar.STAYS + 0.1)
	check(not bar.visible, "gone after a calm moment")
	health.damage(30)
	check(bar.visible, "back with another blow")
	health.damage(100)
	check(not bar.visible, "gone with the dead")
	bar.queue_free()
	health.queue_free()


func test_the_elite_always_shows_it() -> void:
	var made: Array = _bar(true)
	var health: HealthComponent = made[0]
	var bar: EnemyBar = made[1]
	check(bar.visible, "seen while whole")
	health.damage(50)
	check(bar._lost > bar._part, "what was lost stays for a moment")
	for i: int in 10:
		bar._process(0.5)
	check(bar.visible and is_equal_approx(bar._lost, bar._part), "then goes, and the bar stays")
	health.damage(100)
	check(not bar.visible, "gone with the dead")
	bar.queue_free()
	health.queue_free()


func test_the_marks_of_the_blows_are_not_seen() -> void:
	var effects: Effects = Effects.new()
	tree.root.add_child(effects)
	var mark: Node3D = effects.spot_warning(Vector3.ZERO, 1.5, 30)
	check(mark != null and not mark.visible, "the mark exists and is not seen")
	effects.queue_free()
