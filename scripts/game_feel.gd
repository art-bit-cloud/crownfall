class_name GameFeel
extends Resource
## What can be adjusted in the feeling of the blows. The values in use are in data/game_feel.tres.

@export_group("Pause of the blow, in milliseconds")
@export_range(0, 60) var light_ms: int = 33
@export_range(0, 120) var heavy_ms_min: int = 50
@export_range(0, 120) var heavy_ms_max: int = 85
@export_range(0, 120) var critical_ms_max: int = 85
@export_group("Camera")
@export_range(0.0, 3.0) var shake: float = 1.0
@export_range(0.05, 1.0) var slow_scale: float = 0.35
## Of real time. Zero has no slow motion.
@export_range(0.0, 1.0) var slow_seconds: float = 0.22
@export_group("Floor")
@export var has_dust: bool = true
## Loss of speed, in metres per second, from which a fall is heard.
@export var fall_speed: float = 2.4
@export_group("Limp bodies")
@export_range(0, 10) var max_ragdolls: int = 10
@export_range(1, 60) var max_corpses: int = 30
@export_range(1.0, 10.0) var corpse_seconds: float = 7.0
@export_range(0.2, 3.0) var dissolve_seconds: float = 1.3
@export_range(0.0, 3.0) var throw_scale: float = 1.0
@export_range(0.0, 3.0) var flinch_scale: float = 1.0

static var _current: GameFeel


static func now() -> GameFeel:
	if _current == null:
		_current = load("res://data/game_feel.tres") as GameFeel
	return _current


static func ticks(ms: int) -> int:
	return roundi(ms * 0.06)
