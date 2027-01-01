"""The gauntlets of the Lutador, from the model of Meshy (art/meshy/fighter_gauntlet_v1.glb): five fingers, where the first ones had six.
Writes art/gear/Manopla_Lutador_D.glb and _E.glb in the place, size and turn of the old ones, the left one a mirror of the right.
Usage: blender -b --factory-startup --python art/gauntlet.py; then make_models.py -- fists"""
import os

import bpy
from mathutils import Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
# the fingers up, as the old files. A little shorter than it came, for the cuff to go around the forearm
TURN = Matrix.Diagonal((-1, 1, -1, 1))
SIZE = (0.222, 0.222, 0.210)
MOVE = (-0.019, 0.011, 0.034)

for side, sign in (("D", 1), ("E", -1)):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "meshy", "fighter_gauntlet_v1.glb"))
    ob = next(o for o in bpy.data.objects if o.type == "MESH")
    place = Matrix.Diagonal((sign, 1, 1, 1)) @ Matrix.Translation(MOVE) @ Matrix.Diagonal((*SIZE, 1)) @ TURN @ ob.matrix_world
    ob.parent = None
    ob.matrix_world = Matrix.Identity(4)
    ob.data.transform(place)
    if place.determinant() < 0:
        ob.data.flip_normals()
    ob.name = ob.data.name = "Manopla_Lutador_" + side
    paint = ob.data.materials[0]
    paint.name = "Manopla_Lutador"
    nodes = paint.node_tree
    for node in nodes.nodes:
        if node.type == "TEX_IMAGE":
            to = {link.to_node.type for link in node.outputs[0].links}
            node.image.name = "Crownfall_Manopla_" + ("normal" if "NORMAL_MAP" in to else "rm" if "SEPARATE_COLOR" in to else "basecolor")
    for other in [o for o in bpy.data.objects if o != ob]:
        bpy.data.objects.remove(other)
    bpy.ops.export_scene.gltf(filepath=os.path.join(HERE, "gear", ob.name + ".glb"), export_format="GLB", export_yup=True, export_animations=False)
    print("INFO %s: %d faces, %s m, %s" % (ob.name, len(ob.data.polygons), [round(v, 3) for v in ob.dimensions], sorted(i.name for i in bpy.data.images)))
