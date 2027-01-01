extends Node
## Measures the locomotion as the player gets it: reply to the keys, sliding feet and jumps of the pose. Headless, nothing is changed.
## Usage: godot --headless --fixed-fps 60 --path . -s res://tools/play.gd -- loco_probe [before] [flat] [loose] [stiff] [only=curva,volta] [class ...]
## stiff: the whole body leans as a board, and does not breathe.
## loose: without the feet that push to start and step to stop.
## where: also tells, for each 4 ticks, the clip, the speed of the body and how far and how high each foot goes.
## flat: without the feet that hold the ground in the turns. only: the parts with one of these words in the name.
## before: without the mix of the steps. Each part is done TIMES times, from another moment of the step, or else luck would decide.

const TIMES: int = 4

const KEYS: Array[String] = ["move_right", "move_left", "move_back", "move_forward", "walk", "attack", "dodge"]
const BONES: Array[String] = ["hips", "spine", "head", "arm_l", "fore_l", "arm_r", "fore_r", "leg_l", "shin_l", "leg_r", "shin_r"]
## name: [keys, ticks] in a row. "@x" is how far the stick goes. The numbers are taken from the part marked with "!".
const PLANS: Dictionary = {
	"parado": [["", 60], ["!", 120]],
	"correr reto": [["move_forward", 60], ["!move_forward", 90]],
	"andar reto": [["move_forward walk", 60], ["!move_forward walk", 90]],
	"analogico 50%": [["move_forward @0.5", 60], ["!move_forward @0.5", 90]],
	"analogico 60%": [["move_forward @0.6", 60], ["!move_forward @0.6", 90]],
	"controle 30%": [["move_forward @0.3", 60], ["!move_forward @0.3", 90]],
	"controle 80%": [["move_forward @0.8", 60], ["!move_forward @0.8", 90]],
	"controle solta devagar": [["move_forward", 60], ["!move_forward @0.7", 12], ["!move_forward @0.4", 12], ["!", 40]],
	"controle meia-volta 60%": [["move_forward @0.6", 60], ["!move_back @0.6", 60]],
	"controle circulo 60%": [["move_forward @0.6", 40], ["!move_forward move_right @0.42", 15], ["!move_right @0.6", 15], ["!move_right move_back @0.42", 15], ["!move_back @0.6", 15], ["!move_back move_left @0.42", 15], ["!move_left @0.6", 15]],
	"comecar a correr": [["", 60], ["!move_forward", 40]],
	"comecar a andar": [["", 60], ["!move_forward walk", 40]],
	"parar de correr": [["move_forward", 67], ["!", 50]],
	"parar de andar": [["move_forward walk", 67], ["!", 40]],
	"andar para correr": [["move_forward walk", 60], ["!move_forward", 40]],
	"correr para andar": [["move_forward", 60], ["!move_forward walk", 40]],
	"curva 45": [["move_forward", 60], ["!move_forward move_right", 50]],
	"curva 90": [["move_forward", 60], ["!move_right", 50]],
	"curva 135": [["move_forward", 60], ["!move_right move_back", 60]],
	"meia-volta 180": [["move_forward", 60], ["!move_back", 60]],
	"parado para tras": [["", 60], ["!move_back", 60]],
	"W apertado e solto": [["", 40], ["!move_forward", 8], ["!", 8], ["!move_forward", 8], ["!", 8], ["!move_forward", 8], ["!", 8], ["!move_forward", 8], ["!", 8]],
	"W e S": [["move_forward", 40], ["!move_back", 14], ["!move_forward", 14], ["!move_back", 14], ["!move_forward", 14]],
	"A e D": [["move_left", 40], ["!move_right", 14], ["!move_left", 14], ["!move_right", 14], ["!move_left", 14]],
	"circulo WASD": [["move_forward", 40], ["!move_forward move_right", 15], ["!move_right", 15], ["!move_right move_back", 15], ["!move_back", 15], ["!move_back move_left", 15], ["!move_left", 15], ["!move_left move_forward", 15], ["!move_forward", 15]],
	"golpe correndo": [["move_forward", 60], ["!move_forward attack", 2], ["!move_forward", 60]],
	"esquiva na virada": [["move_forward", 60], ["!move_back", 5], ["!move_back dodge", 2], ["!move_back", 50]],
}

var _arena: Arena
var _hero: Player
var _bones: Skeleton3D
var _rows: Array[Dictionary] = []
var _marked: bool = false
var _slid: float = 0.0
var _held: int = 0
var _worst: float = 0.0
var _jump: float = 0.0
var _where: String = ""
var _tells_where: bool = false


