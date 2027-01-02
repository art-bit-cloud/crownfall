extends Node
## Draws the pictures of the contracts of the bishop from the models of the game.
## Usage: sh tools/small.sh -s res://tools/play.gd -- quest_icons --film

const TO: String = "res://assets/ui/quest/"
const SIDE: int = 384
## file, turn in degrees, extra lean, how much of the height is seen from the top, flames
const WORK: Array[Array] = [
	["bells", "res://assets/models/bosses/bell.glb", 25.0, 1.0, []],
	["candles", "res://assets/models/bosses/candle.glb", 0.0, 1.0, [Vector3(0.0, 1.46, 0.0)]],
	["church", "res://assets/models/bosses/place/cathedral.glb", 0.0, 1.0, []],
	["inquisitor", "res://assets/models/overseer.glb", 200.0, 0.46, []],
	["catacomb", "res://assets/models/bosses/place/stairs.glb", 20.0, 1.0, []],
	["wax", "res://assets/models/bosses/place/pilgrim.glb", 28.0, 1.0, []],
	["guard", "res://assets/models/chainer.glb", 202.0, 0.42, []],
	["bishop", "res://assets/models/bosses/bishop.glb", 172.0, 0.44, []],
]


func _ready() -> void:
	get_window().unfocusable = true
	DirAccess.make_dir_recursive_absolute(TO)
	var room: SubViewport = SubViewport.new()
	room.size = Vector2i.ONE * SIDE * 2
	room.own_world_3d = true
	room.transparent_bg = true
	room.msaa_3d = Viewport.MSAA_4X
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room)
	var air: WorldEnvironment = WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color(0.72, 0.70, 0.78)
	air.environment.ambient_light_energy = 0.75
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	room.add_child(air)
	for lamp: Array in [[Vector3(-35, -40, 0), Color(1.0, 0.86, 0.66), 2.6], [Vector3(-20, 140, 0), Color(1.0, 0.55, 0.25), 2.2]]:
		var light: DirectionalLight3D = DirectionalLight3D.new()
		light.rotation_degrees = lamp[0]
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		room.add_child(light)
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	room.add_child(eye)
	for one: Array in WORK:
		var thing: Node3D = (load(one[1]) as PackedScene).instantiate()
		room.add_child(thing)
		for clips: Node in thing.find_children("*", "AnimationPlayer", true, false):
			var player: AnimationPlayer = clips as AnimationPlayer
			for clip: String in player.get_animation_list():
				if clip in ["idle", "idle_0", "stand"]:
					player.play(clip)
		thing.rotation_degrees.y = one[2]
		for spot: Vector3 in one[4]:
			var flame: WickFlame = WickFlame.new(0.8)
			flame.position = spot
			thing.add_child(flame)
		await get_tree().create_timer(0.4).timeout
		var box: AABB
		var is_first: bool = true
		for node: Node in thing.find_children("*", "MeshInstance3D", true, false):
			var piece: MeshInstance3D = node as MeshInstance3D
			if not piece.is_visible_in_tree() or piece is WickFlame:
				continue
			var its: AABB = piece.global_transform * piece.get_aabb()
			box = its if is_first else box.merge(its)
			is_first = false
		var tall: float = box.size.y * float(one[3]) + (0.5 if not (one[4] as Array).is_empty() else 0.0)
		var middle: Vector3 = Vector3(box.get_center().x, box.end.y - box.size.y * float(one[3]) * 0.5 + (0.25 if not (one[4] as Array).is_empty() else 0.0), box.get_center().z)
		eye.size = maxf(tall, box.size.x if one[3] == 1.0 else 0.0) * 1.06
		eye.position = middle + Vector3(0.0, 1.4, 8.0)
		eye.look_at(middle)
		for i: int in 4:
			await RenderingServer.frame_post_draw
		var image: Image = room.get_texture().get_image()
		image.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
		image.save_png(TO + one[0] + ".png")
		print("ICON ", one[0], " ", box)
		thing.free()
	get_tree().quit()
