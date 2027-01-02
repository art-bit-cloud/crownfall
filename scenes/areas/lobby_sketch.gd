class_name LobbySketch
extends Lobby
## A square built by a tool, with its places written in the scene. The Captive Sky (LobbyHeaven) is the one of the game; the others are kept to be looked at:
## "-- --square=court" is the court at the foot of the castle, the one of before;
## "-- --square=old" is the round square of before, "-- --square=cathedral" and "-- --square=courtyard" are the first sketches.

const SKETCHES: Dictionary[String, String] = {
	"cathedral": "res://scenes/areas/lobby_cathedral.tscn",
	"courtyard": "res://scenes/areas/lobby_courtyard.tscn",
	"old": "res://scenes/areas/lobby.tscn",
	"court": "res://scenes/areas/lobby_court.tscn",
	"hall": "res://scenes/areas/lobby_hall.tscn",
	"throne": "res://scenes/areas/lobby_throne.tscn",
	"catacomb": "res://scenes/areas/lobby_catacomb.tscn",
	"heaven": "res://scenes/areas/lobby_heaven.tscn",
}
const SPAWN_APART: Array[Vector3] = [Vector3.ZERO, Vector3(-1.9, 0.0, 0.4), Vector3(1.9, 0.0, 0.4), Vector3(-3.8, 0.0, 1.0), Vector3(3.8, 0.0, 1.0)]

## Where the first hero is born, looking north.
@export var born: Vector3
## By id of Lobby.SPOTS: where the hero stands, and the turn of the piece in degrees (0 looks south).
@export var stands: Dictionary[StringName, Vector3]
@export var turns: Dictionary[StringName, float]
@export var crown_radius: float = 4.0
## Where the camera looks at first, in degrees. Lower shows less floor.
@export var pitch: float = -5.0
## Name, eye and what it looks at, for the pictures.
@export var views: Array[Array]


## For the tests, which have no command line of their own.
static var wanted: String = ""


## The scene asked for in the command line, or "" for the square of the game.
static func asked() -> String:
	if wanted != "":
		return SKETCHES[wanted]
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--square="):
			return SKETCHES.get(word.trim_prefix("--square="), "")
	return ""


func _gather_flames() -> void:
	for node: Node in find_children("*", "OmniLight3D", true, false):
		_flames.append(node as OmniLight3D)
		_power.append((node as OmniLight3D).light_energy)


func _ready() -> void:
	_gather_flames()
	var heart: Node3D = $Heart
	_feed(heart)
	Sounds.add_loop(heart, &"fire_loop", 1.0, 30.0)
	for fire: Node in get_tree().get_nodes_in_group(&"fires"):
		if is_ancestor_of(fire):
			Sounds.add_loop(fire as Node3D, &"fire_loop", 1.2, 9.0)
	_make_mirror()
	($Mirror as Node3D).position = stands[&"mirror"] - spot_view(&"mirror") * 1.9
	($Mirror as Node3D).rotation_degrees.y = turns[&"mirror"]
	_close_pieces()


## The fire of the crown.
func _feed(heart: Node3D) -> void:
	_burn(heart, 70, 1.3, 3.6, 2.6, crown_radius)
	_burn(heart, 46, 1.5, 6.0, 5.2, crown_radius * 0.45)
	var sparks: CPUParticles3D = Vfx.flames(90, 5.0, 0.13, 3.6)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = crown_radius
	sparks.gravity = Vector3(0.35, 0.8, 0.1)
	heart.add_child(sparks)
	var smoke: CPUParticles3D = Vfx.smoke(16, 7.0, 8.0, Color(0.04, 0.04, 0.05, 0.30))
	smoke.position.y = 8.0
	smoke.gravity = Vector3(0.3, 1.0, 0.0)
	heart.add_child(smoke)


func settle() -> void:
	position = AWAY
	var world: WorldEnvironment = $WorldEnvironment
	_air = Grade.mark(world.environment, profile, profile_light)
	remove_child(world)
	world.queue_free()
	Settings.graphics_changed.connect(_apply_quality)
	_apply_quality()
	sleep()


func spawn_point(number: int = 0) -> Vector3:
	return to_global(born + SPAWN_APART[number % SPAWN_APART.size()] + Vector3.UP * 0.15)


func spot_point(id: StringName) -> Vector3:
	return to_global(stands[id] + Vector3.UP * 0.15)


## Away from the piece, as the piece looks.
func spot_view(id: StringName) -> Vector3:
	return Vector3.BACK.rotated(Vector3.UP, deg_to_rad(turns[id]))


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var found: StringName = &""
	var best: float = INF
	for data: Dictionary in SPOTS:
		var far: float = to_local(_player.global_position).distance_to(stands[data["id"]])
		if far < minf(best, data["reach"]):
			best = far
			found = data["id"]
	if found == &"":
		found = _beside(to_local(_player.global_position))
	if found != _near:
		_near = found
		spot_changed.emit(found)


## What is near when none of the spots is.
func _beside(_at: Vector3) -> StringName:
	return &""


## Every piece here is whole near the lens: what is big pushes the camera.
func _close_pieces() -> void:
	var closed: Dictionary[Material, Material] = {}
	for node: Node in $Pieces.get_children():
		var piece: MeshInstance3D = node as MeshInstance3D
		if piece == null or piece.mesh == null:
			continue
		for i: int in piece.mesh.get_surface_count():
			var own: ShaderMaterial = piece.mesh.surface_get_material(i) as ShaderMaterial
			if own == null or own.get_shader_parameter(&"opens") != true:
				continue
			if not closed.has(own):
				closed[own] = own.duplicate()
				(closed[own] as ShaderMaterial).set_shader_parameter(&"opens", false)
			piece.set_surface_override_material(i, closed[own])
