extends Node
## Films what the items of the warrior do, one after the other, with the name of each one.
## Usage: tools/film.sh [--write-movie build/x.avi] -- powers_film [only=rose,steel] [stills=6]
## Parts: rose, mourning, oath, eagle, steel, dragon, heart, sun, seal. Pictures: build/captures/gf_<part>_*.png, for tools/sheet.ps1.

const START: Vector3 = Vector3(-30.5, 2.6, 2.5)
const AHEAD: Vector3 = Vector3.RIGHT
const SIDE: Vector3 = Vector3.BACK

var _main: Node
var _hero: Player
var _arena: Arena
var _eye: Camera3D = Camera3D.new()
var _label: Label = Label.new()
var _under: Label = Label.new()
var _pack: Array[Enemy] = []
var _from: Vector3 = Vector3(-5.2, 3.6, 3.4)
var _place: Vector3 = START
var _part: String = ""
var _every: int = 0
var _tick: int = 0
var _shot: int = 0


func _option(name: String, otherwise: String) -> String:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with(name + "="):
			return word.trim_prefix(name + "=")
	return otherwise


func _ready() -> void:
	process_priority = 1000
	seed(7)
	DirAccess.make_dir_recursive_absolute("res://build/captures")
	Session.is_saving = false
	Session.reset()
	Session.choose(Session.CLASSES[0])
	_main = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	_arena = _main.get_node("World/Arena") as Arena
	_arena.spawns_waves = false
	_main.set("starts_in_menu", false)
	get_tree().root.add_child(_main)
	(_main.get_node("GUI") as CanvasLayer).visible = false
	_hero = _main.get("player") as Player
	add_child(_eye)
	_eye.fov = 44.0
	_eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	for row: Array in [[_label, 24, 50, Color(1.0, 0.86, 0.55)], [_under, 90, 31, Color(0.93, 0.92, 0.88)]]:
		var label: Label = row[0]
		label.position = Vector2(36, row[1])
		label.add_theme_font_size_override(&"font_size", row[2])
		label.add_theme_color_override(&"font_color", row[3])
		label.add_theme_constant_override(&"outline_size", 12)
		label.add_theme_color_override(&"font_outline_color", Color.BLACK)
		layer.add_child(label)
	_hero.global_position = START
	_hero.reset_physics_interpolation()
	await _go(30)
	_hero.set_armed(true)
	var wanted: PackedStringArray = _option("only", "rose,mourning,oath,eagle,steel,dragon,heart,sun,seal").split(",")
	_every = int(_option("stills", "0"))
	for part: String in wanted:
		_part = part
		_tick = 0
		_shot = 0
		await call("_film_" + part)
	get_tree().quit()


func _process(_delta: float) -> void:
	if _hero == null:
		return
	# The camera keeps still over the place of the fight, so that what flies is seen.
	_place = _place.lerp(_hero.get_global_transform_interpolated().origin.lerp(START, 0.35), 0.06)
	_eye.look_at_from_position(_place + (AHEAD * _from.x + SIDE * _from.z + Vector3.UP * _from.y) * 0.86, _place + AHEAD * 1.9 + Vector3.UP * 0.85)
	_eye.h_offset = 0.0
	if not _eye.current:
		_eye.make_current()


func _go(ticks: int) -> void:
	for i: int in ticks:
		get_tree().paused = false
		(_main.get("camera_rig") as Node).set("_yaw", deg_to_rad(-90.0))
		await get_tree().physics_frame
		_tick += 1
		if _every > 0 and _part != "" and _tick % _every == 0:
			await RenderingServer.frame_post_draw
			get_tree().root.get_texture().get_image().save_png("res://build/captures/gf_%s_%03d.png" % [_part, _shot])
			_shot += 1


func _tap(action: StringName) -> void:
	for is_pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		if is_pressed:
			await _go(1)


func _begin(title: String, about: String, worn: Array[StringName], armor_set: int, places: Array[Vector2], camera: Vector3 = Vector3(-5.2, 3.6, 3.4)) -> void:
	_label.text = title
	_under.text = about
	_from = camera
	Session.reset()
	Session.choose(Session.CLASSES[0])
	_wear(&"sword_balanced")
	for slot: ItemData.Slot in ItemData.PIECES:
		Session.inventory.equipped[slot] = ItemInstance.new(Session.CATALOG.piece(maxi(armor_set, 0), slot), Rarity.EPIC, 60)
	for id: StringName in worn:
		_wear(id)
	Session.stats_changed.emit()
	for old: Variant in _pack:
		if is_instance_valid(old):
			(old as Node).queue_free()
	_pack.clear()
	_hero.respawn(START)
	_hero.turn_at_once(AHEAD)
	_hero.set_armed(true)
	_arena.effects.scars.clear()
	for place: Vector2 in places:
		var enemy: Enemy = Arena.THIEF.instantiate()
		enemy.data = enemy.data.duplicate()
		enemy.data.temper = null
		enemy.setup(_hero, _arena.director, _arena.effects, 1.0, 0.0)
		enemy.position = START + AHEAD * place.x + SIDE * place.y
		_arena.get_node("Enemies").add_child(enemy)
		enemy.health.setup(99999)
		_pack.append(enemy)
	await _go(1)
	for enemy: Enemy in _pack:
		enemy.call(&"_change_state", Enemy.State.CHASE)
	# They look, and nobody strikes.
	_arena.director.set("_wait_ticks", 1000000)
	for enemy: Enemy in _pack:
		enemy.data.speed = 0.0
	_place = START
	await _go(75)


