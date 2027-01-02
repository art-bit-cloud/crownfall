class_name MainMenu
extends GameScreen
## The first screen: the ruin over the valley with the hero of the saved match, and the choices on the dark stone at the left (docs/estudos/menu_cinema).
## The scene is a view of its own (TitleView), that stays behind the screens of class and looks too.

signal continued
signal new_game
signal class_wanted
signal body_wanted
signal quit_wanted

const STAGE: Vector2 = Vector2(1920.0, 1080.0)
const NAME_AT: Vector2 = Vector2(444.0, 158.0)
const NAME_SIZE: float = 0.88
const LIST_AT: Vector2 = Vector2(204.0, 376.0)
## From the foot of the list to the small line, and from there to what is said.
const SAY_DROP: float = 36.0
const SOUND_STEP: int = 5
const SAVE_SECONDS: float = 0.4
## Pictures by second of the menu alone. 0: as many as the card gives.
const MENU_RATES: Array[int] = [30, 60, 120, 0]
## How much light stays in the scene while the options are read.
const READING: float = 0.62

var _page: StringName = &"main"
## Which word of the page burns.
var _index: int = 0
var view: TitleView
var _list: TitleList = TitleList.new()
var _stage: Control = Control.new()
var _left: Control = Control.new()
var _ornament: TextureRect = TextureRect.new()
var _shade: TextureRect
var _sounds: TitleSounds
var _rate_before: int = -1
var _calming: Tween
var _say: Label = make_label("", &"BodyLabel")
var _keys: HBoxContainer = HBoxContainer.new()
var _save_rest: Timer = Timer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade = _shade_left(0.56)
	_shade.modulate.a = 0.0
	add_child(_shade)
	_build_stage()
	_save_rest.one_shot = true
	_save_rest.timeout.connect(Settings.save)
	add_child(_save_rest)
	_list.chosen.connect(_on_chosen)
	Settings.device_changed.connect(_write_keys)
	visibility_changed.connect(_rest)
	_rest()


func _exit_tree() -> void:
	_save_now()
	close_view()


func _process(_delta: float) -> void:
	# the field of the game is not drawn behind the title; behind the curtain it is, to have it ready
	if view != null:
		get_tree().root.disable_3d = not get_viewport().gui_disable_input


## Puts the scene behind all the screens. It lives until the match begins.
func open_view() -> void:
	if view != null:
		return
	view = TitleView.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_parent().add_child(view)
	get_parent().move_child(view, 0)
	_sounds = TitleSounds.new()
	_sounds.world = view.world
	view.add_child(_sounds)
	_set_rate(true)


func close_view() -> void:
	if view == null:
		return
	view.queue_free()
	view = null
	_sounds = null
	modulate.a = 1.0
	_set_rate(false)
	if is_inside_tree():
		get_tree().root.disable_3d = false


## The words go out and the lens begins to go to the hero, while the curtain of the match comes.
func leave() -> void:
	if view == null or Settings.reduced_motion or not is_visible_in_tree():
		return
	view.world.come_near(true, 2.4)
	var out: Tween = create_tween()
	out.tween_property(self, ^"modulate:a", 0.0, 0.45)
	await out.finished


## The scene shows this class or this face while it is being chosen, near and from the front.
func try_class(hero: HeroClass) -> void:
	view.world.show_hero(hero)
	view.world.come_near(true)
	view.world.face(0)


func try_look(look: BodyLook, rarity: int) -> void:
	view.world.visual.take_look(look)
	view.world.visual.wear(rarity)
	view.world.come_near(true)


func opened() -> void:
	_page = &"main"
	_index = 0
	_refresh()


func returned() -> void:
	_refresh()


func first_focus() -> Control:
	var words: Array[TitleWord] = _list.words()
	_index = clampi(_index, 0, words.size() - 1)
	while words[_index].disabled:
		_index += 1
	return words[_index]


## They stand on the other side.
func hints() -> Array[Array]:
	return []


func go_back() -> void:
	_turn_to(&"quit" if _page == &"main" else &"main")


func page() -> StringName:
	return _page


## The word of the page with this text.
func word(text: StringName) -> TitleWord:
	for one: TitleWord in _list.words():
		if one.text == text:
			return one
	return null


func _refresh() -> void:
	# The words are made again, and the stack must not look for the old ones.
	last_focus = null
	if view != null:
		view.world.show_hero()
		view.world.set_kings(Session.campaign.fallen.size() if Session.has_save() else 0)
		view.world.face(-1)
	_list.cut(_words_of(_page), false, _index)
	first_focus()
	_settle()


func _turn_to(page_name: StringName, index: int = 0) -> void:
	if _list.is_turning():
		return
	_page = page_name
	_index = index
	_list.cut(_words_of(_page), true, index)
	_settle()


## The lens, the light and the texts of this page.
func _settle() -> void:
	_write_keys()
	_place_say()
	var is_read: bool = _page == &"options"
	if view != null:
		view.world.come_near(_page == &"hero")
	if _calming != null:
		_calming.kill()
	_calming = create_tween().set_parallel()
	var seconds: float = 0.01 if Settings.reduced_motion else 0.5
	_calming.tween_property(_shade, ^"modulate:a", 0.75 if _page != &"main" else 0.0, seconds)
	if view != null:
		_calming.tween_property(view.world, ^"calm", READING if is_read else 1.0, seconds)


