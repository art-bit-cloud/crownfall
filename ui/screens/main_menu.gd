class_name MainMenu
extends GameScreen
## The first screen: the hero in the dark and the great sword across it, with the choices cut in the blade (docs/estudos/menu). The field waits behind, unseen.

signal continued
signal new_game
signal class_wanted
signal body_wanted
signal quit_wanted

const NIGHT: Color = Color(0.016, 0.02, 0.027)
const STAGE: Vector2 = Vector2(1920.0, 1080.0)
const SWORD_AT: Vector2 = Vector2(-196.0, 580.0)
const SAY_LEFT: float = 634.0
const SOUND_STEP: int = 5
const SAVE_SECONDS: float = 0.4
## The words above this count are cut smaller.
const WIDE_PAGE: int = 5
const SMALL_LETTERS: int = 28
const EMBERS: int = 75
const EMBER_SECONDS: float = 20.0

var _page: StringName = &"main"
## Which word of the page burns.
var _index: int = 0
var _hero: TitleHero = TitleHero.new()
var _blade: TitleBlade = TitleBlade.new()
var _smoke: ShaderMaterial = ShaderMaterial.new()
var _stage: Control = Control.new()
var _embers: CPUParticles2D = CPUParticles2D.new()
var _say: Label = make_label("", &"BodyLabel")
var _keys: HBoxContainer = HBoxContainer.new()
var _save_rest: Timer = Timer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_back()
	_build_stage()
	_save_rest.one_shot = true
	_save_rest.timeout.connect(Settings.save)
	add_child(_save_rest)
	_blade.chosen.connect(_on_chosen)
	Settings.device_changed.connect(_write_keys)
	visibility_changed.connect(_rest)
	_rest()


func _exit_tree() -> void:
	_save_now()
	get_tree().root.disable_3d = false


func _process(_delta: float) -> void:
	# The field is hidden by this picture, so the card does not draw it. Behind the curtain it does, to have it ready.
	get_tree().root.disable_3d = not get_viewport().gui_disable_input


func opened() -> void:
	_page = &"main"
	_index = 0
	_refresh()


func returned() -> void:
	_refresh()


func first_focus() -> Control:
	var words: Array[BladeWord] = _blade.words()
	return words[clampi(_index, 0, words.size() - 1)]


## They stand on the other side, under the point of the sword.
func hints() -> Array[Array]:
	return []


func go_back() -> void:
	_turn_to(&"quit" if _page == &"main" else &"main")


func page() -> StringName:
	return _page


## The word of the page with this text.
func word(text: StringName) -> BladeWord:
	for one: BladeWord in _blade.words():
		if one.text == text:
			return one
	return null


func _refresh() -> void:
	# The words are made again, and the stack must not look for the old ones.
	last_focus = null
	_hero.show_hero()
	_blade.set_kings(Session.campaign.fallen.size() if Session.has_save() else 0)
	_blade.cut(_words_of(_page), false, _index)
	_write_keys()


func _turn_to(page_name: StringName, index: int = 0) -> void:
	if _blade.is_turning():
		return
	_page = page_name
	_index = index
	if stack != null and stack.effects != null:
		stack.effects.play(&"sword_draw")
	_blade.cut(_words_of(_page), true, index)
	_write_keys()


func _words_of(page_name: StringName) -> Array[BladeWord]:
	var list: Array[BladeWord] = []
	var has_save: bool = Session.has_save()
	match page_name:
		&"main":
			if has_save:
				list.append(_word(&"CONTINUE", tr(&"TITLE_SAVED") % [tr(Session.hero.name_key), Session.level, Session.campaign.fallen.size(), Campaign.KINGS], continued.emit))
			list.append(_word(&"NEW_GAME", tr(&"TITLE_NEW_ABOUT"), new_game.emit))
			if has_save:
				list.append(_word(&"TITLE_HERO", tr(&"TITLE_HERO_ABOUT"), _turn_to.bind(&"hero")))
			list.append(_word(&"TITLE_OPTIONS", tr(&"TITLE_OPTIONS_ABOUT"), _turn_to.bind(&"options")))
			list.append(_word(&"QUIT_SHORT", tr(&"TITLE_QUIT_ABOUT"), _turn_to.bind(&"quit")))
		&"hero":
			list.append(_word(&"TITLE_CLASS", tr(&"TITLE_CLASS_ABOUT"), class_wanted.emit, tr(Session.hero.name_key)))
			if Session.hero.has_body_choice:
				list.append(_word(&"TITLE_BODY", tr(&"TITLE_BODY_ABOUT"), body_wanted.emit))
			list.append(_back_word())
		&"options":
			list.append(_option(&"OPTION_SOUND", &"TITLE_SOUND_ABOUT", _change_sound, _sound_text))
			list.append(_option(&"TITLE_GRAPHICS", &"TITLE_GRAPHICS_ABOUT", _change_graphics, _graphics_text))
			list.append(_option(&"TITLE_EFFECTS", &"TITLE_EFFECTS_ABOUT", _change_effects, _effects_text))
			list.append(_option(&"TITLE_MIST", &"TITLE_MIST_ABOUT", _change_mist, _mist_text))
			list.append(_option(&"TITLE_SHAKE", &"TITLE_SHAKE_ABOUT", _change_shake, _shake_text))
			list.append(_back_word())
		&"quit":
			list.append(_word(&"TITLE_STAY", tr(&"QUIT_TITLE"), go_back))
			list.append(_word(&"TITLE_QUIT", tr(&"QUIT_BODY_MENU"), quit_wanted.emit))
	if list.size() > WIDE_PAGE:
		for one: BladeWord in list:
			one.size_of_letters = SMALL_LETTERS
	return list


