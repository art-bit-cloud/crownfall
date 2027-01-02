class_name Penitent
extends Enemy
## Penitente: a believer bent under the candles that grew on his back. While they burn he spits hot wax, and where he falls he melts into
## a pool that holds the feet. An ability or a heavy blow puts them out: then there is no wax at all.

## The points of the flames from the bone of the spine, as art/valley.py found them: right, ahead and up in metres.
const WICKS: PackedVector3Array = [Vector3(0.282, -0.065, 0.653), Vector3(0.188, -0.499, 0.377), Vector3(0.069, -0.565, 0.361), Vector3(0.046, -0.301, 0.762), Vector3(0.045, -0.429, 0.552), Vector3(-0.011, -0.549, 0.414), Vector3(-0.109, -0.461, 0.282), Vector3(-0.183, -0.338, 0.226)]
const SPIT: StringName = &"attack_spit"
const WAX: Color = Color(0.80, 0.62, 0.36)
const WAX_LIGHT: Color = Color(0.42, 0.20, 0.04)
const WAX_WET: Color = Color(0.62, 0.45, 0.24, 0.85)
const FALL_POOL: float = 1.7
const FALL_HOT: int = 210
const SPIT_POOL: float = 1.05
const SPIT_HOT: int = 110

var is_lit: bool = true
var _flames: Array[WickFlame] = []
var _glow: OmniLight3D


func _ready() -> void:
	super()
	var bones: Skeleton3D = visual.skeleton()
	var spine: int = bones.find_bone("spine")
	var back: BoneAttachment3D = BoneAttachment3D.new()
	back.bone_name = "spine"
	bones.add_child(back)
	var rest: Transform3D = bones.get_bone_global_rest(spine)
	for wick: Vector3 in WICKS:
		var flame: WickFlame = WickFlame.new(0.15)
		back.add_child(flame)
		flame.position = rest.affine_inverse() * (rest.origin + Vector3(wick.x, wick.z - 0.02, -wick.y))
		_flames.append(flame)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.62, 0.28)
	_glow.light_energy = 0.9
	_glow.omni_range = 2.6
	_glow.shadow_enabled = false
	_glow.distance_fade_enabled = true
	_glow.distance_fade_begin = 22.0
	_glow.distance_fade_length = 6.0
	back.add_child(_glow)
	_glow.position = rest.affine_inverse() * (rest.origin + Vector3(0.0, 0.75, 0.55))


func snuff() -> void:
	if not is_lit:
		return
	is_lit = false
	for flame: WickFlame in _flames:
		flame.light(false)
	create_tween().tween_property(_glow, "light_energy", 0.0, 0.25)
	effects.play_at(&"ember_death", global_position, 1.5)


func _on_hit_taken(hit: Hit) -> void:
	if hit.skill or hit.heavy:
		snuff()
	super(hit)


func _is_ready(attack: AttackData) -> bool:
	return super(attack) and (is_lit or attack.animation != SPIT)


func _spew(attack: AttackData) -> void:
	# the candles may have gone out during the warning
	if is_lit:
		effects.spew(self, attack.radius, attack.active_ticks + SPEW_LEAD, WAX, WAX_LIGHT, WAX_WET)


func _strike(attack: AttackData) -> void:
	if attack.animation == SPIT:
		if not is_lit:
			return
		if _state_ticks == attack.startup_ticks + attack.active_ticks / 2:
			_melt(global_position + get_facing() * attack.radius * 0.62, SPIT_POOL, SPIT_HOT)
	super(attack)


func _on_died() -> void:
	if is_lit:
		_melt(global_position, FALL_POOL, FALL_HOT)
	super()
	for flame: WickFlame in _flames:
		flame.light(false)
	create_tween().tween_property(_glow, "light_energy", 0.0, 0.6)


## The pool stays after him. In a battle between the enemies there is none: it only burns the hero.
func _melt(where: Vector3, radius: float, hot: int) -> void:
	if side != 0:
		return
	var source: WaxSource = WaxSource.new()
	source.effects = effects
	source.harm = damage_mult
	effects.add_child(source)
	source.pool(where, radius, hot).tree_exited.connect(source.queue_free)
