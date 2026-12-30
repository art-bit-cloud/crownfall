class_name MidlandScene
extends StoryScene
## The first look at Midland, before the person takes the hero: the land, the crows, the castle far away, and the hero on the road.
## Places are x and z of the field; the height is above the ground there.

const LENGTH: float = 15.0
const TITLE: float = 8.4
const TITLE_END: float = 12.4
const FLY: float = 5.2
const CASTLE: Vector3 = Vector3(212.0, 60.0, -402.0)
const SHOTS: Array[Array] = [
	# low over the grass, along the road
	[[0.0, Vector3(20.0, 1.0, -26.0), Vector3(60.0, 14.0, -160.0), 50.0], [4.2, Vector3(24.0, 2.0, -38.0), Vector3(70.0, 16.0, -170.0), 48.0]],
	# the crows on the way
	[[4.2, Vector3(1.0, 0.45, -14.6), Vector3(3.8, 0.35, -18.2), 40.0], [7.6, Vector3(0.6, 0.7, -14.0), Vector3(5.0, 3.0, -20.0), 44.0]],
	# the castle over the land
	[[7.6, Vector3(30.0, 16.0, -60.0), Vector3(190.0, 44.0, -380.0), 34.0], [12.0, Vector3(42.0, 20.0, -84.0), Vector3(196.0, 46.0, -385.0), 31.0]],
	# and who is going there
	[[12.0, Vector3(-3.4, 1.0, 4.6), Vector3(1.4, 1.9, -5.0), 46.0], [LENGTH, Vector3(-2.2, 1.5, 4.8), Vector3(1.4, 1.7, -5.0), 52.0]],
]

var _field: Field
var _crows: Array[Crow] = []


func setup(field: Field, crows: Array[Crow], player: Player, rig: CameraRig, layer: StoryBars) -> void:
	_field = field
	_crows = crows
	_player = player
	_rig = rig
	_layer = layer


func _shots() -> Array[Array]:
	return SHOTS


func _length() -> float:
	return LENGTH


func _place(where: Vector3) -> Vector3:
	return _field.ground_point(where.x, where.z) + Vector3.UP * where.y


func play() -> void:
	_layer.write(tr(&"MIDLAND_TITLE"), tr(&"MIDLAND_LINE"), true)
	super()


func _tick(_delta: float) -> void:
	_layer.title_shown = smoothstep(TITLE, TITLE + 0.9, clock) * (1.0 - smoothstep(TITLE_END - 0.8, TITLE_END, clock))
	_layer.title_age = maxf(clock - TITLE, 0.0)
	if _passed(FLY):
		var sound: AudioStreamPlayer = AudioStreamPlayer.new()
		sound.stream = load("res://assets/audio/opening/crows.wav")
		sound.volume_db = -8.0
		sound.bus = &"SFX"
		add_child(sound)
		sound.play()
		for i: int in mini(3, _crows.size()):
			_crows[i].fly()


func _settle() -> void:
	_layer.write(tr(&"GAME_NAME"), "")