func _wear(id: StringName) -> void:
	var data: ItemData = Session.CATALOG.find(id)
	var place: int = data.slot
	if data.slot == ItemData.Slot.AMULET and Session.inventory.equipped[place] != null:
		place = Inventory.SECOND_AMULET
	Session.inventory.equipped[place] = ItemInstance.new(data, data.highest, 120 if data.slot == ItemData.Slot.WEAPON else 0)


func _combo() -> void:
	for blow: int in 3:
		await _tap(&"attack")
		await _go(27 if blow < 2 else 34)


func _film_rose() -> void:
	await _begin("Rosa do Cadafalso", "O 3º golpe crava o espinho. A próxima habilidade o estoura.", [GearPowers.ROSE], -1, [Vector2(2.1, 0.0), Vector2(3.6, 1.2), Vector2(3.5, -1.4)])
	await _combo()
	await _go(40)
	await _tap(&"skill_2")
	await _go(120)


func _film_mourning() -> void:
	await _begin("Luto das Pontes", "O 3º golpe racha o chão por 6 m.", [GearPowers.MOURNING], -1, [Vector2(2.1, 0.0), Vector2(4.4, 0.3), Vector2(6.2, -0.2)], Vector3(-4.6, 4.2, 4.4))
	await _combo()
	await _go(130)


func _film_oath() -> void:
	await _begin("Juramento de Cinzamar", "Q, E e F em até 12 s acendem a lâmina: 3 cortes de cinza.", [GearPowers.OATH], -1, [Vector2(5.2, 0.0), Vector2(6.0, 1.3), Vector2(6.2, -1.2)], Vector3(-4.6, 3.4, 4.6))
	for skill: StringName in [&"spin", &"skill_2", &"skill_3"]:
		await _tap(skill)
		await _go(88)
	_hero.global_position = START
	_hero.turn_at_once(AHEAD)
	_hero.reset_physics_interpolation()
	await _go(35)
	await _combo()
	await _go(70)


func _film_eagle() -> void:
	await _begin("Set Águia: Empalar", "O corpo arremessado abre Brecha em até 3 inimigos.", [], ItemData.ArmorSet.EAGLE, [Vector2(2.2, 0.0), Vector2(5.4, 0.3), Vector2(6.8, -0.5), Vector2(8.2, 0.4)], Vector3(-3.8, 3.4, 5.4))
	await _tap(&"skill_3")
	await _go(170)


func _film_steel() -> void:
	await _begin("Set Aço e Ouro: Golpe Atordoante", "Cada golpe recebido no preparo volta na pancada.", [], ItemData.ArmorSet.STEEL, [Vector2(2.2, 0.0), Vector2(2.9, 1.6), Vector2(2.9, -1.6)], Vector3(-4.6, 3.3, 4.4))
	await _tap(&"skill_2")
	await _go(5)
	for i: int in 3:
		_hero.hurtbox.invulnerable = false
		_hero.hurtbox.take(Hit.new(60, -AHEAD, 2.0, true))
		await _go(GearPowers.SLAM_SAFE_TICKS + 1)
	await _go(130)


func _film_dragon() -> void:
	await _begin("Set Dragão: Queda da Coroa", "5 fendas de brasa. Um segundo depois, explodem.", [], ItemData.ArmorSet.DRAGON, [Vector2(4.0, 0.0), Vector2(5.0, 2.4), Vector2(5.0, -2.4), Vector2(1.0, 3.0), Vector2(1.0, -3.0)], Vector3(-7.4, 5.8, 2.0))
	await _tap(&"skill_4")
	await _go(250)


func _film_heart() -> void:
	await _begin("Coração de Varda", "Um crítico marca o inimigo. A próxima habilidade nele é crítica.", [GearPowers.HEART, GearPowers.TEAR], -1, [Vector2(2.1, 0.0)], Vector3(-3.4, 2.8, 3.8))
	Session.level = 30
	Session.build.points[Build.Path.EXECUTIONER] = 10
	var lucky: int = 1
	seed(lucky)
	while randf() > 0.02:
		lucky += 1
		seed(lucky)
	for blow: int in 9:
		await _tap(&"attack")
		# Luck is chosen here, or the film would wait for it.
		for i: int in 30:
			seed(lucky)
			await _go(1)
		if _hero.gear.marked != null:
			break
	await _go(60)
	await _tap(&"skill_2")
	await _go(100)


func _film_sun() -> void:
	await _begin("Sol debaixo da Terra", "Fechar uma Brecha abre outra no inimigo mais próximo.", [GearPowers.SUN], -1, [Vector2(2.4, 0.0), Vector2(6.8, -2.4)], Vector3(-4.6, 3.8, 4.8))
	await _tap(&"skill_2")
	await _go(75)
	await _tap(&"skill_4")
	await _go(170)


func _film_seal() -> void:
	await _begin("Selo do Despenseiro e Voto de Sal Negro", "A poção dá Escudo. Com Escudo, golpe comum não derruba.", [GearPowers.SEAL, GearPowers.VOW], -1, [Vector2(2.2, 0.0)], Vector3(-4.0, 2.9, 4.2))
	_hero.health.health = 200
	await _tap(&"potion")
	await _go(80)
	var hit: Hit = Hit.new(20, -AHEAD, 3.0, true)
	hit.is_common = true
	_hero.hurtbox.invulnerable = false
	_hero.hurtbox.take(hit)
	await _go(70)
