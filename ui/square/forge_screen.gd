class_name ForgeScreen
extends SquareScreen
## Gold for strength: each reinforcement makes all the equipment 3% stronger, up to one for each level.


func _name() -> StringName:
	return &"SQUARE_FORGE"


func _do(_index: int) -> StringName:
	return &"equip_armor" if Session.reinforce() else &"ui_denied"


func _fill() -> void:
	var limit: int = Formulas.forge_limit(Session.level)
	_about.text = "%s\n%s" % [tr(&"FORGE_ABOUT"), tr(&"FORGE_NOW") % [Session.forge, limit]]
	if Session.forge >= limit:
		rows[0].tell(tr(&"FORGE_DO"), tr(&"FORGE_FULL"), "", false)
		return
	var attack: float = Session.get_attack()
	var life: int = Session.get_max_health()
	Session.forge += 1
	var gain: String = tr(&"FORGE_ATTACK") % [Hud.thousands(roundi(attack)), Hud.thousands(roundi(Session.get_attack()))]
	# without an armour the life stays the same, and then it is not said
	if Session.get_max_health() > life:
		gain += "  ·  " + tr(&"FORGE_LIFE") % [Hud.thousands(life), Hud.thousands(Session.get_max_health())]
	Session.forge -= 1
	rows[0].tell(tr(&"FORGE_DO"), gain, tr(&"GOLD_AMOUNT") % Hud.thousands(Formulas.forge_cost(Session.forge)), Session.can_reinforce())
