class_name Secrets
extends Node3D
## What the open world hides. Nothing of this is on the map: crows in circles, smoke over the trees or blood on the ground lead to it.
## Most times the crows show a grave, the smoke a cursed bell and the blood the Scavenger, but any of them may end in a chest, alone or in a trap.
## Each way out draws other places.

signal found

enum Sign { CROWS, SMOKE, BLOOD }
enum Kind { TOMB, BELL, SCAVENGER, CHEST, TRAP }

## Glades without a trunk within some 8 m, out of sight of the road and away from the packs, the battles, the herds and the fires (tools/secret_places.gd).
const PLACES: PackedVector2Array = [Vector2(-20.0, 524.0), Vector2(52.0, 559.0), Vector2(87.0, 589.0), Vector2(-138.0, 624.0), Vector2(-90.0, 747.0),
	Vector2(-50.0, 775.0), Vector2(17.0, 795.0), Vector2(67.0, 795.0), Vector2(-120.0, 815.0), Vector2(102.0, 860.0),
	Vector2(-30.0, 870.0), Vector2(-105.0, 870.0), Vector2(37.0, 908.0), Vector2(102.0, 908.0)]
const DRAWN: Array[Kind] = [Kind.TOMB, Kind.BELL, Kind.SCAVENGER, Kind.CHEST, Kind.TRAP]
const OWN_SIGN: Dictionary[Kind, Sign] = {Kind.TOMB: Sign.CROWS, Kind.BELL: Sign.SMOKE, Kind.SCAVENGER: Sign.BLOOD}
## The crows leave when the hero is this near.
const SCARES: float = 15.0
const SMOKE_SHADER: Shader = preload("res://scenes/areas/world/secrets/smoke_column.gdshader")
const SMOKE_SIZE: Vector2 = Vector2(22.0, 44.0)
const SMOKE_SEEN: float = 320.0
const SMOKE_ENDS: float = 5.0
## After a fight, sometimes, the Scavenger comes for who fell, and not again before this long.
const COMES_CHANCE: float = 0.4
const COMES_WAIT: float = 240.0
const COMES_AFTER: float = 5.0
const COMES_FROM: float = 26.0

var sites: Array[SecretSite] = []
var near: StringName = &""
var count: int = 0
## The one that comes after a fight. Null: none.
var visitor: Scavenger

var _world: OpenWorld
var _player: Player
var _arena: Arena
var _hud: Hud
var _battles: Battles
var _signs: Dictionary[SecretSite, Node3D] = {}
var _rests: float = 0.0
var _coming: float = -1.0
var _bodies_at: Vector3
var _was_over: bool = false


func begin(world: OpenWorld, player: Player, arena: Arena, hud: Hud, battles: Battles) -> void:
	_world = world
	_player = player
	_arena = arena
	_hud = hud
	_battles = battles
	var road: PackedVector2Array = (load("res://assets/map/world/road.res") as Curve2D).get_baked_points()
	for one: Array in draw(OS.get_cmdline_user_args().has("--segredos")):
		place(_make(one[0]), one[1], one[2], road)


func place(site: SecretSite, kind: Sign, at: Vector2, road: PackedVector2Array) -> void:
	site.settle(_world, _player, _arena, _hud, at)
	site.done.connect(_on_done)
	add_child(site)
	if site is ScavengerSite:
		(site as ScavengerSite).came.connect(_listen)
	sites.append(site)
	_signs[site] = _make_sign(kind, site, road)


## [what it is, what shows it, where], five for each way out. is_trial: the places nearest to the gate.
static func draw(is_trial: bool = false) -> Array[Array]:
	var places: Array = Array(PLACES)
	if is_trial:
		places.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(OpenWorld.START) < b.distance_to(OpenWorld.START))
		places.resize(DRAWN.size())
	else:
		places.shuffle()
		# the Scavenger never waits where the hero comes into the valley
		var thief: int = DRAWN.find(Kind.SCAVENGER)
		if (places[thief] as Vector2).distance_to(OpenWorld.START) < ScavengerSite.COMES + 10.0:
			var far: int = DRAWN.size()
			var near: Vector2 = places[thief]
			places[thief] = places[far]
			places[far] = near
	var drawn: Array[Array] = []
	for i: int in DRAWN.size():
		var kind: Kind = DRAWN[i]
		drawn.append([kind, OWN_SIGN.get(kind, Sign.values().pick_random()), places[i]])
	return drawn


static func _make(kind: Kind) -> SecretSite:
	match kind:
		Kind.TOMB:
			var tomb: TombSite = TombSite.new()
			tomb.hero = Session.find_class(FallenHero.CLASSES.pick_random())
			# read now, behind the curtain, and shown by Rehearsal
			tomb.body = tomb.hero.model
			FallenHero.next = tomb.hero
			return tomb
		Kind.BELL:
			return BellSite.new()
		Kind.SCAVENGER:
			return ScavengerSite.new()
	var chest: ChestSite = ChestSite.new()
	chest.is_trap = kind == Kind.TRAP
	return chest


