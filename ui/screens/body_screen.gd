class_name BodyScreen
extends GameScreen
## Man or woman, the hair and the helm of the warrior, seen at once on the hero of the hall. Every line goes to its next value.

signal previewed(look: BodyLook, rarity: int)
signal turned(quarters: int)
signal left

## The armors that can be tried here. It changes only the picture, not what the hero has.
const ARMORS: Dictionary[int, StringName] = {-1: &"BODY_ARMOR_EAGLE", Rarity.EPIC: &"BODY_ARMOR_STEEL", Rarity.LEGENDARY: &"BODY_ARMOR_DRAGON"}

var _look: BodyLook = BodyLook.new()
var _rarity: int = -1
var _quarters: int = 0
var _action: Callable
var _sex: MenuOption
var _hair: MenuOption
var _mask: MenuOption
var _helm: MenuOption
var _armor: MenuOption
var _done: MenuOption


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade_left())
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 116
	box.offset_right = 760
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(box)
	box.add_child(make_label(&"BODY_TITLE", &"TitleLabel"))
	box.add_child(HSeparator.new())
	_sex = make_option(&"", _change_sex)
	_hair = make_option(&"", _change_hair.bind(1))
	_mask = make_option(&"", _change_mask.bind(1))
	_helm = make_option(&"", _change_helm)
	_armor = make_option(&"", _change_armor.bind(1))
	for option: MenuOption in [_sex, _hair, _mask, _helm]:
		box.add_child(option)
	box.add_child(HSeparator.new())
	box.add_child(make_label(&"BODY_TRY", &"CapLabel"))
	box.add_child(_armor)
	box.add_child(make_option(&"BODY_TURN", _turn))
	box.add_child(HSeparator.new())
	_done = make_option(&"", func() -> void: _action.call(_look.copy()))
	box.add_child(_done)


## The action gets the look that was chosen.
func ask(now: BodyLook, rarity: int, done: StringName, action: Callable) -> BodyScreen:
	_look = now.copy()
	_rarity = rarity if ARMORS.has(rarity) else -1
	_quarters = 0
	_done.text = done
	_action = action
	return self


func opened() -> void:
	_show()


func returned() -> void:
	_show()


func first_focus() -> Control:
	return _sex


func hints() -> Array[Array]:
	return [[&"ui_accept", &"HINT_CHANGE"], [&"ui_cancel", &"HINT_BACK"]]


func go_back() -> void:
	left.emit()
	stack.back()


func _change_sex() -> void:
	_look.sex = BodyLook.FEMALE if _look.sex == BodyLook.MALE else BodyLook.MALE
	_show()


## A new hair is seen, so the helm goes off.
func _change_hair(step: int) -> void:
	_look.hair = BodyLook.HAIRS[posmod(BodyLook.HAIRS.find(_look.hair) + step, BodyLook.HAIRS.size())]
	_look.shows_helm = false
	_show()


func _change_mask(step: int) -> void:
	_look.mask = BodyLook.MASKS[posmod(BodyLook.MASKS.find(_look.mask) + step, BodyLook.MASKS.size())]
	_look.shows_helm = false
	_show()


func _change_helm() -> void:
	_look.shows_helm = not _look.shows_helm
	_show()


func _change_armor(step: int) -> void:
	var known: Array[int] = ARMORS.keys()
	_rarity = known[posmod(known.find(_rarity) + step, known.size())]
	_show()


func _turn() -> void:
	_quarters = (_quarters + 1) % 4
	turned.emit(_quarters)


func _show() -> void:
	_sex.text = "%s: %s" % [tr(&"BODY_SEX"), tr(&"BODY_FEMALE" if _look.sex == BodyLook.FEMALE else &"BODY_MALE")]
	_hair.text = "%s: %s" % [tr(&"BODY_HAIR"), tr(BodyLook.hair_key(_look.hair))]
	_mask.text = "%s: %s" % [tr(&"BODY_MASK"), tr(BodyLook.mask_key(_look.mask))]
	_helm.text = "%s: %s" % [tr(&"BODY_HELM"), tr(&"BODY_HELM_ON" if _look.shows_helm else &"BODY_HELM_OFF")]
	_armor.text = "%s: %s" % [tr(&"BODY_ARMOR"), tr(ARMORS[_rarity])]
	previewed.emit(_look, _rarity)
