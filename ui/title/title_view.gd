class_name TitleView
extends SubViewportContainer
## The window to the scene of the title. It has a world of its own, so the open field behind the menu is not drawn with it.

var world: TitleWorld = TitleWorld.new()

var _room: SubViewport = SubViewport.new()


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_room.own_world_3d = true
	_room.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_room.handle_input_locally = false
	_room.positional_shadow_atlas_size = 2048
	_room.add_child(world)
	add_child(_room)


func _ready() -> void:
	Settings.graphics_changed.connect(tune)
	tune()


func tune() -> void:
	var level: int = Settings.graphics_quality
	_room.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][level]
	_room.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if level == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	_room.scaling_3d_scale = [0.7, 0.85, 1.0, 1.0][level]
	world.tune()


func _process(_delta: float) -> void:
	var box: Vector2 = get_viewport_rect().size
	world.pull((get_global_mouse_position() / box * 2.0 - Vector2.ONE) if not Settings.using_controller else Vector2.ZERO)
