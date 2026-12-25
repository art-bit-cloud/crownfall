class_name ItemCard
extends PanelContainer
## Shows a better item for 6 s. One key equips it, without opening a menu.

const SHOW_SECONDS: float = 6.0

var item: ItemInstance

var _time_left: float = 0.0
var _style: StyleBoxFlat = StyleBoxFlat.new()

@onready var _icon: RarityIcon = %Icon
@onready var _name: Label = %ItemName
@onready var _rarity: Label = %RarityName
@onready var _story: Label = %Story
@onready var _gain: Label = %Gain
@onready var _hint: Label = %EquipHint
@onready var _timer: ProgressBar = %Timer


func _ready() -> void:
	_style.bg_color = Color(0.07, 0.09, 0.13, 0.94)
	_style.set_border_width_all(4)
	_style.set_corner_radius_all(10)
	_style.set_content_margin_all(20)
	add_theme_stylebox_override(&"panel", _style)
	_timer.max_value = SHOW_SECONDS
	hide()


func _process(delta: float) -> void:
	if not visible:
		return
	_time_left -= delta
	_timer.value = _time_left
	if _time_left <= 0.0:
		clear()


func show_item(new_item: ItemInstance, gain: int) -> void:
	item = new_item
	_time_left = SHOW_SECONDS
	var color: Color = Rarity.COLORS[item.rarity]
	_style.border_color = color
	_icon.rarity = item.rarity
	_name.text = item.name_key()
	_rarity.text = item.kind_text()
	_story.text = item.story_key()
	_rarity.modulate = color
	_gain.text = tr(&"POWER_GAIN") % gain
	_hint.text = tr(&"EQUIP_HINT") % Settings.prompt(&"equip")
	show()
	pivot_offset = Vector2(size.x, size.y * 0.5)
	scale = Vector2(0.7, 0.7)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func clear() -> void:
	item = null
	hide()
