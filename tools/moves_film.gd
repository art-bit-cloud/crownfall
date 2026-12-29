extends SceneTree
## Two bodies side by side standing, relaxed, walking and running over a tiled floor, so that a foot that slides is seen.
## godot_console --path . --windowed --resolution 1280x720 --write-movie out.avi --fixed-fps 60 -s res://tools/moves_film.gd -- before.glb after.glb [warrior]
## With the id of a class both hold its weapon, that rests on the body in the relaxed clips.
## Any path outside of the project works too.

const STAGES: Array = [["relax", 0.0, 4.0, "Relaxado"], ["walk_relax", 1.6, 4.0, "Andando, arma guardada"], ["idle", 0.0, 3.0, "Em guarda"], ["walk", 1.6, 4.0, "Andando"], ["run", 6.0, 4.0, "Correndo"], ["run", 6.0, 3.0, "Correndo, de lado"]]


var _held: Array[Array] = []


func _initialize() -> void:
	_run.call_deferred()


func _body(path: String, x: float) -> Node3D:
	var state: GLTFState = GLTFState.new()
	var file: GLTFDocument = GLTFDocument.new()
	file.append_from_file(path if path.contains(":") and not path.begins_with("res:") else ProjectSettings.globalize_path(path), state)
	var body: Node3D = file.generate_scene(state, 60.0) as Node3D
	root.add_child(body)
	body.position.x = x
	return body


func _arm(body: Node3D, hero: HeroClass) -> void:
	var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var gear: GearData = hero.looks[0]
	var scene: Node3D = gear.make()
	for mount: GearMount in gear.mounts:
		var part: Node3D = scene.get_node(NodePath(mount.part)) as Node3D if mount.part != &"" else scene
		if part != scene:
			part.owner = null
			scene.remove_child(part)
		part.transform = Transform3D.IDENTITY
		var holder: BoneAttachment3D = BoneAttachment3D.new()
		skeleton.add_child(holder)
		holder.add_child(part)
		_held.append([skeleton, holder, part, mount, gear.fit_for(hero.id)])
	for piece: StringName in gear.hides:
		var mesh: Node = body.find_child(piece, true, false)
		if mesh is MeshInstance3D:
			(mesh as MeshInstance3D).visible = false


func _place(rests: bool) -> void:
	for held: Array in _held:
		var mount: GearMount = held[3]
		var is_there: bool = rests and mount.rest_bone != &""
		var bone: StringName = mount.rest_bone if is_there else mount.bone
		var skeleton: Skeleton3D = held[0]
		(held[1] as BoneAttachment3D).bone_name = bone
		var rest: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone(bone))
		(held[2] as Node3D).transform = (rest.affine_inverse() * mount.rest_transform() if is_there else Transform3D(rest.basis.inverse(), Vector3.ZERO)) * (held[4] as Transform3D)


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.035, 0.04, 0.055)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.55, 0.62, 0.8)
	world.environment.ambient_light_energy = 0.55
	world.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	world.environment.glow_enabled = true
	root.add_child(world)
	for turn: Array in [[Vector3(-40, 150, 0), 1.9, Color(1.0, 0.86, 0.72)], [Vector3(-25, -40, 0), 1.2, Color(0.6, 0.72, 1.0)]]:
		var sun: DirectionalLight3D = DirectionalLight3D.new()
		sun.rotation_degrees = turn[0]
		sun.light_energy = turn[1]
		sun.light_color = turn[2]
		sun.shadow_enabled = turn[1] > 1.5
		root.add_child(sun)
	var floor_tiles: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(60, 200)
	floor_tiles.mesh = plane
	var shader: Shader = Shader.new()
	shader.code = "shader_type spatial; varying vec3 at; void vertex(){ at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment(){ vec2 c = floor(at.xz / 0.5); vec2 e = abs(fract(at.xz / 0.5) - 0.5); float line = smoothstep(0.47, 0.49, max(e.x, e.y)); ALBEDO = mix(vec3(0.035 + 0.02 * mod(c.x + c.y, 2.0)), vec3(0.004), line); ROUGHNESS = 0.8; }"
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	floor_tiles.material_override = paint
	root.add_child(floor_tiles)
	var bodies: Array[Node3D] = [_body(args[0], 0.95), _body(args[1], -0.95)]
	if args.size() > 2:
		for body: Node3D in bodies:
			_arm(body, load("res://data/classes/%s.tres" % args[2]) as HeroClass)
	var camera: Camera3D = Camera3D.new()
	camera.fov = 30.0
	root.add_child(camera)
	camera.make_current()
	var layer: CanvasLayer = CanvasLayer.new()
	root.add_child(layer)
	var labels: Array[Label] = []
	for i: int in 3:
		var label: Label = Label.new()
		label.add_theme_font_size_override("font_size", 44)
		label.position = Vector2([560, 1270, 40][i], [960, 960, 24][i])
		label.text = ["Antes", "Depois", ""][i]
		layer.add_child(label)
		labels.append(label)
	for stage: int in STAGES.size():
		labels[2].text = STAGES[stage][3]
		_place(String(STAGES[stage][0]).ends_with("relax"))
		var is_side: bool = stage == STAGES.size() - 1
		labels[0].visible = not is_side
		labels[1].visible = not is_side
		for body: Node3D in bodies:
			body.position.z = 40.0
			body.visible = not is_side or body == bodies[1]
			var player: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
			player.get_animation(STAGES[stage][0]).loop_mode = Animation.LOOP_LINEAR
			player.play(STAGES[stage][0], 0.2)
		for frame: int in int(STAGES[stage][2] * 60.0):
			for body: Node3D in bodies:
				body.position.z -= STAGES[stage][1] / 60.0
			var at: Vector3 = Vector3(0.0, 0.98, bodies[0].position.z)
			camera.look_at_from_position(at + (Vector3(6.2, 0.4, 0.0) if is_side else Vector3(1.3, 0.75, -5.6)), at + Vector3(-0.95 if is_side else 0.0, 0.0, 0.0))
			await process_frame
	quit()