func _word(text: StringName, about: String, action: Callable, value: String = "") -> BladeWord:
	var one: BladeWord = BladeWord.new()
	one.text = text
	one.about = about
	one.value = value
	# While the sword turns, the words that are leaving answer nothing.
	one.pressed.connect(func() -> void:
		if not _blade.is_turning():
			action.call())
	return one


func _back_word() -> BladeWord:
	return _word(&"HINT_BACK", tr(&"TITLE_BACK_ABOUT"), go_back)


## The change gets +1 or -1. Pressed, it goes up and starts again after the last one.
func _option(text: StringName, about: StringName, change: Callable, read: Callable) -> BladeWord:
	var one: BladeWord = _word(text, tr(about), change.bind(1, true), read.call())
	one.can_turn = true
	one.turned.connect(change.bind(false))
	for reader: Signal in [one.pressed, one.turned]:
		reader.connect(func(_way: int = 0) -> void: one.value = read.call())
	return one


func _change_sound(way: int, goes_round: bool) -> void:
	var volume: int = snappedi(Settings.volume, SOUND_STEP) + way * SOUND_STEP
	Settings.volume = 0 if goes_round and volume > 100 else volume
	_save_soon()


func _change_graphics(way: int, _goes_round: bool) -> void:
	Settings.graphics_quality = posmod(Settings.graphics_quality + way, 4)
	Settings.graphics_changed.emit()
	_save_soon()


func _change_effects(way: int, _goes_round: bool) -> void:
	Settings.effects_quality = posmod(Settings.effects_quality + way, 4)
	_save_soon()


func _change_mist(way: int, _goes_round: bool) -> void:
	Settings.mist = posmod(roundi(Settings.mist * 2.0) + way, 3) * 0.5
	Settings.graphics_changed.emit()
	_save_soon()


func _change_shake(way: int, _goes_round: bool) -> void:
	Settings.shake = posmod(roundi(Settings.shake * 2.0) + way, 3) * 0.5
	_save_soon()


func _sound_text() -> String:
	return str(Settings.volume)


func _graphics_text() -> String:
	return tr(StringName("QUALITY_%d" % Settings.graphics_quality))


func _effects_text() -> String:
	return tr(StringName("QUALITY_%d" % Settings.effects_quality))


func _mist_text() -> String:
	return "%d%%" % roundi(Settings.mist * 100.0)


func _shake_text() -> String:
	return "%d%%" % roundi(Settings.shake * 100.0)


## A button held down changes many times, and the disk is written once.
func _save_soon() -> void:
	_save_rest.start(SAVE_SECONDS)


func _save_now() -> void:
	if not _save_rest.is_stopped():
		_save_rest.stop()
		Settings.save()


func _on_chosen(one: BladeWord) -> void:
	_index = _blade.words().find(one)
	_say.text = one.about


func _write_keys() -> void:
	for child: Node in _keys.get_children():
		_keys.remove_child(child)
		child.queue_free()
	if _page == &"options":
		_keys.add_child(_arrows(true, &"TITLE_KEY_CHANGE"))
	_keys.add_child(_arrows(false, &"TITLE_KEY_CHOOSE"))
	_keys.add_child(KeyHints.make_hint(Settings.prompt(&"ui_accept"), &"HINT_SELECT"))
	if _page != &"main":
		_keys.add_child(KeyHints.make_hint(Settings.prompt(&"ui_cancel"), &"HINT_BACK"))


func _arrows(is_upright: bool, text: StringName) -> HBoxContainer:
	var hint: HBoxContainer = KeyHints.make_hint("", text)
	var pair: ArrowPair = ArrowPair.new()
	pair.is_upright = is_upright
	hint.get_child(0).get_child(0).hide()
	hint.get_child(0).add_child(pair)
	return hint


## Out of sight, nobody breathes, nothing is drawn, and the field comes back.
func _rest() -> void:
	var is_seen: bool = is_visible_in_tree()
	process_mode = Node.PROCESS_MODE_INHERIT if is_seen else Node.PROCESS_MODE_DISABLED
	_embers.emitting = is_seen and not Settings.reduced_motion
	_smoke.set_shader_parameter(&"speed", 0.0 if Settings.reduced_motion else 1.0)
	if not is_seen:
		_save_now()
		if is_inside_tree():
			get_tree().root.disable_3d = false


