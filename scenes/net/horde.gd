class_name Horde
extends Node
## The enemies of the match, in the computer of a player. The server says who they are and what they do; here they are seen, and here they strike this hero.

var company: Company
var arena: Arena

## The pack is in the map.
var _is_fighting: bool = false
var _enemies: Dictionary[int, GuestEnemy] = {}


func _ready() -> void:
	Net.foes_told.connect(_on_told)
	Net.foes_moved.connect(_on_moved)


func enemy_of(number: int) -> GuestEnemy:
	var enemy: Variant = _enemies.get(number)
	return enemy as GuestEnemy if is_instance_valid(enemy) else null


func _on_told(all: Array) -> void:
	# In the square there is nobody to fight, and a new hunt starts with a new count.
	if arena.is_away():
		_enemies.clear()
		_is_fighting = false
		return
	for news: Array in all:
		match int(news[0]):
			FoeNews.Kind.BORN:
				_bear(news)
			FoeNews.Kind.ACT:
				var enemy: GuestEnemy = enemy_of(news[1])
				if enemy != null:
					enemy.hear_act(news)
			FoeNews.Kind.STRUCK:
				_show_blow(news[1], news[2])
			FoeNews.Kind.WAVE:
				_show_wave(news[1], news[2])


func _bear(news: Array) -> void:
	if enemy_of(news[1]) != null:
		return
	var enemy: GuestEnemy = GuestEnemy.make(HuntHost.KINDS[news[2]], news)
	enemy.setup(arena.player, arena.director, arena.effects, 1.0, news[8])
	enemy.spoke.connect(arena.enemy_spoke.emit)
	enemy.struck.connect(func(hit: Hit, is_parried: bool) -> void: Net.claim_blow(FoeNews.from_hit(enemy.number, hit, is_parried, arena.player.global_position)))
	_enemies[enemy.number] = enemy
	arena.take_guest(enemy)


func _show_wave(wave: int, is_here: bool) -> void:
	var was_here: bool = _is_fighting and arena.wave == wave
	_is_fighting = is_here
	arena.wave = wave
	arena.note = &""
	if is_here:
		arena.effects.play(&"wave")
		arena.wave_started.emit(wave)
	elif was_here:
		arena.effects.play(&"wave_clear")
		arena.wave_cleared.emit(wave)


func _show_blow(number: int, blow: PackedFloat32Array) -> void:
	var enemy: GuestEnemy = enemy_of(int(blow[0]))
	if enemy == null:
		return
	var by: GuestHero = company.hero_of(number)
	enemy.show_blow(FoeNews.to_hit(blow), by.status if by != null else null, arena.player.status)


func _on_moved(time: float, places: PackedFloat32Array) -> void:
	if arena.is_away():
		return
	for i: int in range(0, places.size() - FoeNews.PLACE + 1, FoeNews.PLACE):
		var enemy: GuestEnemy = enemy_of(int(places[i]))
		if enemy != null:
			enemy.hear(time, Vector3(places[i + 1], places[i + 2], places[i + 3]), places[i + 4], int(places[i + 5]))