func _make_sign(kind: Sign, site: SecretSite, road: PackedVector2Array) -> Node3D:
	match kind:
		Sign.CROWS:
			var crows: CrowRing = CrowRing.new()
			crows.player = _player
			add_child(crows)
			crows.global_position = site.global_position
			return crows
		Sign.SMOKE:
			var smoke: MeshInstance3D = smoke_column()
			add_child(smoke)
			smoke.global_position = site.global_position + Vector3.UP * 0.4
			return smoke
	var blood: BloodTrail = BloodTrail.new()
	add_child(blood)
	blood.lay(_world, site.at, road)
	return blood


## Thin and dark at the foot, wide over the trees, and carried by the wind.
static func smoke_column() -> MeshInstance3D:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SMOKE_SHADER
	paint.set_shader_parameter(&"noise", Vfx.NOISE)
	paint.set_shader_parameter(&"seed", randf())
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = SMOKE_SIZE
	sheet.center_offset.y = SMOKE_SIZE.y * 0.5
	var smoke: MeshInstance3D = MeshInstance3D.new()
	smoke.mesh = sheet
	smoke.material_override = paint
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# it turns to the camera
	smoke.custom_aabb = AABB(Vector3(-SMOKE_SIZE.x, 0.0, -SMOKE_SIZE.x), Vector3(SMOKE_SIZE.x * 2.0, SMOKE_SIZE.y, SMOKE_SIZE.x * 2.0))
	smoke.visibility_range_end = SMOKE_SEEN
	return smoke


func _exit_tree() -> void:
	_give_back()
	if near != &"" and is_instance_valid(_hud):
		_hud.show_near(&"", false)


func _physics_process(delta: float) -> void:
	if _player == null or HitStop.is_active():
		return
	var here: Vector3 = _world.to_local(_player.global_position)
	var at: Vector2 = Vector2(here.x, here.z)
	var wanted: StringName = &""
	for site: SecretSite in sites:
		if site.is_done:
			continue
		var far: float = at.distance_to(site.at)
		site.watch(far)
		if site.near != &"" and not _player.is_dead():
			wanted = site.near
		var crows: CrowRing = _signs.get(site) as CrowRing
		if crows != null and far < SCARES:
			crows.scatter()
			_signs.erase(site)
	if wanted != near:
		near = wanted
		_hud.show_near(near, true)
	_watch_fights(delta)


## The key, while something is near.
func use() -> void:
	for site: SecretSite in sites:
		if site.near != &"" and site.near == near:
			_arena.effects.play(&"ui_confirm")
			site.use()
			return


## When the hero falls. What was found stays found.
func gather() -> void:
	_give_back()
	if is_instance_valid(visitor):
		visitor.queue_free()
	visitor = null
	_coming = -1.0
	for site: SecretSite in sites:
		if not site.is_done:
			site.gather()


func _on_done(site: SecretSite) -> void:
	count += 1
	_arena.effects.play(&"wave_clear")
	_hud.say_text(tr(&"SECRET_FOUND") % [count, sites.size()])
	var sign_of: Variant = _signs.get(site)
	if is_instance_valid(sign_of) and sign_of is MeshInstance3D:
		var smoke: MeshInstance3D = sign_of
		var tween: Tween = smoke.create_tween()
		tween.tween_property(smoke.material_override, ^"shader_parameter/strength", 0.0, SMOKE_ENDS).from(1.0)
		tween.tween_callback(smoke.queue_free)
		_signs.erase(site)
	found.emit()

#region The Scavenger

## Bodies that fell there may bring him.
func smell(where: Vector3) -> void:
	if _rests <= 0.0 and _coming < 0.0 and not is_instance_valid(visitor) and randf() < COMES_CHANCE:
		_coming = COMES_AFTER
		_bodies_at = where


func _watch_fights(delta: float) -> void:
	_rests = maxf(_rests - delta, 0.0)
	var is_over: bool = _battles.state == Battles.State.OVER
	if is_over and not _was_over:
		smell(_world.ground_point(_battles.place.x, _battles.place.y))
	_was_over = is_over
	if _coming < 0.0 or _player.is_dead():
		return
	_coming -= delta
	if _coming < 0.0 and not _send_for_bodies():
		_coming = 1.0


## From behind the hero.
func _send_for_bodies() -> bool:
	var back: Vector3 = _bodies_at - _player.get_facing() * COMES_FROM
	var spot: Vector3 = _world.to_local(back)
	visitor = _arena.spawn_enemy(_arena.to_local(_world.ground_point(spot.x, spot.z)) + Vector3.UP * 0.05, Arena.SCAVENGER,
			Session.quest.enemy_health(), Session.quest.enemy_harm(), true, Session.quest.enemy_level()) as Scavenger
	if visitor == null:
		return false
	_rests = COMES_WAIT
	_listen(visitor)
	visitor.come(_bodies_at)
	return true


func _listen(thief: Scavenger) -> void:
	thief.stole.connect(func(amount: int) -> void: _hud.say_text(tr(&"SCAVENGER_STOLE") % amount))
	thief.escaped.connect(func(amount: int) -> void:
		if amount > 0:
			_hud.say_text(tr(&"SCAVENGER_GONE") % amount))


## Leaving in the middle of the chase costs nothing.
func _give_back() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var thief: Scavenger = node as Scavenger
		if thief != null and thief.is_alive() and thief.loot > 0:
			Session.add_gold(thief.loot)
			thief.loot = 0

#endregion