func _build_back() -> void:
	var back: ColorRect = ColorRect.new()
	back.color = NIGHT
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 8
	noise.frequency = 0.006
	noise.fractal_octaves = 4
	var clouds: NoiseTexture2D = NoiseTexture2D.new()
	clouds.width = 512
	clouds.height = 512
	clouds.seamless = true
	clouds.generate_mipmaps = true
	clouds.noise = noise
	_smoke.shader = preload("res://ui/title/title_smoke.gdshader")
	_smoke.set_shader_parameter(&"clouds", clouds)
	back.material = _smoke
	add_child(back)


func _build_stage() -> void:
	# The picture was drawn for 1920x1080. On other shapes it stays in the middle, and the dark goes on.
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	_stage.offset_left = -STAGE.x * 0.5
	_stage.offset_right = STAGE.x * 0.5
	_stage.offset_top = -STAGE.y * 0.5
	_stage.offset_bottom = STAGE.y * 0.5
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_letters("CROWN", Rect2(0.0, 232.0, 528.0, 150.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_letters("FALL", Rect2(1440.0, 232.0, 480.0, 150.0), HORIZONTAL_ALIGNMENT_LEFT)
	_stage.add_child(_hero)
	_build_floor()
	_blade.position = SWORD_AT
	_stage.add_child(_blade)
	_build_embers()
	var line: HBoxContainer = HBoxContainer.new()
	line.position = Vector2(SAY_LEFT, 1006.0)
	line.size = Vector2(STAGE.x - SAY_LEFT - 70.0, 46.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(line)
	_say.add_theme_font_size_override(&"font_size", 28)
	_say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_say.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.add_child(_say)
	_keys.add_theme_constant_override(&"separation", 24)
	line.add_child(_keys)


func _letters(text: String, place: Rect2, side: HorizontalAlignment) -> void:
	var font: FontVariation = FontVariation.new()
	font.base_font = preload("res://assets/fonts/cinzel.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	font.spacing_glyph = 5
	var metal: ShaderMaterial = ShaderMaterial.new()
	metal.shader = preload("res://ui/title/title_letters.gdshader")
	var label: Label = Label.new()
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	label.horizontal_alignment = side
	label.add_theme_font_override(&"font", font)
	label.add_theme_font_size_override(&"font_size", 108)
	label.add_theme_constant_override(&"outline_size", 0)
	label.add_theme_color_override(&"font_shadow_color", Color.TRANSPARENT)
	label.material = metal
	label.position = place.position
	label.size = place.size
	_stage.add_child(label)


## The hero goes down into the dark under the sword, and so do the sides of a wide screen.
func _build_floor() -> void:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.54, 0.88])
	gradient.colors = PackedColorArray([Color(NIGHT, 0.0), Color(NIGHT, 0.85), NIGHT])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0.0, 1.0)
	texture.width = 4
	texture.height = 256
	var shade: TextureRect = TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.position = Vector2(-STAGE.x, 518.0)
	shade.size = Vector2(STAGE.x * 3.0, 562.0)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(shade)
	var under: ColorRect = ColorRect.new()
	under.color = NIGHT
	under.position = Vector2(-STAGE.x, STAGE.y)
	under.size = Vector2(STAGE.x * 3.0, STAGE.y)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(under)


func _build_embers() -> void:
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.16, 0.34, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.86, 0.55), Color(1.0, 0.55, 0.18, 0.95), Color(1.0, 0.3, 0.05, 0.22), Color(1.0, 0.25, 0.03, 0.0)])
	var spark: GradientTexture2D = GradientTexture2D.new()
	spark.gradient = fade
	spark.fill = GradientTexture2D.FILL_RADIAL
	spark.fill_from = Vector2(0.5, 0.5)
	spark.fill_to = Vector2(1.0, 0.5)
	spark.width = 32
	spark.height = 32
	var light: CanvasItemMaterial = CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var life: Curve = Curve.new()
	life.add_point(Vector2(0.0, 1.0))
	life.add_point(Vector2(0.6, 0.8))
	life.add_point(Vector2(1.0, 0.0))
	_embers.texture = spark
	_embers.material = light
	_embers.amount = Settings.amount(EMBERS)
	_embers.lifetime = EMBER_SECONDS
	_embers.preprocess = EMBER_SECONDS
	_embers.position = Vector2(STAGE.x * 0.5, STAGE.y + 10.0)
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.emission_rect_extents = Vector2(STAGE.x * 0.55, 2.0)
	_embers.direction = Vector2.UP
	_embers.spread = 9.0
	_embers.gravity = Vector2.ZERO
	_embers.initial_velocity_min = 22.0
	_embers.initial_velocity_max = 82.0
	_embers.scale_amount_min = 0.22
	_embers.scale_amount_max = 0.75
	_embers.scale_amount_curve = life
	_stage.add_child(_embers)
