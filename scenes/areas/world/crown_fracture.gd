class_name CrownFracture
extends Node
## The Fracture of the Crown: the sky that breaks a little more with each king that falls. It is drawn by field_sky.gdshader, so everything of the
## world stands before it and no walk moves it. Here is only how far it opened. It reads the campaign and never writes in it.
## In a match of several players the stage is a number of the world: who has the campaign tells it to the others, and they call hold().
## "-- --mundo --fratura" or "--fratura=1" shows a stage without any king, and opens the panel with F8.

const LOOK: FractureLook = preload("res://data/fracture/fracture_look.tres")
const MASK: Texture2D = preload("res://assets/map/fracture/fracture.png")
const BEAT: StringName = &"fracture_beat"
## Only this stage has its drawing. The next ones wait for the approval of the owner: more kings show the last one that is ready.
const READY: int = 1

var look: FractureLook = LOOK
var stage: int = 0
var is_on: bool = true
## 0 in the day, 1 in the whole night.
var night: float = 0.0
## The quality that is drawn: the one of the settings, or the one of the panel.
var level: int = -1

var _held: int = -1
var _open: float = 0.0
var _time: float = 0.0
var _sky: ShaderMaterial


## One king, one stage: lesser bosses are not in this list, because Campaign does not take them.
static func stage_of(campaign: Campaign) -> int:
	return clampi(campaign.fallen.size(), 0, Campaign.KINGS)


## The stage given by the arguments, or -1.
static func asked() -> int:
	for word: String in OS.get_cmdline_user_args():
		if word == "--fratura":
			return READY
		if word.begins_with("--fratura="):
			return clampi(int(word.get_slice("=", 1)), 0, Campaign.KINGS)
	return -1


func begin(sky: ShaderMaterial) -> void:
	name = "CrownFracture"
	_sky = sky
	_sky.set_shader_parameter(&"fracture", MASK)
	Settings.graphics_changed.connect(paint)
	hold(asked())
	stage = _held if _held >= 0 else stage_of(Session.campaign)
	_open = _wanted()
	paint()
	_tell()
	if OS.is_debug_build() and asked() >= 0:
		add_child(FracturePanel.new())


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(BEAT, Vector3(1.0, 0.0, 0.0))


## Shows this stage whatever the campaign says. -1 goes back to it.
func hold(asked_stage: int) -> void:
	_held = asked_stage


## Opens the last stage again before the eyes.
func replay() -> void:
	_open = maxf(_wanted() - 1.0, 0.0)
	paint()


## The numbers that do not change by themselves. Each time, the engine draws the light of the sky again: never in each picture.
func paint() -> void:
	var drawn: int = level if level >= 0 else Settings.graphics_quality
	_sky.set_shader_parameter(&"fracture_level", drawn if is_on and maxf(_open, _wanted()) > 0.0 else -1)
	_sky.set_shader_parameter(&"fracture_core", look.core)
	_sky.set_shader_parameter(&"fracture_gold", look.gold)
	_sky.set_shader_parameter(&"fracture_power", look.power * lerpf(1.0, look.night_power, night))
	_sky.set_shader_parameter(&"fracture_wide", look.wide)
	_sky.set_shader_parameter(&"fracture_motes", look.motes)


func _wanted() -> float:
	return float(mini(stage, READY))


func _process(delta: float) -> void:
	var now: int = _held if _held >= 0 else stage_of(Session.campaign)
	if now != stage:
		stage = now
		paint()
	if _open != _wanted():
		_open = move_toward(_open, _wanted(), delta / look.open_seconds)
		if _open == 0.0:
			paint()
	_time += delta
	_tell()


func _tell() -> void:
	var beat: float = 1.0 - look.beat_depth * (0.5 + 0.5 * cos(_time * TAU / look.beat_seconds))
	RenderingServer.global_shader_parameter_set(BEAT, Vector3(beat, _open, fposmod(_time * 0.035, 4096.0)))