func _words_of(page_name: StringName) -> Array[TitleWord]:
	var list: Array[TitleWord] = []
	var has_save: bool = Session.has_save()
	match page_name:
		&"main":
			list.append(_word(&"CONTINUE", "", continued.emit))
			list.append(_word(&"NEW_GAME", "", new_game.emit))
			list.append(_word(&"TITLE_HERO", "", _turn_to.bind(&"hero")))
			# without a match there is nothing to go on with, nor a hero to change
			list[0].disabled = not has_save
			list[2].disabled = not has_save
			list.append(_word(&"TITLE_OPTIONS", "", _turn_to.bind(&"options")))
			list.append(_word(&"QUIT_SHORT", "", _turn_to.bind(&"quit")))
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
			list.append(_option(&"TITLE_RATE", &"TITLE_RATE_ABOUT", _change_rate, _rate_text))
			list.append(_back_word())
		&"quit":
			list.append(_word(&"TITLE_STAY", tr(&"QUIT_TITLE"), go_back))
			list.append(_word(&"TITLE_QUIT", tr(&"QUIT_BODY_MENU"), quit_wanted.emit))
	return list


func _word(text: StringName, about: String, action: Callable, value: String = "") -> TitleWord:
	var one: TitleWord = TitleWord.new()
	one.text = text
	one.about = about
	one.value = value
	# While the page changes, the words that are leaving answer nothing.
	one.pressed.connect(func() -> void:
		if not _list.is_turning():
			action.call())
	return one


func _back_word() -> TitleWord:
	return _word(&"HINT_BACK", "", go_back)


## The change gets +1 or -1. Pressed, it goes up and starts again after the last one.
func _option(text: StringName, about: StringName, change: Callable, read: Callable) -> TitleWord:
	var one: TitleWord = _word(text, tr(about), change.bind(1, true), read.call())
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


func _change_rate(way: int, _goes_round: bool) -> void:
	Settings.menu_fps = MENU_RATES[posmod(MENU_RATES.find(Settings.menu_fps) + way, MENU_RATES.size())]
	_set_rate(view != null)
	_save_soon()


## The limit is only of the title. The match gets back the one it had.
func _set_rate(is_here: bool) -> void:
	if is_here:
		if _rate_before < 0:
			_rate_before = Engine.max_fps
		Engine.max_fps = Settings.menu_fps
	elif _rate_before >= 0:
		Engine.max_fps = _rate_before
		_rate_before = -1


func _rate_text() -> String:
	return str(Settings.menu_fps) if Settings.menu_fps > 0 else tr(&"TITLE_RATE_FREE")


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


func _on_chosen(one: TitleWord) -> void:
	_index = _list.words().find(one)
	if _page == &"main":
		_say.text = _about_save()
	else:
		_say.text = one.about
	_ornament.visible = _say.text != ""


## Who waits in the saved match and how many kings fell to him. Nothing without one.
func _about_save() -> String:
	if not Session.has_save():
		return ""
	return "%s\n%s" % [tr(&"TITLE_SAVE_HERO") % [tr(Session.hero.name_key), Session.level], tr(&"TITLE_SAVE_KINGS") % [Session.campaign.fallen.size(), Campaign.KINGS]]


func _place_say() -> void:
	var foot: float = LIST_AT.y + _list.tall() + SAY_DROP
	_ornament.position = Vector2(LIST_AT.x - 4.0, foot)
	_say.position = Vector2(LIST_AT.x - 4.0, foot + 18.0)


func _write_keys() -> void:
	for child: Node in _keys.get_children():
		_keys.remove_child(child)
		child.queue_free()
	if _page == &"options":
		_keys.add_child(_arrows(false, &"TITLE_KEY_CHANGE"))
	_keys.add_child(_arrows(true, &"TITLE_KEY_CHOOSE"))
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


## Out of sight, its words do nothing.
func _rest() -> void:
	var is_seen: bool = is_visible_in_tree()
	process_mode = Node.PROCESS_MODE_INHERIT if is_seen else Node.PROCESS_MODE_DISABLED
	if not is_seen:
		_save_now()
		if view != null:
			view.world.calm = 1.0


func _build_stage() -> void:
	# Places come from a picture of 1920x1080, in the middle of any other shape.
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	_stage.offset_left = -STAGE.x * 0.5
	_stage.offset_right = STAGE.x * 0.5
	_stage.offset_top = -STAGE.y * 0.5
	_stage.offset_bottom = STAGE.y * 0.5
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_left)
	var title: TitleLogo = TitleLogo.new()
	title.position = NAME_AT
	title.scale = Vector2.ONE * NAME_SIZE
	_left.add_child(title)
	_list.position = LIST_AT
	_left.add_child(_list)
	var gold: Gradient = Gradient.new()
	gold.colors = PackedColorArray([Color(0.86, 0.66, 0.36, 0.9), Color(0.86, 0.66, 0.36, 0.0)])
	gold.offsets = PackedFloat32Array([0.45, 1.0])
	var line: GradientTexture2D = GradientTexture2D.new()
	line.gradient = gold
	line.height = 2
	_ornament.texture = line
	_ornament.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ornament.size = Vector2(150.0, 2.0)
	_ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(_ornament)
	_say.add_theme_font_size_override(&"font_size", 27)
	_say.add_theme_color_override(&"font_color", Color(0.84, 0.79, 0.68))
	_say.add_theme_constant_override(&"line_spacing", 0)
	_say.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.45))
	_say.add_theme_constant_override(&"outline_size", 6)
	_say.size = Vector2(620.0, 80.0)
	_say.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left.add_child(_say)
	_keys.add_theme_constant_override(&"separation", 28)
	_keys.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_keys.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_keys.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_keys.offset_right = -58.0
	_keys.offset_bottom = -42.0
	_keys.modulate.a = 0.85
	add_child(_keys)
