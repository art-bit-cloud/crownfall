class_name SmokeSnare
extends Node3D
## Two rings of smoke that turn around the legs of whoever was caught. Only the picture: who threw it holds the feet.

const HEIGHTS: Array[float] = [0.28, 0.72]


static func close(effects: Effects, who: Node3D, ticks: int) -> void:
	var snare: SmokeSnare = SmokeSnare.new()
	var seconds: float = ticks / 60.0
	who.add_child(snare)
	effects.play_at(&"ember_charge", who.global_position, 0.7)
	for i: int in HEIGHTS.size():
		var ring: MeshInstance3D = SmokeLook.ring(0.46, 0.10)
		ring.position.y = HEIGHTS[i]
		ring.rotation = Vector3(0.16 * (1 - 2 * i), 0.0, 0.12)
		ring.scale = Vector3.ONE * 1.7
		snare.add_child(ring)
		ring.create_tween().tween_property(ring, ^"scale", Vector3.ONE, 0.18).set_ease(Tween.EASE_OUT)
		var turn: Tween = ring.create_tween()
		turn.tween_property(ring, ^"rotation:y", 5.0 * (1 - 2 * i), seconds)
		var leave: Tween = ring.create_tween()
		leave.tween_interval(maxf(seconds - 0.25, 0.0))
		leave.tween_callback(func() -> void: SmokeLook.fade(ring, 1.0, 0.0, 0.25))
	var end: Tween = snare.create_tween()
	end.tween_interval(seconds + 0.05)
	end.tween_callback(snare.queue_free)
