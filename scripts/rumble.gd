class_name Rumble
extends RefCounted
## The controller shakes with what the hero does and takes. Only the controller in use, and with the share of the options.

enum Kind { LIGHT, HEAVY, HURT, KNOCKED, FALL, WALL, PARRIED }

## Quick motor, slow motor and seconds.
const SHAPES: Dictionary[Kind, Vector3] = {
	Kind.LIGHT: Vector3(0.28, 0.0, 0.07),
	Kind.HEAVY: Vector3(0.45, 0.50, 0.15),
	Kind.HURT: Vector3(0.35, 0.45, 0.16),
	Kind.KNOCKED: Vector3(0.60, 0.90, 0.32),
	Kind.FALL: Vector3(0.40, 1.00, 0.60),
	Kind.WALL: Vector3(0.20, 0.75, 0.18),
	Kind.PARRIED: Vector3(0.80, 0.30, 0.14),
}

## What the motors were last told, and until when, in milliseconds.
static var last: Vector3 = Vector3.ZERO
static var _until: int = 0


## A weak one never cuts a strong one that is still going.
static func play(kind: Kind) -> void:
	if not Settings.using_controller or Settings.rumble <= 0.0:
		return
	var shape: Vector3 = SHAPES[kind]
	var wanted: Vector3 = Vector3(shape.x * Settings.rumble, shape.y * Settings.rumble, shape.z)
	var now: int = Time.get_ticks_msec()
	if now < _until and wanted.x + wanted.y < last.x + last.y:
		return
	last = wanted
	_until = now + roundi(wanted.z * 1000.0)
	Input.start_joy_vibration(Settings.pad, wanted.x, wanted.y, wanted.z)


static func stop() -> void:
	last = Vector3.ZERO
	_until = 0
	Input.stop_joy_vibration(Settings.pad)
