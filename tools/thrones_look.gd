extends Node
## Pictures of the sketch of the Room of the Seven Thrones. Nothing is saved.
## Usage: BIG=1 tools/small.sh -s res://tools/play.gd -- thrones_look [view ...]
## Pictures: build/captures/thrones_<view>.jpg

const S := ThronesSketch.State
const WORDS: Dictionary[String, String] = {
	"fallen": "I · O Primeiro Rei · Derrotado\n[G] Revanche",
	"open": "III · O Bobo Coroado · Disponível\n[G] Partir para o Circo do Rei",
	"found": "IV · A Duelista de Espelhos · Descoberta\nDerrote o Bobo Coroado para ser recebido",
	"unknown": "? ? ?\nNinguém em Midland diz este nome",
}

var _room: ThronesSketch
var _eye: Camera3D = Camera3D.new()
var _wanted: PackedStringArray
var _card: Label = Label.new()
var _hero: Node3D


func _ready() -> void:
	get_window().unfocusable = true
	get_tree().create_timer(85.0).timeout.connect(get_tree().quit)
	_wanted = OS.get_cmdline_user_args().slice(1)
	add_child(_eye)
	_eye.fov = 60.0
	_eye.far = 400.0
	_eye.make_current()
	_card.theme = load("res://ui/theme.tres")
	_card.add_theme_font_size_override(&"font_size", 34)
	_card.add_theme_color_override(&"font_color", Color(0.93, 0.88, 0.78))
	_card.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.9))
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 70)
	var sheet: CanvasLayer = CanvasLayer.new()
	add_child(sheet)
	sheet.add_child(_card)
	_build([S.FALLEN, S.FALLEN, S.OPEN, S.FOUND, S.UNKNOWN, S.UNKNOWN, S.UNKNOWN])
	_stand(Vector3(0.0, 0.0, 7.4), Vector3.ZERO)
	await _shot("wide", Vector3(0.7, 3.3, 11.6), Vector3(0.0, 3.3, 0.0), 74.0)
	await _shot("above", Vector3(0.0, 27.0, 17.0), Vector3(0.0, 0.0, 1.5), 66.0)
	for look: Array in [["fallen", 0], ["open", 2], ["found", 3], ["unknown", 6]]:
		await _near(look[0], look[1])
	_build([S.FALLEN, S.FALLEN, S.FALLEN, S.FALLEN, S.FALLEN, S.FALLEN, S.FALLEN])
	_stand(Vector3(0.0, 0.0, 7.4), Vector3.ZERO)
	await _shot("whole", Vector3(0.7, 3.3, 11.6), Vector3(0.0, 3.3, 0.0), 74.0)
	for king: int in 7:
		await _near("seat_%d" % (king + 1), king)
	get_tree().quit()


func _build(states: Array[ThronesSketch.State]) -> void:
	if _room != null:
		_room.free()
	_room = ThronesSketch.new()
	_room.states = states
	add_child(_room)


func _stand(at: Vector3, to: Vector3) -> void:
	if _hero == null:
		_hero = (load("res://assets/models/hero.glb") as PackedScene).instantiate()
		add_child(_hero)
		var moves: AnimationPlayer = _hero.find_child("AnimationPlayer", true, false)
		if moves != null:
			for clip: String in moves.get_animation_list():
				if clip.begins_with("idle"):
					moves.play(clip)
					break
	_hero.look_at_from_position(at, to)


func _near(view: String, king: int) -> void:
	var way: Vector3 = _room.place_of(king, 1.0)
	var side: Vector3 = way.cross(Vector3.UP)
	_stand(way * 7.0 - side * 1.3, way * 12.0)
	var tall: float = 1.3 if king == 6 else 1.0
	await _shot(view, way * (4.2 - (tall - 1.0) * 2.0) + side * (1.2 + (tall - 1.0) * 3.0) + Vector3.UP * 2.3, way * 12.4 + Vector3.UP * 2.7 * tall, 58.0 if king != 6 else 72.0)


func _shot(view: String, from: Vector3, to: Vector3, wide: float) -> void:
	if not _wanted.is_empty() and not view in _wanted:
		return
	_card.text = WORDS.get(view, "")
	_eye.fov = wide
	_eye.look_at_from_position(from, to)
	await get_tree().create_timer(0.9).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("res://build/captures/thrones_%s.jpg" % view, 0.92)
