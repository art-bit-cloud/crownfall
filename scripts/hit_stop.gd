class_name HitStop
extends RefCounted
## Short pause on impact. Main counts it down; whoever fights skips its tick while it is active.

static var _ticks: int = 0


static func request(ticks: int) -> void:
	_ticks = maxi(_ticks, ticks)


static func is_active() -> bool:
	return _ticks > 0


static func advance() -> void:
	_ticks = maxi(_ticks - 1, 0)


static func clear() -> void:
	_ticks = 0
