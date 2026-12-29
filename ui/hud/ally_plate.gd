class_name AllyPlate
extends Control
## One ally: name, health, guard and buffs.

const WIDE: float = 250.0

var status: StatusComponent
var _name: Label
var _bar: HudBar = HudBar.new()
var _row: BuffRow = BuffRow.new()


func _init(p_status: StatusComponent, title: String) -> void:
	status = p_status
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, 92.0)
	_name = GameScreen.make_label(title, &"HudLabel")
	add_child(_name)
	_bar.position = Vector2(0.0, 30.0)
	_bar.size = Vector2(WIDE, 14.0)
	add_child(_bar)
	_row.side = 34.0
	_row.position = Vector2(0.0, 52.0)
	add_child(_row)
	_row.follow(status)
	status.received.connect(func(buff: BuffData, _from: StatusComponent, heals: int) -> void:
		if buff.kind == BuffData.Kind.MEND and heals > 0:
			_bar.part = float(status.health.health) / status.health.max_health
			_bar.fill(float(heals) / status.health.max_health, 0.3, buff.look.birth_seconds))


func _process(_delta: float) -> void:
	if not is_instance_valid(status):
		return
	_bar.part = float(status.health.health) / status.health.max_health
	_bar.shield = status.shield_part()
