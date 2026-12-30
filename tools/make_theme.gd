extends SceneTree
## Writes ui/theme.tres, the only place with the colors and sizes of the interface.
## Also ui/number_font.tres, the letters of the damage over the enemies.
## Usage: godot --headless --path . -s res://tools/make_theme.gd

const IVORY: Color = Color("f2e7d1")
const MUTED: Color = Color("a9adb3")
const BRASS: Color = Color("a88953")
const GOLD: Color = Color("e5bd72")
const CAP: Color = Color("d4b789")
const COAL: Color = Color(0.063, 0.067, 0.086, 0.92)
const LIFE: Color = Color("a72b36")

var _theme: Theme = Theme.new()
var _plain: FontVariation


func _initialize() -> void:
	var serif: FontVariation = _font("cinzel", 600)
	_plain = _font("alegreya", 500)
	_theme.default_font = _plain
	ResourceSaver.save(_font("cinzel", 800), "res://ui/number_font.tres")
	_theme.default_font_size = 24
	_theme.set_color(&"font_color", &"Label", IVORY)
	_label(&"TitleLabel", 60, IVORY, serif)
	_label(&"HeadingLabel", 34, IVORY, serif)
	_label(&"BodyLabel", 24, Color("d2d1cc"))
	_label(&"MutedLabel", 22, MUTED)
	_label(&"CapLabel", 19, CAP, _spaced(3))
	_label(&"ValueLabel", 24, GOLD)
	_label(&"HudLabel", 24, IVORY)
	_label(&"HudHeading", 32, IVORY, serif)
	for hud: StringName in [&"HudLabel", &"HudHeading"]:
		_theme.set_constant(&"outline_size", hud, 6)
		_theme.set_color(&"font_outline_color", hud, Color(0, 0, 0, 0.7))
	_option(serif)
	_button()
	_panels()
	_bars()
	var line: StyleBoxLine = StyleBoxLine.new()
	line.color = Color(BRASS, 0.55)
	line.thickness = 1
	_theme.set_stylebox(&"separator", &"HSeparator", line)
	_theme.set_constant(&"separation", &"HSeparator", 28)
	_theme.set_constant(&"separation", &"VBoxContainer", 8)
	_theme.set_constant(&"separation", &"HBoxContainer", 16)
	print("THEME ", ResourceSaver.save(_theme, "res://ui/theme.tres"))
	quit()


func _font(file: String, weight: int) -> FontVariation:
	var font: FontVariation = FontVariation.new()
	font.base_font = load("res://assets/fonts/%s.ttf" % file)
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	# straight figures: 1.272 and not old style
	font.opentype_features = {"lnum": 1}
	return font


func _spaced(pixels: int) -> FontVariation:
	var font: FontVariation = _plain.duplicate()
	font.spacing_glyph = pixels
	return font


func _label(variation: StringName, size: int, color: Color, font: Font = null) -> void:
	_theme.set_type_variation(variation, &"Label")
	_theme.set_font_size(&"font_size", variation, size)
	_theme.set_color(&"font_color", variation, color)
	if font != null:
		_theme.set_font(&"font", variation, font)


## The big choices of a menu. MenuOption draws the ember behind the chosen one.
func _option(serif: Font) -> void:
	_theme.set_type_variation(&"MenuOption", &"Button")
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	empty.content_margin_left = 36
	empty.content_margin_right = 24
	empty.content_margin_top = 14
	empty.content_margin_bottom = 14
	for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		_theme.set_stylebox(state, &"MenuOption", empty)
	_theme.set_font(&"font", &"MenuOption", serif)
	_theme.set_font_size(&"font_size", &"MenuOption", 40)
	_theme.set_color(&"font_color", &"MenuOption", Color("d9d5ce"))
	for state: StringName in [&"font_focus_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		_theme.set_color(state, &"MenuOption", Color("ffe5b2"))
	_theme.set_color(&"font_disabled_color", &"MenuOption", Color("6b6d70"))


func _button() -> void:
	var normal: StyleBoxFlat = _flat(Color(0.055, 0.08, 0.105, 0.95), Color(BRASS, 0.6), 1)
	var focus: StyleBoxFlat = _flat(Color(0.35, 0.2, 0.12, 0.6), GOLD, 2)
	focus.draw_center = false
	var hover: StyleBoxFlat = _flat(Color(0.22, 0.15, 0.11, 0.95), GOLD, 1)
	_theme.set_stylebox(&"normal", &"Button", normal)
	_theme.set_stylebox(&"hover", &"Button", hover)
	_theme.set_stylebox(&"pressed", &"Button", hover)
	_theme.set_stylebox(&"focus", &"Button", focus)
	_theme.set_stylebox(&"disabled", &"Button", _flat(Color(0.04, 0.05, 0.065, 0.8), Color(BRASS, 0.2), 1))
	_theme.set_font_size(&"font_size", &"Button", 26)
	_theme.set_color(&"font_color", &"Button", IVORY)
	_theme.set_color(&"font_focus_color", &"Button", Color("ffe5b2"))
	_theme.set_color(&"font_hover_color", &"Button", Color("ffe5b2"))
	_theme.set_color(&"font_disabled_color", &"Button", Color("6b6d70"))


func _flat(fill: Color, border: Color, width: int, margin: float = 14.0) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_content_margin_all(margin)
	return box


func _panels() -> void:
	var panel: StyleBoxTexture = StyleBoxTexture.new()
	panel.texture = load("res://assets/ui/panel.svg")
	panel.set_texture_margin_all(44)
	panel.set_content_margin_all(38)
	_theme.set_stylebox(&"panel", &"PanelContainer", panel)
	_theme.set_type_variation(&"BadgePanel", &"PanelContainer")
	var badge: StyleBoxFlat = _flat(Color(COAL, 0.8), Color(BRASS, 0.5), 0, 18.0)
	badge.border_width_bottom = 1
	_theme.set_stylebox(&"panel", &"BadgePanel", badge)
	_theme.set_type_variation(&"KeyPanel", &"PanelContainer")
	var key: StyleBoxFlat = _flat(Color("0e141b"), Color("968367"), 1, 4.0)
	key.set_corner_radius_all(5)
	key.content_margin_left = 10
	key.content_margin_right = 10
	_theme.set_stylebox(&"panel", &"KeyPanel", key)
	_theme.set_type_variation(&"SlotPanel", &"PanelContainer")
	_theme.set_stylebox(&"panel", &"SlotPanel", _flat(Color(0.05, 0.07, 0.09, 0.94), Color("46505a"), 1, 8.0))


func _bars() -> void:
	var back: StyleBoxFlat = _flat(Color("070a0e"), Color("937759"), 1, 2.0)
	for bar: Array in [[&"LifeBar", LIFE], [&"XpBar", Color("cbab6c")], [&"BossBar", Color("7d2430")]]:
		_theme.set_type_variation(bar[0], &"ProgressBar")
		_theme.set_stylebox(&"background", bar[0], back)
		var fill: StyleBoxFlat = _flat(bar[1], bar[1], 0, 0.0)
		fill.border_color = (bar[1] as Color).lightened(0.25)
		fill.border_width_top = 2
		fill.set_expand_margin_all(-2.0)
		_theme.set_stylebox(&"fill", bar[0], fill)
