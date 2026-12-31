"""Monta o Riok parado: corpo, seis braços extras e o aro.
blender -b --factory-startup --python art/riok.py -- saida.glb
Cada braço é dobrado ao longo de uma curva (ombro, cotovelo, pulso, ponta) e guarda os grupos
<nome>_upper, <nome>_fore e <nome>_hand, para o esqueleto que vem depois."""
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)

def load(name):
    old = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, "meshy", name))
    new = [o for o in bpy.data.objects if o not in old]
    mesh = next(o for o in new if o.type == "MESH")
    mesh.data.transform(mesh.matrix_world)
    mesh.parent = None; mesh.matrix_world = Matrix()
    for o in new:
        if o is not mesh: bpy.data.objects.remove(o)
    return mesh

# nome: x da ilha na folha, pontos na folha (x, z), pontos no corpo (x, y, z), grossura, frente de cada trecho
# (o bíceps vira para dentro da dobra; a palma continua para a frente)
F = (0, -1, 0)
ARMS = {
    "high_r": ((-.96, -.72), [(-.832, -.49), (-.851, -.107), (-.827, .285), (-.873, .61)],
        [(-.17, .10, .49), (-.42, .17, .87), (-.19, .14, 1.07), (-.24, .11, 1.29)], .75, [(.6, -.8, .3), (.2, -1, .2), F]),
    "high_l": ((-.67, -.41), [(-.556, -.49), (-.495, -.117), (-.506, .256), (-.52, .61)],
        [(.17, .10, .49), (.42, .17, .87), (.20, .14, 1.07), (.15, .11, 1.29)], .75, [(-.6, -.8, .3), (-.2, -1, .2), F]),
    "low_r": ((-.30, -.07), [(-.183, -.503), (-.23, -.126), (-.207, .275), (-.2, .61)],
        [(-.22, .10, .42), (-.50, .15, .40), (-.525, .08, .70), (-.545, .04, .93)], .68, [(0, -.7, .7), (.2, -1, 0), F]),
    "low_l": ((-.03, .22), [(.069, -.503), (.116, -.126), (.106, .275), (.125, .59)],
        [(.22, .10, .42), (.50, .15, .40), (.525, .08, .70), (.545, .04, .93)], .68, [(0, -.7, .7), (-.2, -1, 0), F]),
    "pray_r": ((.25, .60), [(.461, -.47), (.32, -.107), (.489, .247), (.517, .59)],
        [(-.205, .045, .455), (-.325, -.125, .205), (-.055, -.30, .20), (-.022, -.29, .44)], .70, [F, F, F]),
    "pray_l": ((.63, .96), [(.75, -.47), (.89, -.107), (.713, .256), (.685, .59)],
        [(.205, .045, .455), (.325, -.125, .205), (.055, -.30, .20), (.022, -.29, .44)], .70, [F, F, F]),
}
BEND = .38   # parte de cada trecho usada para arredondar a dobra

def path(pts, u):
    """Ponto e direção na linha arredondada; u de 0 a 3, inteiro em cada junta."""
    k = min(2, max(0, int(math.floor(u)))); f = u - k
    a, b = pts[k], pts[k + 1]
    if f < BEND and k > 0:    j, s = k, f / BEND * .5 + .5
    elif f > 1 - BEND and k < 2: j, s = k + 1, (f - 1 + BEND) / BEND * .5
    else: return a.lerp(b, f), (b - a).normalized()
    p0 = pts[j].lerp(pts[j - 1], BEND); p2 = pts[j].lerp(pts[j + 1], BEND); p1 = pts[j]
    return p0.lerp(p1, s).lerp(p1.lerp(p2, s), s), p0.lerp(p1, s).lerp(p1.lerp(p2, s), s) and ((p1 - p0) * (1 - s) + (p2 - p1) * s).normalized()

def frame(d, front):
    f = (front - d * front.dot(d)).normalized(); r = d.cross(f)
    return Matrix((r, f, d)).transposed()

def front_at(fronts, u):
    """Troca de frente aos poucos, do meio de um trecho ao meio do outro."""
    v = min(2, max(0, u - .5)); k = min(1, int(v)); f = v - k; f = f * f * (3 - 2 * f)
    return Vector(fronts[k]).normalized().lerp(Vector(fronts[k + 1]).normalized(), f).normalized()

def smooth(x): x = min(1, max(0, x)); return x * x * (3 - 2 * x)

