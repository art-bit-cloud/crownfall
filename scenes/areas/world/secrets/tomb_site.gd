class_name TombSite
extends SecretSite
## The grave of a hero who fell here, with his weapon planted in it. Whoever touches it fights him alone.

const REACH: float = 2.6
const RISES: float = 3.4

var hero: HeroClass
## Kept in memory, so that he rises without stopping the picture.
var body: PackedScene
var fallen: FallenHero

var _weapon: Node3D
var _light: OmniLight3D
var _stood: Vector3


func _build() -> void:
	add_to_group(&"cursed")
	_rock("a", Vector2(-0.75, 0.35), 1.25, 0.4)
	_rock("c", Vector2(0.65, 0.5), 1.0, 2.1)
	_rock("d", Vector2(0.15, -0.7), 1.15, 4.0)
	_rock("b", Vector2(-0.35, -0.45), 0.7, 5.2)
	_weapon = FallenHero.planted_weapon(hero)
	add_child(_weapon)
	_stood = _weapon.position
	_light = _lamp(FallenHero.LIGHT, 0.75, 4.2, 0.9)


func _tick(distance: float) -> void:
	near = &"TOMB_TOUCH" if fallen == null and _to_come.is_empty() and distance < REACH else &""
	if fallen == null and not foes.is_empty():
		fallen = foes[0] as FallenHero
		hud.show_boss(fallen, &"FALLEN_HERO")
	if fallen == null:
		return
	if not lives(fallen):
		_light.create_tween().tween_property(_light, ^"light_energy", 0.0, 1.5)
		finish()
	elif distance > LEAVES:
		gather()


func use() -> void:
	near = &""
	FallenHero.next = hero
	arena.effects.quake(global_position, 2.2, &"brute_slam", FallenHero.LIGHT)
	var way: Vector3 = global_position - player.global_position
	var side: Vector2 = Vector2(way.x, way.z).normalized() * RISES
	_to_come.append([Arena.FALLEN, at + side, 1.0, 1.0])
	# he takes back what is his
	var goes: Tween = _weapon.create_tween()
	goes.tween_property(_weapon, ^"position:y", _stood.y - 2.6, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	goes.tween_callback(_weapon.hide)


func gather() -> void:
	super()
	fallen = null
	if is_done:
		return
	_weapon.position = _stood
	_weapon.show()
