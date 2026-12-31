extends TestCase
## The smith and the trader of the Captive Sky: they work, stop for the hero who comes near, and go back to work.

const Square: GDScript = preload("res://tests/test_square.gd")


func test_the_models_have_all_their_clips() -> void:
	for made: Array in [[LobbyFolk.smith(), &"work"], [LobbyFolk.trader(), &"wares"]]:
		var one: LobbyFolk = made[0]
		tree.root.add_child(one)
		await wait_ticks(2)
		check(one._moves.current_animation == made[1] and one._moves.has_animation(&"greet"), "%s begins with %s" % [one.name, one._moves.current_animation])
		var skeleton: Skeleton3D = one.find_children("*", "Skeleton3D", true, false)[0]
		var tall: float = 0.0
		for i: int in skeleton.get_bone_count():
			tall = maxf(tall, one.to_local(skeleton.to_global(skeleton.get_bone_global_pose(i).origin)).y)
		check(tall > 1.1 and tall < 1.7, "%s is small: head at %.2f m" % [one.name, tall])
		one.queue_free()
	await wait_ticks(2)


func test_the_hammer_falls_three_times_in_each_turn_of_the_work() -> void:
	var smith: LobbyFolk = LobbyFolk.smith()
	tree.root.add_child(smith)
	var blows: Array[float] = []
	smith.struck.connect(func(_where: Vector3) -> void: blows.append(smith._moves.current_animation_position))
	await wait_ticks(roundi(60.0 * 7.0 * 2.0))
	check(blows.size() == 6, "six blows in two turns: %s" % [blows])
	# and at each one the hammer comes from high up and is really on the hot iron
	var hammer: MeshInstance3D = smith.find_child("Hammer*", true, false)
	smith._moves.play(&"work")
	for blow: float in LobbyFolk.BLOWS:
		var low: float = _lowest(smith, hammer, blow)
		var high: float = low
		for i: int in range(1, 25):
			high = maxf(high, _lowest(smith, hammer, blow - i / 30.0))
		check(high - low > 0.3, "the hammer comes down %.2f m" % (high - low))
		check(absf(low - LobbyFolk.PIECE.y) < 0.06, "the hammer stops at %.2f m, the iron is at %.2f m" % [low, LobbyFolk.PIECE.y])
	smith.queue_free()
	await wait_ticks(2)


## The height of the lowest point of the hammer at a moment of the work.
func _lowest(smith: LobbyFolk, hammer: MeshInstance3D, at: float) -> float:
	smith._moves.seek(at, true)
	var skeleton: Skeleton3D = hammer.get_node(hammer.skeleton)
	var skin: Skin = hammer.skin
	var bind: int = 0
	for i: int in skin.get_bind_count():
		if skin.get_bind_name(i) == &"hand_r" or skin.get_bind_bone(i) == skeleton.find_bone("hand_r"):
			bind = i
	var held: Transform3D = smith.global_transform.affine_inverse() * skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand_r")) * skin.get_bind_pose(bind)
	var low: float = INF
	for corner: Vector3 in hammer.mesh.get_faces():
		low = minf(low, (held * corner).y)
	return low


func test_they_stop_for_the_hero() -> void:
	LobbySketch.wanted = "heaven"
	var way: Object = Square.new()
	way.set(&"tree", tree)
	way.call(&"_empty_folder")
	var main: Main = await way.call(&"_open_game")
	main._begin_new(Session.CLASSES[0])
	await way.call(&"_until", Callable(way, &"_in_square").bind(main))
	var sky: LobbyHeaven = main.square
	check(sky._smith._moves.current_animation == &"work" and sky._trader._moves.current_animation == &"wares", "each one at his work")
	for pair: Array in [[&"forge", sky._smith, sky._trader], [&"merchant", sky._trader, sky._smith]]:
		await way.call(&"_stand_at", main, pair[0])
		await wait_ticks(60)
		var near: LobbyFolk = pair[1]
		var far: LobbyFolk = pair[2]
		check(near._moves.current_animation == &"greet" and far._moves.current_animation == far._work, "at the %s: %s and %s" % [pair[0], near._moves.current_animation, far._moves.current_animation])
		var apart: float = main.player.global_position.distance_to(near.global_position)
		check(apart > 1.0 and apart < 3.2, "the hero is %.2f m from him" % apart)
	main.player.global_position = sky.spawn_point()
	await wait_ticks(60)
	check(sky._smith._moves.current_animation == &"work" and sky._trader._moves.current_animation == &"wares", "and back to work")
	await way.call(&"_close", main)
	LobbySketch.wanted = ""
	way.call(&"_finish")
