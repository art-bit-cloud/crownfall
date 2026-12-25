class_name ViewMath
## Camera-relative movement and camera limits. No scene, so it can be tested.

const MIN_PITCH: float = deg_to_rad(-60.0)
const MAX_PITCH: float = deg_to_rad(-15.0)


## Turns stick or keyboard input (x right, y down) into a ground direction as seen by the camera.
static func ground_direction(input: Vector2, view_yaw: float) -> Vector3:
	var limited: Vector2 = input.limit_length(1.0)
	return Vector3(limited.x, 0.0, limited.y).rotated(Vector3.UP, view_yaw)


## Yaw that makes a node's -Z axis point along the direction.
static func facing_yaw(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)


static func clamp_pitch(pitch: float) -> float:
	return clampf(pitch, MIN_PITCH, MAX_PITCH)
