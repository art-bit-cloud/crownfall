class_name AllyPlate
extends Control
## One ally: portrait, name, health, guard and buffs.

const ART: String = "res://assets/ui/crownfall_b/"
const SHADE: Texture2D = preload(ART + "paineis/sombra.png")
const RING: Texture2D = preload(ART + "retratos/moldura.png")
const PORTRAIT: Rect2 = Rect2(0.0, 0.0, 74.0, 74.0)

var status: StatusComponent
var _portrait: Texture2D
var _name: Label
var _bar: HudBar = HudBar.new()
var _row: BuffRow = BuffRow.new()


func _init(p_status: StatusComponent, hero: HeroClass, title: String) -> void:
	status = p_status
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(278.0, 74.0)
	_portrait = HudArt.portrait(hero)
	_name = GameScreen.make_label(title, &"HudLabel")
	_name.position = Vector2(82.0, 0.0)
	add_child(_name)
	_bar.skin_ground = preload(ART + "barras/aliado_base.png")
	_bar.skin_fill = preload(ART + "barras/aliado_vida.png")
	_bar.skin_frame = preload(ART + "barras/aliado_aro.png")
	_bar.position = Vector2(82.0, 43.0)
	_bar.size = Vector2(186.0, 16.0)
	add_child(_bar)
	_row.side = 32.0
	_row.position = Vector2(284.0, 35.0)
	add_child(_row)
	_row.follow(status)
	status.received.connect(func(buff: BuffData, _from: StatusComponent, heals: int) -> void:
		if buff.kind == BuffData.Kind.MEND and heals > 0:
			_bar.part = float(status.health.health) / status.health.max_health
			_bar.fill(float(heals) / status.health.max_health, 0.3, buff.look.birth_seconds))


func _draw() -> void:
	draw_texture_rect(SHADE, Rect2(-120.0, -42.0, 480.0, 150.0), false)
	if _portrait != null:
		draw_texture_rect(_portrait, PORTRAIT, false)
	draw_texture_rect(RING, PORTRAIT, false)


func _process(_delta: float) -> void:
	if not is_instance_valid(status):
		return
	_bar.part = float(status.health.health) / status.health.max_health
	_bar.shield = status.shield_part()
