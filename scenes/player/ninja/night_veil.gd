class_name NightVeil
extends NinjaRite
## Veu da Noite: the night closes over her and nobody sees her until it is over or she strikes. The enemies go to where she was.

const LASTS: int = 600
const AMBUSH: float = 3.0
const CLOSES: int = 14
const CLEAR: float = 0.74

var _count: Label3D
var _is_on: bool = false
var _seen: float = 1.0
var _parts: Array[GeometryInstance3D] = []


func _open(_spot: Vector3) -> void:
	# A picture of her stays for a moment: it is where they will look.
	effects.shade(player.visual, BLOOD, 0.9, 0.35)
	for i: int in 3:
		effects.shadow_puff(player.global_position + Vector3.UP * 0.5 * i, 9)
	effects.glow(WHO, player.global_position + Vector3.UP, 1.8, 0.35)
	player.take_veil(LASTS, AMBUSH)
	_is_on = true
	_parts.assign(player.visual.find_children("*", "GeometryInstance3D", true, false))
	_count = Label3D.new()
	_count.font = Effects.NUMBERS
	_count.font_size = 52
	_count.outline_size = 14
	_count.modulate = Color(1.0, 0.36, 0.38, 0.9)
	_count.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_count.no_depth_test = true
	_count.fixed_size = true
	_count.pixel_size = 0.0008
	add_child(_count)


func _exit_tree() -> void:
	_show(1.0)


func _process(_delta: float) -> void:
	if is_instance_valid(player):
		_count.global_position = player.get_global_transform_interpolated().origin + Vector3.UP * 2.25


func _tick() -> void:
	if not is_instance_valid(player):
		queue_free()
		return
	if _is_on:
		if player.is_unseen() and not player.is_dead():
			_count.text = str(ceili(player.veil_ticks / 60.0))
			# The last second warns.
			var warns: float = 0.25 * absf(sin(ticks * 0.3)) if player.veil_ticks < 90 else 0.0
			_seen = move_toward(_seen, 1.0 - CLEAR + warns, 1.0 / CLOSES)
			_show(_seen)
			if ticks % 40 == 0:
				effects.shadow_puff(player.global_position, 2)
			return
		_is_on = false
		_count.visible = false
		player.visual.flash(Color(BLOOD, 0.75), 8, true)
		effects.shadow_puff(player.global_position + Vector3.UP * 0.4, 12)
		effects.play(&"dodge")
	_seen = move_toward(_seen, 1.0, 0.2)
	_show(_seen)
	if _seen >= 1.0:
		queue_free()


func _show(seen: float) -> void:
	for part: GeometryInstance3D in _parts:
		if is_instance_valid(part):
			part.transparency = 1.0 - seen
