class_name GroupTrial
extends Node
## Test of the group, alone: the game with an ally that is not played by anybody, enemies that last, and keys to change everything.
## Usage: Crownfall.exe -- --group [--algoz], or the build with the feature "group_test". Nothing is saved.

enum Foes { PACK, HEAVY, BOSS }

const HEROES: Array[int] = [0, 5, 1]
const LIFE: Dictionary[Foes, float] = {Foes.PACK: 7.0, Foes.HEAVY: 3.0, Foes.BOSS: 1.0}
const GUARD: BuffData = preload("res://data/buffs/guard.tres")
const MIGHT: BuffData = preload("res://data/buffs/might.tres")
const HASTE: BuffData = preload("res://data/buffs/haste.tres")
const MEND: BuffData = preload("res://data/buffs/mend.tres")
const RETURN_TICKS: int = 150
## The open floor of the hall.
const PLACE: Vector3 = Vector3(-30.5, 2.6, 2.5)

var arena: Arena
var hud: Hud
var ally: AllyHero
var foes: Foes = Foes.PACK
var foes_strike: bool = true
## A class that is not in the choice yet: it is tried here, by the side of a Guerreiro that strikes too.
var guest: HeroClass

var _plate: AllyPlate
var _list: Label = Label.new()
var _empty_ticks: int = 0


static func is_wanted() -> bool:
	return OS.has_feature("group_test") or OS.get_cmdline_user_args().has("--group")


func _ready() -> void:
	Session.is_saving = false
	Session.store.folder = "user://trial_saves"
	arena.spawns_waves = false
	_list.position = Vector2(48.0, 300.0)
	_list.add_theme_font_size_override(&"font_size", 22)
	_list.add_theme_constant_override(&"outline_size", 7)
	_list.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	hud.add_child(_list)
	arena.player.died.connect(func() -> void: get_tree().create_timer(3.2, false).timeout.connect(_start))
	if guest != null:
		Session.choose(guest)
		set_ally(true)
	else:
		take_class(HEROES[1] if OS.get_cmdline_user_args().has("--algoz") else HEROES[0])
	_start()


func _start() -> void:
	arena.player.respawn(PLACE)
	arena.player.visual.rotation.y = -PI * 0.5
	if ally != null:
		ally.respawn(PLACE + Vector3(-0.6, 0.0, 3.2))
	call_foes()


## The other one of the two classes goes to the ally.
func take_class(index: int) -> void:
	Session.choose(Session.CLASSES[index])
	arena.player.skill_ticks.fill(0)
	set_ally(true)
	_write()


func set_ally(is_here: bool) -> void:
	if ally != null:
		ally.queue_free()
		_plate.queue_free()
		ally = null
	if is_here:
		var kind: HeroClass = Session.CLASSES[HEROES[1] if Session.hero == Session.CLASSES[HEROES[0]] else HEROES[0]]
		ally = AllyHero.make(kind, arena.player, arena.effects)
		ally.strikes = guest != null
		ally.position = arena.player.global_position + Vector3(-0.6, 0.0, 3.2)
		arena.add_child(ally)
		ally.visual.rotation.y = arena.player.visual.rotation.y
		_plate = AllyPlate.new(ally.status, kind, tr(&"TRIAL_ALLY_NAME") % tr(kind.name_key))
		_plate.position = Vector2(40.0, 164.0)
		hud.add_child(_plate)
	_write()


func call_foes() -> void:
	for old: Node in get_tree().get_nodes_in_group(&"enemies"):
		old.remove_from_group(&"enemies")
		old.queue_free()
	var kinds: Array[PackedScene] = [Arena.THIEF, Arena.THIEF, Arena.THIEF]
	if foes == Foes.HEAVY:
		kinds = [Arena.GUARDIAN]
	elif foes == Foes.BOSS:
		kinds = [Arena.KING]
	for i: int in kinds.size():
		var enemy: Enemy = kinds[i].instantiate()
		enemy.setup(arena.player, arena.director, arena.effects, LIFE[foes], 1.0 if foes_strike else 0.0)
		enemy.position = PLACE + Vector3(5.5 if foes != Foes.BOSS else 7.0, 0.0, (i - (kinds.size() - 1) * 0.5) * 1.6)
		arena.get_node(^"Enemies").add_child(enemy)
		if enemy is King:
			arena.boss_came.emit(enemy)
	_empty_ticks = 0


