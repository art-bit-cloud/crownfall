class_name RarityGlow
extends RefCounted
## Repaints the parts of a model whose material is called "glow" with the color of a rarity.

const ENERGY: Array[float] = [0.5, 1.5, 1.9, 1.7]


static func paint(model: Node, rarity: int) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Rarity.COLORS[rarity].darkened(0.6)
	material.emission_enabled = true
	var light: Color = Rarity.COLORS[rarity]
	light.s = minf(light.s * 1.6, 1.0)
	material.emission = light
	material.emission_energy_multiplier = ENERGY[rarity]
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			if mesh.mesh.surface_get_material(surface).resource_name == "glow":
				mesh.set_surface_override_material(surface, material)
