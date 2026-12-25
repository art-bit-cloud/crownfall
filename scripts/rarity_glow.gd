class_name RarityGlow
extends RefCounted
## Repaints the parts of a model whose material is called "glow" with the color of a rarity.

const ENERGY: Array[float] = [0.5, 1.2, 1.5, 1.6]


static func paint(model: Node, rarity: int) -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Rarity.COLORS[rarity].darkened(0.6)
	material.emission_enabled = true
	material.emission = Rarity.COLORS[rarity]
	material.emission_energy_multiplier = ENERGY[rarity]
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for surface: int in mesh.mesh.get_surface_count():
			if mesh.mesh.surface_get_material(surface).resource_name == "glow":
				mesh.set_surface_override_material(surface, material)
