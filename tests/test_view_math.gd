extends TestCase


func test_forward_follows_the_camera() -> void:
	var forward: Vector2 = Vector2(0.0, -1.0)
	check(ViewMath.ground_direction(forward, 0.0).is_equal_approx(Vector3.FORWARD), "yaw 0 goes to -Z")
	check(ViewMath.ground_direction(forward, PI / 2.0).is_equal_approx(Vector3.LEFT), "yaw 90 goes to -X")


func test_diagonal_is_not_faster() -> void:
	check_near(ViewMath.ground_direction(Vector2(1.0, 1.0), 0.7).length(), 1.0, 0.001, "diagonal length")
	check_near(ViewMath.ground_direction(Vector2(0.5, 0.0), 0.7).length(), 0.5, 0.001, "half stick length")


func test_facing_yaw_points_minus_z() -> void:
	for direction: Vector3 in [Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3(0.6, 0.0, 0.8)]:
		var facing: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, ViewMath.facing_yaw(direction))
		check(facing.is_equal_approx(direction), "faces %s" % direction)


func test_pitch_limits() -> void:
	check_near(rad_to_deg(ViewMath.clamp_pitch(-3.0)), -60.0, 0.01, "lowest")
	check_near(rad_to_deg(ViewMath.clamp_pitch(1.0)), -15.0, 0.01, "highest")