func _ready() -> void:
	Settings.set_process_input(false)
	Session.reset()
	_arena = (load("res://scenes/areas/arena.tscn") as PackedScene).instantiate()
	_arena.spawns_waves = false
	get_tree().root.add_child.call_deferred(_arena)
	await _arena.ready
	get_tree().physics_frame.connect(HitStop.advance)
	_hero = _arena.player
	_arena.add_child(LongFloor.new())
	var names: PackedStringArray = OS.get_cmdline_user_args().slice(1)
	var is_before: bool = names.has("before")
	if is_before:
		names.remove_at(names.find("before"))
	var is_loose: bool = names.has("loose")
	if is_loose:
		names.remove_at(names.find("loose"))
	var is_stiff: bool = names.has("stiff")
	if is_stiff:
		names.remove_at(names.find("stiff"))
	_tells_where = names.has("where")
	if _tells_where:
		names.remove_at(names.find("where"))
	var is_flat: bool = names.has("flat")
	if is_flat:
		names.remove_at(names.find("flat"))
	var only: PackedStringArray = []
	for name_given: String in names.duplicate():
		if name_given.begins_with("only="):
			only = name_given.substr(5).split(",")
			names.remove_at(names.find(name_given))
	for id: String in names if not names.is_empty() else PackedStringArray(["warrior"]):
		_hero.become(load("res://data/classes/%s.tres" % id) as HeroClass)
		if is_before:
			_hero.hero.blends_steps = false
			_hero.visual.blend_steps(false)
		if is_stiff:
			_hero.hero.leans_in_parts = false
			_hero.visual.lean_in_parts(false)
		if is_loose:
			_hero.hero.starts_on_foot = false
			_hero.visual.start_on_foot(false)
		if is_flat:
			_hero.hero.turns_on_foot = false
			_hero.visual.turn_on_foot(false)
		_bones = _hero.visual.skeleton()
		_bones.skeleton_updated.connect(_note)
		print("CLASSE ", id)
		for plan: String in PLANS:
			if not only.is_empty() and not Array(only).any(func(word: String) -> bool: return word in plan):
				continue
			_clear()
			for i: int in TIMES:
				await _film(plan, PLANS[plan], i)
		if only.is_empty() or "mira" in only:
			await _turns_to_lock()
		_bones.skeleton_updated.disconnect(_note)
	get_tree().quit()


func _hold(keys: String) -> void:
	var push: float = 1.0
	for word: String in keys.split(" "):
		if word.begins_with("@"):
			push = float(word.substr(1))
	for key: String in KEYS:
		if key in keys.trim_prefix("!").split(" "):
			Input.action_press(key, push if key.begins_with("move") else 1.0)
		else:
			Input.action_release(key)


func _clear() -> void:
	_slid = 0.0
	_held = 0
	_worst = 0.0
	_jump = 0.0


func _film(title: String, plan: Array, time: int) -> void:
	_hero.respawn(LongFloor.TOP + Vector3(0.0, 0.05, 0.0))
	_hero.set_armed(true)
	_hero.visual.rotation.y = 0.0
	_hero.view_yaw = 0.0
	_rows.clear()
	var last: String = ""
	for part: Array in plan:
		_marked = (part[0] as String).begins_with("!")
		_hold(part[0])
		if _marked:
			last = part[0]
		await _ticks(part[1] + (time * 5 if part == plan[0] else 0))
	_marked = false
	_hold("")
	_tell(title, last, time == TIMES - 1)


## Standing, with an enemy locked that is behind him.
func _turns_to_lock() -> void:
	var enemy: Enemy = Arena.THIEF.instantiate()
	enemy.setup(_hero, _arena.director, _arena.effects, 1.0, 0.0)
	enemy.position = LongFloor.TOP + Vector3(0.0, 0.05, -4.0)
	_arena.get_node("Enemies").add_child(enemy)
	enemy.health.setup(1000000)
	await _ticks(5)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	_hero.respawn(LongFloor.TOP + Vector3(0.0, 0.05, 0.0))
	_hero.set_armed(true)
	_hero.visual.rotation.y = PI * 0.95
	await _ticks(60)
	_hero._lock(enemy)
	_rows.clear()
	_clear()
	_marked = true
	await _ticks(50)
	_tell("mira travada: girar parado", "")
	for way: String in ["move_right", "move_back"]:
		_hero.respawn(LongFloor.TOP + Vector3(0.0, 0.05, 0.0))
		_hero.set_armed(true)
		_hero._lock(enemy)
		_hold(way)
		await _ticks(40)
		_rows.clear()
		_clear()
		_marked = true
		await _ticks(40)
		_tell("mira travada: " + way, way)
	_hold("")
	_hero._toggle_lock()
	enemy.queue_free()


