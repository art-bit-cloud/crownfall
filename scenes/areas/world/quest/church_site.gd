class_name ChurchSite
extends QuestSite
## "A igreja invadida": three packs come to burn it. The fires eat the church while they are lit, and the hero puts one out by standing
## beside it. It is saved when nobody is left and nothing burns. If the fire wins, they laugh, leave, and come back.

const WAVES: Array[Array] = [[Arena.THIEF, Arena.THIEF, Arena.PENITENT], [Arena.EMBER, Arena.THIEF, Arena.THIEF], [Arena.OVERSEER, Arena.PENITENT, Arena.PENITENT]]
## How many fires each pack lights.
const LIT: Array[int] = [2, 2, 3]
## Ticks that one fire alone takes to eat everything.
const LONG: float = 7200.0
const DOUSE: int = 75
const REACH: float = 2.7
const WAIT: int = 420
const COINS: int = 10
const GOLD: int = 8

var share: float = 1.0
var church: Church

var _wave: int = -1
var _wait: int = 0
var _next: int = 0
var _fires: Array[Blaze] = []


## One fire at the foot of the wall.
class Blaze extends Node3D:
	var is_lit: bool = false
	var gone: int = 0
	var _flames: CPUParticles3D = Vfx.flames(26, 0.8, 1.5, 1.6)
	var _smoke: CPUParticles3D = Vfx.smoke(14, 2.6, 2.0, Color(0.07, 0.065, 0.06, 0.5))
	var _light: OmniLight3D = OmniLight3D.new()

	func _init() -> void:
		_light.light_color = Color(1.0, 0.45, 0.14)
		_light.omni_range = 8.0
		_light.light_energy = 0.0
		_light.position.y = 1.3
		for cloud: CPUParticles3D in [_flames, _smoke]:
			cloud.emitting = false
			cloud.position.y = 0.3
			add_child(cloud)
		_smoke.position.y = 1.9
		add_child(_light)

	func burn(on: bool) -> void:
		is_lit = on
		gone = 0
		_flames.emitting = on
		_smoke.emitting = on
		create_tween().tween_property(_light, ^"light_energy", 3.6 if on else 0.0, 0.5)

	## 0 whole, 1 nearly out.
	func shrink(by: float) -> void:
		_flames.scale_amount_max = lerpf(1.0, 0.35, by)


func _dress() -> void:
	for spot: Vector3 in Church.FIRES:
		var blaze: Blaze = Blaze.new()
		add_child(blaze)
		blaze.global_position = church.ground(spot)
		_fires.append(blaze)
		blaze.burn(true)
	church.show_state(Church.State.INVADED)


## After a defeat they take some time to come back.
func wake_at() -> float:
	return 24.0 if _wait <= 0 else -1.0


func _physics_process(delta: float) -> void:
	_wait = maxi(_wait - 1, 0)
	super(delta)


func words() -> String:
	return tr(&"CHURCH_FAITH") % ceili(share * 100.0) if is_awake else ""


func _wake() -> void:
	share = 1.0
	_wave = -1
	_next = 30
	chime(&"bell", global_position + Vector3.UP * 6.0, 0.8, 3.0)
	_hud.say_place(&"CHURCH_SAY")
	for blaze: Blaze in _fires:
		blaze.burn(true)


func rest() -> void:
	super()
	share = 1.0
	_wave = -1
	for blaze: Blaze in _fires:
		blaze.burn(true)


func _go_on() -> void:
	var burning: int = 0
	for blaze: Blaze in _fires:
		if not blaze.is_lit:
			continue
		burning += 1
		if Vector2(blaze.global_position.x - _player.global_position.x, blaze.global_position.z - _player.global_position.z).length() < REACH:
			blaze.gone += 1
			blaze.shrink(float(blaze.gone) / DOUSE)
			if blaze.gone >= DOUSE:
				blaze.burn(false)
				effects.dust(blaze.global_position, Vector3.UP, 10)
				effects.play_at(&"potion", blaze.global_position, 0.7)
	share -= burning / LONG
	if share <= 0.0:
		_lose()
		return
	if not foes.is_empty() and not all_down():
		return
	if _wave >= WAVES.size() - 1:
		if burning == 0 and not foes.is_empty():
			_save()
		return
	_next -= 1
	if _next > 0:
		return
	_wave += 1
	_next = 100
	foes.clear()
	call_foes(WAVES[_wave])
	if _wave > 0:
		effects.play(&"wave")
		_hud.say_text(tr(&"CHURCH_WAVE") % [_wave + 1, WAVES.size()])
		for i: int in LIT[_wave]:
			if not _fires[i].is_lit:
				_fires[i].burn(true)


func _lose() -> void:
	_hud.say_text(tr(&"CHURCH_LOST"), 4.5)
	effects.play(&"ui_denied")
	rest()
	_wait = WAIT


func _save() -> void:
	chime(&"bell", global_position + Vector3.UP * 6.0, 1.15, 3.0)
	_arena.enemy_spoke.emit("PILGRIM", &"CHURCH_THANKS")
	effects.arrival(global_position, 2.2, AMBER)
	# the more of it is left, the more they can give
	for i: int in ceili(COINS * share):
		_arena.drop(Pickup.Kind.GOLD, global_position + Vector3(1.6, 0.1, 0.0).rotated(Vector3.UP, TAU * i / COINS), WorldLevel.gold(GOLD))
	church.show_state(Church.State.SAVED)
	_finish()
