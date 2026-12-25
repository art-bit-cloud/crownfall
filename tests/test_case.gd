class_name TestCase
extends RefCounted
## Base for tests. Every method whose name starts with "test_" runs once and may await.

var tree: SceneTree
var checks: int = 0
var failures: PackedStringArray = []


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)


func check_near(actual: float, expected: float, tolerance: float, message: String) -> void:
	check(absf(actual - expected) <= tolerance, "%s: expected %.3f, got %.3f" % [message, expected, actual])


func wait_ticks(ticks: int) -> void:
	for i: int in ticks:
		await tree.physics_frame