func _ticks(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


## The modifiers only exist in the pose while this signal goes out.
func _note() -> void:
	var place: Transform3D = _hero.global_transform * _hero.visual.transform
	var body: Transform3D = _hero.visual.global_transform.affine_inverse() * _bones.global_transform
	var row: Dictionary = {on = _marked, clip = _hero.visual.current_clip(), v = Vector3(_hero.velocity.x, 0.0, _hero.velocity.z), yaw = _hero.visual.rotation.y, feet = [], low = [], turns = [], state = _hero.state}
	for side: String in ["l", "r"]:
		var bone: int = _bones.find_bone("foot_" + side)
		var at: Vector3 = place * body * _bones.get_bone_global_pose(bone).origin
		row.feet.append(at)
		row.low.append(at.y - _hero.global_position.y - _bones.get_bone_global_rest(bone).origin.y)
	for bone: String in BONES:
		row.turns.append(_bones.get_bone_pose_rotation(_bones.find_bone(bone)))
	_rows.append(row)


func _tell(title: String, last: String, is_last: bool = true) -> void:
	var goal: Vector3 = Vector3.ZERO
	for way: Array in [["move_right", Vector3.RIGHT], ["move_left", Vector3.LEFT], ["move_back", Vector3.BACK], ["move_forward", Vector3.FORWARD]]:
		if way[0] in last.trim_prefix("!").split(" "):
			goal += way[1]
	goal = goal.normalized()
	var from: int = -1
	var clips: Array[String] = []
	var starts: int = -1
	var full: int = -1
	var turned: int = -1
	var spin: float = 0.0
	var deep: float = INF
	for i: int in range(1, _rows.size()):
		var row: Dictionary = _rows[i]
		var old: Dictionary = _rows[i - 1]
		if not row.on:
			continue
		if from < 0:
			from = i
		var t: int = i - from
		if clips.is_empty() or clips[-1].get_slice("@", 0) != row.clip:
			clips.append("%s@%d" % [row.clip, t])
		for f: int in 2:
			deep = minf(deep, row.low[f])
			if row.low[f] < 0.035 and old.low[f] < 0.035:
				var way: Vector3 = row.feet[f] - old.feet[f]
				way.y = 0.0
				_slid += way.length()
				_held += 1
				_worst = maxf(_worst, way.length() * 60.0)
		for b: int in BONES.size():
			var turn: float = rad_to_deg((row.turns[b] as Quaternion).normalized().angle_to((old.turns[b] as Quaternion).normalized()))
			if turn > _jump:
				_jump = turn
				_where = "%s t%d" % [BONES[b], t]
		spin = maxf(spin, absf(rad_to_deg(angle_difference(old.yaw, row.yaw))) * 60.0)
		if goal != Vector3.ZERO:
			var along: float = (row.v as Vector3).dot(goal)
			if starts < 0 and along > 0.3:
				starts = t
			if full < 0 and along > 5.4:
				full = t
			if turned < 0 and absf(angle_difference(row.yaw, ViewMath.facing_yaw(goal))) < 0.09:
				turned = t
	if _tells_where:
		_tell_where(from)
	if not is_last:
		return
	var parts: int = TIMES if not title.begins_with("mira") else 1
	print("%-28s pe no chao desliza %4.0f cm/s (pior %4.0f, total %3.0f cm) | maior giro num tique %5.1f g (%s) | giro do corpo %4.0f g/s | anda na direcao t%d, 90%% t%d, de frente t%d | pe mais fundo %.0f cm | %s" % [title, _slid / maxi(_held, 1) * 6000.0, _worst * 100.0, _slid * 100.0 / parts, _jump, _where, spin, starts, full, turned, deep * 100.0, " ".join(clips)])


func _tell_where(from: int) -> void:
	for i: int in range(maxi(from, 1), _rows.size(), 4):
		var line: String = "  t%02d %-14s v %4.1f |" % [i - from, _rows[i].clip, (_rows[i].v as Vector3).length()]
		for f: int in 2:
			var slid: float = 0.0
			for j: int in range(i, mini(i + 4, _rows.size())):
				if _rows[j].low[f] < 0.035 and _rows[j - 1].low[f] < 0.035:
					var way: Vector3 = _rows[j].feet[f] - _rows[j - 1].feet[f]
					slid += Vector2(way.x, way.z).length()
			line += "  %s %4.1f cm alto %4.1f" % ["le"[f], slid * 100.0, _rows[i].low[f] * 100.0]
		print(line)