func _physics_process(_delta: float) -> void:
	if arena.alive_enemies() > 0:
		return
	_empty_ticks += 1
	if _empty_ticks > RETURN_TICKS and not arena.player.is_dead():
		call_foes()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	match (event as InputEventKey).keycode:
		KEY_F1:
			take_class(HEROES[(HEROES.find(Session.CLASSES.find(Session.hero)) + 1) % HEROES.size()])
		KEY_F2:
			foes = ((foes + 1) % Foes.size()) as Foes
			call_foes()
		KEY_F3:
			if ally != null:
				ally.open_now()
		KEY_F4:
			set_ally(ally == null)
		KEY_F5:
			arena.player.status.clear()
			if ally != null:
				ally.status.clear()
			arena.player.status.share(GUARD)
		KEY_F6:
			foes_strike = not foes_strike
			call_foes()
		KEY_F7:
			arena.player.skill_ticks.fill(0)
		KEY_F9:
			arena.player.status.share(MIGHT)
		KEY_F10:
			arena.player.status.share(HASTE)
		KEY_F11:
			_wound()
			arena.player.status.share(MEND)
		KEY_F8:
			_list.visible = not _list.visible
	_write()


## Somebody whole has nothing to heal: both lose a part first, and the limit of the healing begins again.
func _wound() -> void:
	for one: StatusComponent in arena.player.status.allies_near():
		one.clear_mended()
		one.health.health = roundi(one.health.max_health * 0.55)
		one.health.changed.emit(one.health.health, one.health.max_health)


func _write() -> void:
	_list.text = "\n".join([
		tr(&"TRIAL_TITLE"), use_of(Session.hero), "",
		tr(&"TRIAL_CLASS") % tr(Session.hero.name_key), tr(&"TRIAL_FOES") % tr([&"TRIAL_PACK", &"TRIAL_HEAVY", &"TRIAL_BOSS"][foes]),
		tr(&"TRIAL_ALLY"), tr(&"TRIAL_ALONE") % tr(&"TRIAL_YES" if ally != null else &"TRIAL_NO"), tr(&"TRIAL_GUARD"), tr(&"TRIAL_MIGHT"), tr(&"TRIAL_HASTE"), tr(&"TRIAL_MEND"),
		tr(&"TRIAL_CALM") % tr(&"TRIAL_YES" if foes_strike else &"TRIAL_NO"), tr(&"TRIAL_READY"), tr(&"TRIAL_HIDE")])


## Which keys open, close and give the guard, from the blows of the class and the keys of this device.
static func use_of(hero: HeroClass) -> String:
	var open: Array[String] = []
	var close: Array[String] = []
	var guard: String = ""
	var skills: Array[AttackData] = hero.skills()
	for i: int in skills.size():
		var key: String = Settings.key_or_button(Player.SKILLS[i])
		# An ability in two halves closes with the second one.
		var blow: AttackData = skills[i]
		while blow != null:
			if blow.breach == AttackData.BreachUse.OPENS and not open.has(key):
				open.append(key)
			elif blow.breach == AttackData.BreachUse.CLOSES and not close.has(key):
				close.append(key)
			if blow.gives == GUARD:
				guard = key
			blow = blow.follow
	var pair: String = TranslationServer.translate(&"TRIAL_AND")
	return TranslationServer.translate(&"TRIAL_USE").format({"open": pair % open if open.size() == 2 else ", ".join(open), "close": pair % close if close.size() == 2 else ", ".join(close), "guard": guard})
