class_name NightFinish
extends Node3D
## The gothic finish of the picture: a sheet in front of the camera, drawn before anything transparent.
## "-- --plain" leaves it out, to compare.

const FINISH: Shader = preload("res://scenes/areas/shaders/gothic.gdshader")

## The sheet, or null with --plain.
var material: ShaderMaterial


func _ready() -> void:
	_keep_solid.call_deferred()
	if OS.get_cmdline_user_args().has("--plain"):
		return
	material = ShaderMaterial.new()
	material.shader = FINISH
	material.render_priority = Material.RENDER_PRIORITY_MIN
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.mesh = QuadMesh.new()
	sheet.material_override = material
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.extra_cull_margin = 16000.0
	add_child(sheet)


## Pieces that fade with distance are drawn as transparent, after the finish, and would keep the old colors.
func _keep_solid() -> void:
	for node: Node in get_parent().find_children("*", "GeometryInstance3D", true, false):
		var piece: GeometryInstance3D = node as GeometryInstance3D
		# Particles are transparent anyway.
		if piece is CPUParticles3D or piece.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF:
			continue
		piece.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if piece is MultiMeshInstance3D:
			# the blades shrink by themselves until 46 m; the block is up to 9 m wide around its middle
			piece.visibility_range_end = 56.0