body = load("riok_body_v1.glb"); body.name = "Riok_Body"
sheet = load("riok_arms_v1.glb")
skin = sheet.data.materials[0]; skin.name = "Riok_Arms"
body.data.materials[0].name = "Riok_Body"
roots = []
for name, (span, src, dst, thick, fronts) in ARMS.items():
    o = sheet.copy(); o.data = sheet.data.copy(); bpy.context.scene.collection.objects.link(o)
    o.name = "Riok_Arm_" + name
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not span[0] < v.co.x < span[1]], context="VERTS")
    bm.to_mesh(o.data); bm.free()
    co = np.array([v.co[:] for v in o.data.vertices])
    S = []
    for x, z in src:
        near = co[np.abs(co[:, 2] - z) < .06]
        S.append(Vector((x, float((near[:, 1].min() + near[:, 1].max()) / 2) if len(near) else 0, z)))
    D = [Vector(p) for p in dst]
    us = np.linspace(-.4, 3.15, 214)
    def at(pts, u):
        if u < 0: a, d = path(pts, 0); return a + d * (u * (pts[1] - pts[0]).length), d
        if u > 3: a, d = path(pts, 3); return a + d * ((u - 3) * (pts[3] - pts[2]).length), d
        return path(pts, u)
    line = [at(S, u) for u in us]; P = np.array([p[:] for p, _ in line]); T = np.array([d[:] for _, d in line])
    groups = [o.vertex_groups.new(name=f"{name}_{n}") for n in ("upper", "fore", "hand")]
    # abaixo do ombro o comprimento segue a grossura, para a bola não esticar
    grow = thick * (S[1] - S[0]).length / (D[1] - D[0]).length
    for v in o.data.vertices:
        c = np.array(v.co[:]); i = int(np.argmin(((P - c) ** 2).sum(1)))
        i = min(len(us) - 2, max(1, i))
        along = float((c - P[i]) @ T[i]); u = float(us[i])
        p, d = line[i]; off = frame(d, Vector(F)).transposed() @ (Vector(c) - p); 
        q, e = at(D, u * grow if u < 0 else u)
        off = Vector((off.x, off.y, off.z)) * thick
        v.co = q + frame(e, front_at(fronts, u)) @ off
        a = smooth((u - .8) / .4); b = smooth((u - 1.85) / .3)
        for g, w in zip(groups, (1 - a, a * (1 - b), b)):
            if w > .001: g.add([v.index], w, "REPLACE")
    o.data.update(); roots.append((name, D[0]))
bpy.data.objects.remove(sheet)

# Os braços em oração nasceram mais claros e rosados que o corpo: a cor é multiplicada.
pale = skin.copy(); pale.name = "Riok_ArmsPale"; nt = pale.node_tree
base = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED").inputs["Base Color"]
mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "MULTIPLY"; mix.inputs[0].default_value = 1
nt.links.new(base.links[0].from_socket, mix.inputs[6]); mix.inputs[7].default_value = (.75, .79, .77, 1); nt.links.new(mix.outputs[2], base)
for o in bpy.data.objects:
    if o.name.startswith("Riok_Arm_pray"): o.data.materials[0] = pale

# O corpo escurece em volta dos braços escuros, para a pele virar a deles sem corte.
col = body.data.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
dark = [p for n, p in roots if not n.startswith("pray")]
for v in body.data.vertices:
    k = 1.0
    if v.co.y > .0:
        near = min((v.co - p).length for p in dark); k = .16 + .84 * smooth((near - .085) / .13)
    col.data[v.index].color = (k, k, k, 1)

bpy.ops.mesh.primitive_torus_add(major_radius=.205, minor_radius=.0085, major_segments=96, minor_segments=10,
    location=(0, .215, .80), rotation=(math.pi / 2, 0, 0))
halo = bpy.context.object; halo.name = "Riok_Halo"; bpy.ops.object.shade_smooth()
gold = bpy.data.materials.new("Riok_Halo"); gold.use_nodes = True
b = next(n for n in gold.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
b.inputs["Base Color"].default_value = (.83, .50, .10, 1); b.inputs["Metallic"].default_value = 1; b.inputs["Roughness"].default_value = .32
b.inputs["Emission Color"].default_value = (1, .55, .10, 1); b.inputs["Emission Strength"].default_value = .55
halo.data.materials.append(gold)

low = min(v.co.z for v in body.data.vertices)
for o in list(bpy.data.objects):
    if o.type == "MESH": o.data.transform(Matrix.Translation((0, 0, -low)) @ o.matrix_world); o.matrix_world = Matrix()
print("TRIS", sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_vertex_color="ACTIVE", export_all_vertex_colors=False)
