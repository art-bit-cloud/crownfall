class_name SteelAnswer
extends RefCounted
## Golpe Atordoante with the whole Steel and Gold: each blow that he takes rings on the plates, and all of them come back with the strike.

const GOLD: Color = Color(1.0, 0.74, 0.28)
const PLATE: Color = Color(0.80, 0.50, 0.14)


static func take(hero: Player, count: int) -> void:
	var middle: Vector3 = hero.global_position + Vector3.UP * 1.25
	hero.effects.play(&"guard_hit")
	hero.effects.lamp(middle, GOLD, 2.0 + count, 4.5, 0.3)
	hero.visual.flash(Color(GOLD, 0.35), 6)
	_plates(hero.effects, middle, 12 + count * 5, 0.17, 3.6)
	hero.effects.shake(0.05)


static func strike(hero: Player, where: Vector3, radius: float, count: int) -> void:
	var ground: Vector3 = hero.effects.ground(where)
	hero.effects.quake(ground, radius + 0.55 * count, &"king_slam", GOLD)
	_plates(hero.effects, ground + Vector3.UP * 0.4, 22 * count, 0.22, 5.5 + count)
	hero.effects.lamp(ground + Vector3.UP * 1.2, GOLD, 3.0 + 1.5 * count, 7.0, 0.45)
	hero.effects.shake(0.08 * count)


static func _plates(effects: Effects, where: Vector3, amount: int, size: float, speed: float) -> void:
	var plates: ShardBurst = ShardBurst.new(ShardBurst.splinters(Settings.amount(amount), Vector3(0.5, 0.5, 0.5), size), Vector3.ZERO, 0.8, speed, 11.0, PLATE, false)
	effects.add_child(plates)
	plates.global_position = where
