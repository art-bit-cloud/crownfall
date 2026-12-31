extends Node
## The feet of the Guerreiro on ramps and on stairs: how deep they go into the ground, how high they float and how much they slide while
## the clip has them on the ground. Headless, nothing is changed.
## Usage: godot --headless --fixed-fps 60 --path . -s res://tools/play.gd -- hill_probe

const KEYS: Array[String] = ["move_right", "move_left", "move_back", "move_forward", "walk", "dodge"]
## name: [ground, [[keys, ticks] ...]]. Only the parts with "!" count.
const PLANS: Dictionary = {
	"plano, correr": [0.0, [["move_forward", 60], ["!move_forward", 60]]],
	"rampa 12, subir": [12.0, [["move_forward", 60], ["!move_forward", 60]]],
	"rampa 25, subir": [25.0, [["move_forward", 60], ["!move_forward", 60]]],
	"rampa 25, descer": [25.0, [["move_back", 70], ["!move_back", 60]]],
	"rampa 25, andar subindo": [25.0, [["move_forward walk", 60], ["!move_forward walk", 80]]],
	"rampa 25, de lado": [25.0, [["move_right", 60], ["!move_right", 60]]],
	"rampa 25, meia-volta": [25.0, [["move_forward", 60], ["!move_back", 40]]],
	"rampa 25, parar subindo": [25.0, [["move_forward", 60], ["!", 50]]],
	"rampa 25, parar descendo": [25.0, [["move_back", 70], ["!", 50]]],
	"rampa 25, parado": [25.0, [["", 60], ["!", 30]]],
	"ressaltos, subir": [-1.0, [["move_forward", 50], ["!move_forward", 60]]],
	"ressaltos, andar subindo": [-1.0, [["move_forward walk", 60], ["!move_forward walk", 80]]],
	"ressaltos, descer": [-1.0, [["move_back", 60], ["!move_back", 60]]],
	"ressaltos, parar": [-1.0, [["move_forward", 60], ["!", 50]]],
}

var _hero: Player
var _bones: Skeleton3D
var _on: bool = false
var _rows: Array[Dictionary] = []


func _ready() -> void:
	Settings.set_process_input(false)
	Session.reset()
	var arena: Arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	arena.spawns_waves = false
	get_tree().root.add_child.call_deferred(arena)
	await arena.ready
	get_tree().physics_frame.connect(HitStop.advance)
	_hero = arena.player
	_bones = _hero.visual.skeleton()
	_bones.skeleton_updated.connect(_note)
	for title: String in PLANS:
		var hill: Hill = Hill.new(PLANS[title][0])
		arena.add_child(hill)
		await get_tree().physics_frame
		_hero.respawn(Hill.TOP + Vector3(0.0, 0.1, 0.0))
		_hero.set_armed(true)
		_hero.visual.rotation.y = 0.0
		_rows.clear()
		for part: Array in PLANS[title][1]:
			_on = (part[0] as String).begins_with("!")
			_hold((part[0] as String).trim_prefix("!"))
			for i: int in part[1]:
				await get_tree().physics_frame
		_on = false
		_hold("")
		_tell(title)
		hill.queue_free()
		await get_tree().physics_frame
	get_tree().quit()


func _hold(keys: String) -> void:
	_hero.view_yaw = 0.0
	for key: String in KEYS:
		if key in keys.split(" "):
			Input.action_press(key)
		else:
			Input.action_release(key)


func _note() -> void:
	if not _on:
		return
	var row: Dictionary = {feet = [], over = [], y = _hero.global_position.y, v = _hero.velocity, hips = (_bones.global_transform * _bones.get_bone_global_pose(_bones.find_bone(&"hips"))).origin.y, down = _hero.is_on_floor()}
	for side: String in ["l", "r"]:
		var bone: int = _bones.find_bone("foot_" + side)
		var at: Vector3 = _bones.global_transform * _bones.get_bone_global_pose(bone).origin
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.7, at - Vector3.UP * 1.5, 1)
		var found: Dictionary = _bones.get_world_3d().direct_space_state.intersect_ray(ray)
		row.feet.append(at)
		row.over.append(at.y - found.position.y - _bones.get_bone_global_rest(bone).origin.y if not found.is_empty() else 0.0)
	_rows.append(row)


func _tell(title: String) -> void:
	var deep: float = 0.0
	var low_sum: float = 0.0
	var low_most: float = 0.0
	var slid: float = 0.0
	var held: int = 0
	var jerk: float = 0.0
	var air: int = 0
	for i: int in range(1, _rows.size()):
		var row: Dictionary = _rows[i]
		# the lower foot has to be on the ground: what it has under it is how much he floats
		var low: float = minf(row.over[0], row.over[1])
		deep = minf(deep, low)
		low_sum += maxf(low, 0.0)
		low_most = maxf(low_most, low)
		air += 0 if row.down else 1
		if i > 1:
			jerk = maxf(jerk, absf(row.hips - 2.0 * _rows[i - 1].hips + _rows[i - 2].hips))
		for f: int in 2:
			if row.over[f] < 0.035 and _rows[i - 1].over[f] < 0.035:
				slid += Vector2(row.feet[f].x - _rows[i - 1].feet[f].x, row.feet[f].z - _rows[i - 1].feet[f].z).length()
				held += 1
	print("%-26s enterra %3.0f cm | flutua media %4.1f pior %3.0f cm | desliza %4.0f cm/s | tranco do quadril %4.1f cm | fora do chao %d de %d | subiu %.1f m" % [title, -deep * 100.0, low_sum / _rows.size() * 100.0, low_most * 100.0, slid / maxi(held, 1) * 6000.0, jerk * 100.0, air, _rows.size(), _rows[-1].y - _rows[0].y])
