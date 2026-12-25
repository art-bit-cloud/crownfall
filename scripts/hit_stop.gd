class_name HitStop
extends RefCounted
## Short pause on impact. Main counts it down; whoever fights skips its tick while it is active.
## It starts on the next tick, so everyone stops for the same number of ticks.

static var _ticks: int = 0
static var _requested: int = 0


static func request(ticks: int) -> void:
	_requested = maxi(_requested, ticks)


static func is_active() -> bool:
	return _ticks > 0


static func advance() -> void:
	_ticks = maxi(_ticks - 1, _requested)
	_requested = 0


static func clear() -> void:
	_ticks = 0
	_requested = 0
