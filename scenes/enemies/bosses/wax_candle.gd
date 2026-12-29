class_name WaxCandle
extends Enemy
## A candle that he lights to pray. While it burns it gives life back to him. It only stands there: break it.

const GROW_TICKS: int = 30

var bishop: GrandBoss

var _flame: WickFlame = WickFlame.new(0.62)
var _glow: OmniLight3D = OmniLight3D.new()


func _ready() -> void:
	_way = 0
	is_announced = false
	super()
	visual.position.y = -1.6
	_flame.position.y = 1.46
	visual.add_child(_flame)
	_glow.position.y = 1.9
	_glow.light_color = Color(1.0, 0.62, 0.28)
	_glow.light_energy = 1.6
	_glow.omni_range = 4.5
	visual.add_child(_glow)


func _stand(_blend: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	if HitStop.is_active():
		return
	_state_ticks += 1
	if state == State.DEAD:
		visual.scale = Vector3.ONE * maxf(1.0 - _state_ticks / 14.0, 0.01)
		if _state_ticks > 14:
			queue_free()
		return
	visual.position.y = lerpf(-1.6, 0.0, smoothstep(0.0, 1.0, float(_state_ticks) / GROW_TICKS))
	velocity += get_gravity() * delta
	move_and_slide()


func stun(_ticks: int, _has_stars: bool = true) -> void:
	pass


func can_be_held() -> bool:
	return false


func _on_hit_taken(hit: Hit) -> void:
	_last_hit = hit
	visual.flash(Color(1.0, 1.0, 1.0, 0.3))
	effects.damage_number(global_position + Vector3.UP * 1.9, hit.damage, hit.critical)
	effects.hit_burst(global_position + Vector3.UP * 0.9, hit.direction, hit.critical)


func _on_died() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	_state_ticks = 0
	remove_from_group(&"enemies")
	collision_layer = 0
	hurtbox.set_deferred(&"monitorable", false)
	effects.play_at(&"hit_armor", global_position, 0.7)
	effects.dust(global_position + Vector3.UP * 0.5, Vector3.UP, 12)
	died.emit(self)
