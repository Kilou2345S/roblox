"""THE RAGE - Monstre selon le guide "Claude Design" (Roblox-ready GLB).
Suit le guide à la lettre :
- meshes séparés nommés (Body, Head, EyeL/R, BrowL/R, Mouth, TeethTop/Bottom,
  ArmL/R, HandL/R, LegL/R) + hiérarchie + pivots aux articulations
- contour noir inverted-hull par partie (<Part>_Outline), pas sur les parties glow
- couleurs vertex plates (une couleur par partie, sRGB)
- échelle en studs (~22 de haut), face -Z, sol Y=0
- TOUTES les animations dans le même GLB, noms exacts, 30 fps :
  Idle, Walk, Run, Attack1..Attack5, HitReaction, Defeated
Run:  blender --background --python build_monstre_roblox.py
"""
import bpy
import math
import os
from mathutils import Vector

OUT = os.path.dirname(os.path.abspath(__file__))
RENDERS = os.path.join(OUT, "renders")
EXPORTS = os.path.join(OUT, "exports")
os.makedirs(RENDERS, exist_ok=True)
os.makedirs(EXPORTS, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
FPS = 30

# ---------------------------------------------------------------- couleurs (HEX)
COL_BODY = (0.043, 0.039, 0.051)      # #0B0A0D noir encre
COL_JOINT = (0.078, 0.071, 0.082)     # #141215
COL_EYE = (1.0, 1.0, 1.0)             # #FFFFFF glow
COL_TEETH = (0.96, 0.95, 0.91)        # #F5F2E8 glow
COL_MOUTH = (0.35, 0.06, 0.05)        # #5A0F0C
COL_BROW = (0.10, 0.09, 0.10)         # #1A161A
COL_BLACK = (0.0, 0.0, 0.0)           # contour
GLOW_PARTS = {"EyeL", "EyeR", "TeethTop", "TeethBottom"}

OUTLINE = 0.15  # épaisseur du contour en studs (0.12-0.18 demandé)

def make_material(name, color, use_vertex_color=True, double_sided=True):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.blend_method = 'OPAQUE'
    if double_sided:
        mat.use_backface_culling = False
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.6
    if use_vertex_color:
        vc = mat.node_tree.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Col"
        mat.node_tree.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
        bsdf.inputs["Base Color"].default_value = (1, 1, 1, 1)
    else:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    if name in ("MatEye", "MatTeeth"):
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 8.0
    return mat

MAT_BODY = make_material("MatBody", COL_BODY)
MAT_JOINT = make_material("MatJoint", COL_JOINT)
MAT_EYE = make_material("MatEye", COL_EYE)
MAT_TEETH = make_material("MatTeeth", COL_TEETH)
MAT_MOUTH = make_material("MatMouth", COL_MOUTH)
MAT_BROW = make_material("MatBrow", COL_BROW)
MAT_OUTLINE = make_material("MatOutline", COL_BLACK, use_vertex_color=False)

COLL = bpy.data.collections.new("MonstreRage")
scene.collection.children.link(COLL)

# ---------------------------------------------------------------- construction
def paint_vertex_color(obj, color):
    mesh = obj.data
    col = mesh.color_attributes.new(name="Col", type='BYTE_COLOR', domain='CORNER')
    for i in range(len(mesh.loops)):
        col.data[i].color = (*color, 1.0)

def new_mesh(name, verts_faces_fn, mat, pivot, color, parent=None):
    """Crée un mesh avec son ORIGINE au pivot (pour les rotations d'articulation)."""
    me = bpy.data.meshes.new(name)
    verts, faces = verts_faces_fn
    verts = [(x - pivot.x, y - pivot.y, z - pivot.z) for x, y, z in verts]
    me.from_pydata(verts, [], faces)
    me.update()
    obj = bpy.data.objects.new(name, me)
    obj.data.materials.append(mat)
    obj.location = pivot
    paint_vertex_color(obj, color)
    COLL.objects.link(obj)
    if parent:
        obj.parent = parent
        obj.matrix_parent_inverse = parent.matrix_world.inverted()
    return obj

def box_tf(cx, cy, cz, sx, sy, sz, rot=(0, 0, 0)):
    """Boîte centrée en (cx,cy,cz) monde, taille (sx,sy,sz), rotation euler ZYX."""
    rx, ry, rz = rot
    ca, sa = math.cos(rz), math.sin(rz)
    verts = []
    for dx in (-1, 1):
        for dy in (-1, 1):
            for dz in (-1, 1):
                x, y, z = dx * sx / 2, dy * sy / 2, dz * sz / 2
                x2 = x * ca - y * sa
                y2 = x * sa + y * ca
                verts.append((cx + x2, cy + y2, cz + z))
    faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return verts, faces

def cyl_tf(cx, cy, cz, r, depth, axis='Z', seg=12):
    verts, faces = [], []
    for i in range(seg):
        a1 = 2 * math.pi * i / seg
        a2 = 2 * math.pi * (i + 1) / seg
        if axis == 'Z':
            p1 = (cx + r * math.cos(a1), cy + r * math.sin(a1), cz - depth / 2)
            p2 = (cx + r * math.cos(a2), cy + r * math.sin(a2), cz - depth / 2)
            p3 = (cx + r * math.cos(a2), cy + r * math.sin(a2), cz + depth / 2)
            p4 = (cx + r * math.cos(a1), cy + r * math.sin(a1), cz + depth / 2)
        else:
            p1 = (cx - depth / 2, cy + r * math.cos(a1), cz + r * math.sin(a1))
            p2 = (cx - depth / 2, cy + r * math.cos(a2), cz + r * math.sin(a2))
            p3 = (cx + depth / 2, cy + r * math.cos(a2), cz + r * math.sin(a2))
            p4 = (cx + depth / 2, cy + r * math.cos(a1), cz + r * math.sin(a1))
        base = len(verts)
        verts += [p1, p2, p3, p4]
        faces.append((base, base + 1, base + 2, base + 3))
    return verts, faces

def merge_tf(*pieces):
    verts, faces = [], []
    for v, f in pieces:
        base = len(verts)
        verts += list(v)
        faces += [(a + base, b + base, c + base, d + base) for a, b, c, d in f]
    return verts, faces

def sphere_tf(cx, cy, cz, r, seg=16, scale=(1, 1, 1)):
    verts, faces = [], []
    rings = max(6, seg // 2)
    for j in range(rings + 1):
        phi = math.pi * j / rings
        for i in range(seg):
            th = 2 * math.pi * i / seg
            x = r * math.sin(phi) * math.cos(th) * scale[0]
            y = r * math.sin(phi) * math.sin(th) * scale[1]
            z = r * math.cos(phi) * scale[2]
            verts.append((cx + x, cy + y, cz + z))
    for j in range(rings):
        for i in range(seg):
            a = j * seg + i
            b = j * seg + (i + 1) % seg
            c = (j + 1) * seg + (i + 1) % seg
            d = (j + 1) * seg + i
            faces.append((a, b, c, d))
    return verts, faces

def cone_tf(cx, cy, cz, r, depth, rot=(0, 0, 0), seg=8):
    """Cône pointant -Z puis tourné."""
    verts, faces = [], []
    tip = (cx, cy, cz - depth / 2)
    for i in range(seg):
        a1 = 2 * math.pi * i / seg
        a2 = 2 * math.pi * (i + 1) / seg
        base = len(verts)
        verts.append(tip)
        verts.append((cx + r * math.cos(a1), cy + r * math.sin(a1), cz + depth / 2))
        verts.append((cx + r * math.cos(a2), cy + r * math.sin(a2), cz + depth / 2))
        faces.append((base, base + 1, base + 2))
    rx, ry, rz = rot
    if rot == (0, 0, 0):
        return verts, faces
    from mathutils import Euler, Vector
    eul = Euler(rot)
    v2 = [tuple(Vector(v) @ eul.to_matrix() for v in verts)]
    return [tuple(Vector(v)) for v in []], []

# ---------------------------------------------------------------- parties
parts = {}

# BODY (racine) : torse + bassin + cou, origine au bassin (0,0,3.2)
BODY_PIVOT = Vector((0, 0, 3.2))
body_geo = merge_tf(
    cyl_tf(0, 0, 10.3, 0.62, 9.0),                       # torse long fin
    sphere_tf(0, 0, 3.2, 0.78, seg=12),                  # bassin
    cyl_tf(0, 0, 15.2, 0.42, 2.6),                       # cou
)
parts["Body"] = new_mesh("Body", body_geo, MAT_BODY, BODY_PIVOT, COL_BODY)

# HEAD : enfant de Body, origine à la base du cou (0,0,14.2)
HEAD_PIVOT = Vector((0, 0, 14.2))
head_geo = merge_tf(
    sphere_tf(0, 0, 17.8, 4.2, seg=20),                  # tête ronde gigantesque
)
parts["Head"] = new_mesh("Head", head_geo, MAT_BODY, HEAD_PIVOT, COL_BODY, parent=parts["Body"])

# Yeux blancs lumineux (GLOW, pas de contour), enfants de Head
for side, s in (("L", -1), ("R", 1)):
    ex = s * 1.55
    geo = merge_tf(
        sphere_tf(ex, -3.35, 19.35, 0.92, seg=12),
    )
    parts[f"Eye{side}"] = new_mesh(f"Eye{side}", geo, MAT_EYE, HEAD_PIVOT, COL_EYE, parent=parts["Head"])
    brow = box_tf(ex, -3.4, 20.75, 2.3, 0.45, 0.4, rot=(0, 0, math.radians(-s * 26)))
    parts[f"Brow{side}"] = new_mesh(f"Brow{side}", brow, MAT_BROW, HEAD_PIVOT, COL_BROW, parent=parts["Head"])

# Bouche béante + dents (GLOW pour les dents)
mouth_geo = merge_tf(sphere_tf(0, -2.9, 16.0, 2.0, seg=16, scale=(1.75, 0.55, 0.8)))
parts["Mouth"] = new_mesh("Mouth", mouth_geo, MAT_MOUTH, HEAD_PIVOT, COL_MOUTH, parent=parts["Head"])

top_teeth, bottom_teeth = [], []
for i in range(11):
    x = -2.36 + i * 0.472
    tilt = math.radians(-16 + i * 3.2)
    top_teeth.append(cyl_tf(x, -3.3, 16.55, 0.17, 0.72))
    bottom_teeth.append(cyl_tf(x, -3.3, 15.5, 0.16, 0.65))
parts["TeethTop"] = new_mesh("TeethTop", merge_tf(*top_teeth), MAT_TEETH, HEAD_PIVOT, COL_TEETH, parent=parts["Head"])
parts["TeethBottom"] = new_mesh("TeethBottom", merge_tf(*bottom_teeth), MAT_TEETH, HEAD_PIVOT, COL_TEETH, parent=parts["Head"])

# BRAS : origine à l'épaule ; MAIN : origine au poignet
for side, s in (("L", -1), ("R", 1)):
    shoulder = Vector((s * 0.95, 0, 14.7))
    elbow = Vector((s * 4.7, 0, 8.4))
    wrist = Vector((s * 7.2, 0, 3.0))
    d1 = elbow - shoulder
    d2 = wrist - elbow
    arm_geo = merge_tf(
        cyl_tf(*(shoulder + (elbow - shoulder) / 2), 0.36, d1.length, seg=10),
        cyl_tf(*(elbow + (wrist - elbow) / 2), 0.3, d2.length, seg=10),
    )
    parts[f"Arm{side}"] = new_mesh(f"Arm{side}", arm_geo, MAT_BODY, shoulder, COL_BODY, parent=parts["Body"])
    palm_c = wrist + Vector((s * 0.35, 0, -1.25))
    fingers = []
    for f in range(5):
        fx = palm_c.x + (f - 2) * 0.42
        flen = 1.65 - abs(f - 2) * 0.17
        fingers.append(cyl_tf(fx, palm_c.y - 0.15, palm_c.z - 1.2 - flen / 2, 0.15, flen))
    hand_geo = merge_tf(
        box_tf(palm_c.x, palm_c.y, palm_c.z, 2.05, 0.75, 2.35),
        *fingers,
    )
    parts[f"Hand{side}"] = new_mesh(f"Hand{side}", hand_geo, MAT_JOINT, wrist, COL_JOINT, parent=parts[f"Arm{side}"])

# JAMBES : origine à la hanche
for side, s in (("L", -1), ("R", 1)):
    hip = Vector((s * 0.78, 0, 3.4))
    foot = Vector((s * 1.15, 0, 0.35))
    d = foot - hip
    leg_geo = merge_tf(
        cyl_tf(*(hip + d / 2), 0.42, d.length, seg=10),
        box_tf(foot.x, foot.y + 0.4, 0.18, 1.0, 1.75, 0.45),
    )
    parts[f"Leg{side}"] = new_mesh(f"Leg{side}", leg_geo, MAT_BODY, hip, COL_BODY, parent=parts["Body"])

# ---------------------------------------------------------------- contours inverted-hull
for name, obj in list(parts.items()):
    if name in GLOW_PARTS:
        continue
    hull = obj.copy()
    hull.name = name + "_Outline"
    hull.data = obj.data.copy()
    for m in list(hull.modifiers):
        hull.modifiers.remove(m)
    sol = hull.modifiers.new("Hull", 'SOLIDIFY')
    sol.thickness = OUTLINE
    sol.offset = -1.0
    hull.data.materials.clear()
    hull.data.materials.append(MAT_OUTLINE)
    COLL.objects.link(hull)
    hull.parent = obj.parent
    hull.matrix_parent_inverse = obj.matrix_parent_inverse.copy()

# ---------------------------------------------------------------- animations
ANIM_PARTS = ["Body", "Head", "ArmL", "ArmR", "HandL", "HandR", "LegL", "LegR"]
BASE_ROT = {n: obj.rotation_euler.copy() for n, obj in parts.items() if n in ANIM_PARTS}
BASE_LOC = {n: obj.location.copy() for n, obj in parts.items() if n in ANIM_PARTS}

if not bpy.context.view_layer.objects.active:
    bpy.context.view_layer.objects.active = parts["Body"]
for obj in parts.values():
    obj.select_set(True)
bpy.context.view_layer.objects.active = parts["Body"]

def bake(name, duration, pose_fn):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    if not parts["Body"].animation_data:
        parts["Body"].animation_data_create()
    for obj in parts.values():
        if obj.animation_data is None:
            obj.animation_data_create()
        obj.animation_data.action = act
    frames = int(duration * FPS)
    for f in range(frames + 1):
        t = f / FPS
        for pname in ANIM_PARTS:
            obj = parts[pname]
            rot, loc = pose_fn(pname, t, duration)
            obj.rotation_euler = (
                BASE_ROT[pname].x + rot[0],
                BASE_ROT[pname].y + rot[1],
                BASE_ROT[pname].z + rot[2],
            )
            obj.location = BASE_LOC[pname] + Vector(loc)
            obj.keyframe_insert(data_path="rotation_euler", frame=f)
            obj.keyframe_insert(data_path="location", frame=f)
    return act

def P(name, t, dur):
    return 0.0, (0, 0, 0)

# --- Idle 3s : respiration lourde + tête qui penche
def idle(name, t, dur):
    ph = t * 2 * math.pi / 3
    rot, loc = (0, 0, 0), (0, 0, 0)
    if name == "Body":
        rot = (math.sin(ph) * 0.035, 0, 0)
        loc = (0, 0, math.sin(ph) * 0.12)
    elif name == "Head":
        rot = (0.06 + math.sin(ph) * 0.05, math.sin(ph * 0.5) * 0.12, 0)
    elif name in ("ArmL", "ArmR"):
        s = 1 if name == "ArmR" else -1
        rot = (math.sin(ph) * 0.04, 0, s * math.radians(14) + s * math.sin(ph) * 0.03)
    elif name in ("HandL", "HandR"):
        s = 1 if name == "HandR" else -1
        rot = (0, 0, s * math.sin(ph) * 0.06)
    return rot, loc

# --- Walk 1.5s : jambes/bras alternés, mouvement avant sur Body uniquement
def walk(name, t, dur):
    ph = t * 2 * math.pi / 1.5
    rot, loc = (0, 0, 0), (0, 0, 0)
    if name == "LegL":
        rot = (math.sin(ph) * 0.6, 0, 0)
    elif name == "LegR":
        rot = (-math.sin(ph) * 0.6, 0, 0)
    elif name == "ArmL":
        rot = (-math.sin(ph) * 0.45, 0, math.radians(10))
    elif name == "ArmR":
        rot = (math.sin(ph) * 0.45, 0, -math.radians(10))
    elif name == "Body":
        rot = (0.08 + math.sin(ph * 2) * 0.02, 0, 0)
        loc = (0, 0, abs(math.sin(ph)) * 0.18)
    elif name == "Head":
        rot = (0.14 + math.sin(ph * 2) * 0.03, 0, 0)
    return rot, loc

# --- Run 0.8s
def run(name, t, dur):
    ph = t * 2 * math.pi / 0.8
    rot, loc = (0, 0, 0), (0, 0, 0)
    if name == "LegL":
        rot = (math.sin(ph) * 1.15, 0, 0)
    elif name == "LegR":
        rot = (-math.sin(ph) * 1.15, 0, 0)
    elif name == "ArmL":
        rot = (-math.sin(ph) * 0.95 - 0.35, 0, math.radians(18))
    elif name == "ArmR":
        rot = (math.sin(ph) * 0.95 - 0.35, 0, -math.radians(18))
    elif name == "Body":
        rot = (0.3 + math.sin(ph * 2) * 0.05, 0, 0)
        loc = (0, 0, abs(math.sin(ph)) * 0.3)
    elif name == "Head":
        rot = (-0.16 + math.sin(ph * 2) * 0.04, 0, 0)
    return rot, loc

# --- Attack1 GroundSmash (proche) : 1.5s, HIT à 1.0s, cercle 12 studs
def attack1(name, t, dur):
    rot, loc = (0, 0, 0), (0, 0, 0)
    if t < 0.7:
        k = t / 0.7
        if name in ("ArmL", "ArmR"):
            s = 1 if name == "ArmR" else -1
            rot = (-k * 2.4, 0, s * k * 0.3)
        elif name == "Body":
            rot = (-k * 0.25, 0, 0)
        elif name == "Head":
            rot = (-k * 0.3, 0, 0)
    elif t < 1.0:
        k = (t - 0.7) / 0.3
        if name in ("ArmL", "ArmR"):
            s = 1 if name == "ArmR" else -1
            rot = (-2.4 + k * 2.9, 0, s * (0.3 - k * 0.3))
        elif name == "Body":
            rot = (-0.25 + k * 0.5, 0, 0)
            loc = (0, 0, -k * 0.5)
        elif name == "Head":
            rot = (-0.3 + k * 0.45, 0, 0)
    else:
        k = (t - 1.0) / (dur - 1.0)
        if name in ("ArmL", "ArmR"):
            s = 1 if name == "ArmR" else -1
            rot = (0.5 * (1 - k), 0, s * 0.3 * k)
        elif name == "Body":
            rot = (0.25 * (1 - k), 0, 0)
            loc = (0, 0, -0.5 * (1 - k))
        elif name == "Head":
            rot = (0.15 * (1 - k), 0, 0)
    return rot, loc

# --- Attack2 SweepBlow (proche) : 1.2s, HIT à 0.8s, cône 14 studs
def attack2(name, t, dur):
    rot, loc = (0, 0, 0), (0, 0, 0)
    if t < 0.5:
        k = t / 0.5
        if name == "ArmR":
            rot = (-k * 1.8, 0, -k * 1.4)
        elif name == "Body":
            rot = (0, 0, -k * 0.4)
    elif t < 0.8:
        k = (t - 0.5) / 0.3
        if name == "ArmR":
            rot = (-1.8 + k * 2.6, 0, -1.4 + k * 2.8)
        elif name == "Body":
            rot = (0, 0, -0.4 + k * 0.8)
    else:
        k = (t - 0.8) / (dur - 0.8)
        if name == "ArmR":
            rot = (0.8 * (1 - k), 0, 1.4 * (1 - k))
        elif name == "Body":
            rot = (0, 0, 0.4 * (1 - k))
    return rot, loc

# --- Attack3 Charge (moyenne) : 1.2s, HIT à 0.7s, ligne 18x6 — translation avant sur Body
def attack3(name, t, dur):
    rot, loc = (0, 0, 0), (0, 0, 0)
    if t < 0.4:
        k = t / 0.4
        if name == "Body":
            rot = (k * 0.35, 0, 0)
            loc = (0, -k * 1.5, 0)
        elif name in ("ArmL", "ArmR"):
            rot = (-k * 1.2, 0, 0)
        elif name == "Head":
            rot = (k * 0.2, 0, 0)
    elif t < 0.7:
        k = (t - 0.4) / 0.3
        if name == "Body":
            loc = (0, -1.5 + k * 11.5, 0)
            rot = (0.35 - k * 0.15, 0, 0)
        elif name in ("ArmL", "ArmR"):
            rot = (-1.2 + k * 0.3, 0, 0)
    else:
        k = (t - 0.7) / (dur - 0.7)
        if name == "Body":
            loc = (0, 10 * (1 - k), 0)
            rot = (0.2 * (1 - k), 0, 0)
        elif name in ("ArmL", "ArmR"):
            rot = (-0.9 * (1 - k), 0, 0)
    return rot, loc

# --- Attack4 StompQuake (loin) : 1.6s, HIT à 1.2s, cercle 16 studs
def attack4(name, t, dur):
    rot, loc = (0, 0, 0), (0, 0, 0)
    if name == "LegR":
        if t < 0.8:
            rot = (-min(t / 0.8, 1) * 1.0, 0, 0)
        elif t < 1.2:
            rot = (-1.0 + (t - 0.8) / 0.4 * 1.0, 0, 0)
        else:
            rot = (0, 0, 0)
    elif name == "Body":
        if t < 0.8:
            rot = (-(t / 0.8) * 0.15, 0, 0)
            loc = (0, 0, (t / 0.8) * 0.4)
        elif t < 1.2:
            k = (t - 0.8) / 0.4
            rot = (-0.15 + k * 0.35, 0, 0)
            loc = (0, 0, 0.4 - k * 0.9)
        else:
            k = (t - 1.2) / (dur - 1.2)
            rot = (0.2 * (1 - k), 0, 0)
            loc = (0, 0, -0.5 * (1 - k))
    elif name == "ArmL":
        rot = (-0.6 * math.sin(min(t, 1.2) / 1.2 * math.pi), 0, math.radians(20))
    elif name == "ArmR":
        rot = (-0.6 * math.sin(min(t, 1.2) / 1.2 * math.pi), 0, -math.radians(20))
    return rot, loc

# --- Attack5 RageUltimate (rare) : 2.5s, HIT à 1.5s et 2.0s, cercle 22
def attack5(name, t, dur):
    rot, loc = (0, 0, 0), (0, 0, 0)
    roar = math.sin(min(t, 0.9) / 0.9 * math.pi)
    if name == "Head":
        rot = (-roar * 0.4, 0, 0)
    elif name in ("ArmL", "ArmR"):
        s = 1 if name == "ArmR" else -1
        if t < 0.9:
            rot = (-roar * 2.2, 0, s * roar * 1.0)
        elif t < 1.5:
            k = (t - 0.9) / 0.6
            rot = (-2.2 + k * 2.7, 0, s * (1.0 - k * 1.0))
        elif t < 2.0:
            k = (t - 1.5) / 0.5
            rot = (0.5 - k * 1.0, 0, 0)
        else:
            k = (t - 2.0) / (dur - 2.0)
            rot = (-0.5 * (1 - k), 0, 0)
    elif name == "Body":
        if t < 0.9:
            rot = (-roar * 0.2, 0, 0)
        elif t < 2.0:
            k = (t - 0.9) / 1.1
            rot = (k * 0.4, 0, 0)
        else:
            k = (t - 2.0) / (dur - 2.0)
            rot = (0.4 * (1 - k), 0, 0)
    return rot, loc

# --- HitReaction 0.4s
def hitreaction(name, t, dur):
    k = math.sin(t / dur * math.pi)
    rot, loc = (0, 0, 0), (0, 0, 0)
    if name == "Body":
        rot = (-k * 0.2, 0, 0)
        loc = (0, -k * 0.6, 0)
    elif name == "Head":
        rot = (-k * 0.35, 0, 0)
    elif name in ("ArmL", "ArmR"):
        rot = (k * 0.5, 0, 0)
    return rot, loc

# --- Defeated 3s : s'effondre, reste au sol (rien ne s'enfonce)
def defeated(name, t, dur):
    k = min(t / 2.0, 1.0)
    ease = k * k
    rot, loc = (0, 0, 0), (0, 0, 0)
    if name == "Body":
        rot = (ease * 1.5, 0, 0)
        loc = (0, 0, -ease * 2.6)
    elif name == "Head":
        rot = (ease * 0.5, 0, 0)
    elif name in ("ArmL", "ArmR"):
        s = 1 if name == "ArmR" else -1
        rot = (ease * 0.4, 0, s * (1 - ease) * math.radians(14))
    elif name in ("LegL", "LegR"):
        rot = (-ease * 1.4, 0, 0)
    return rot, loc

acts = []
acts.append(bake("Idle", 3.0, idle))
acts.append(bake("Walk", 1.5, walk))
acts.append(bake("Run", 0.8, run))
acts.append(bake("Attack1_GroundSmash", 1.5, attack1))
acts.append(bake("Attack2_SweepBlow", 1.2, attack2))
acts.append(bake("Attack3_Charge", 1.2, attack3))
acts.append(bake("Attack4_StompQuake", 1.6, attack4))
acts.append(bake("Attack5_RageUltimate", 2.5, attack5))
acts.append(bake("HitReaction", 0.4, hitreaction))
acts.append(bake("Defeated", 3.0, defeated))

# Stash de toutes les actions sauf la dernière (active) -> exportées par le GLB
all_acts = acts
for act in all_acts:
    obj = parts["Body"]
    track = obj.animation_data.nla_tracks.new()
    track.name = act.name
    track.strips.new(act.name, 1, act)
    track.mute = True

for obj in COLL.objects:
    if obj != parts["Body"] and obj.animation_data:
        obj.animation_data_clear()

# Reset à la pose neutre (celle du dessin) avant les rendus
for pname in ANIM_PARTS:
    parts[pname].rotation_euler = BASE_ROT[pname]
    parts[pname].location = BASE_LOC[pname]

# ---------------------------------------------------------------- lumières + rendus de comparaison
sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", 'SUN'))
sun.data.energy = 4
sun.rotation_euler = (math.radians(50), 0, math.radians(35))
scene.collection.objects.link(sun)
fill = bpy.data.objects.new("Remplissage", bpy.data.lights.new("Remplissage", 'AREA'))
fill.data.energy = 6000
fill.data.size = 45
fill.location = (14, -24, 16)
fill.rotation_euler = (math.radians(55), 0, math.radians(-28))
scene.collection.objects.link(fill)
world = bpy.data.worlds.new("Monde")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)  # fond blanc comme la feuille
scene.world = world
scene.view_settings.view_transform = 'Standard'

cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
scene.collection.objects.link(cam)
scene.camera = cam
scene.render.engine = 'CYCLES'
scene.cycles.samples = 48
scene.cycles.use_denoising = False
scene.render.resolution_x = 800
scene.render.resolution_y = 800
scene.render.image_settings.file_format = 'PNG'

def render(path, loc, look, lens=45):
    cam.location = loc
    cam.rotation_euler = (Vector(look) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = lens
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

center = Vector((0, 0, 11))
render(os.path.join(RENDERS, "monstre_face.png"), (0, -26, 11), center, 34)
render(os.path.join(RENDERS, "monstre_dos.png"), (0, 26, 11), center, 34)
render(os.path.join(RENDERS, "monstre_profil.png"), (26, 0, 11), center, 34)
render(os.path.join(RENDERS, "monstre_dessus.png"), (0, -0.1, 27), (0, 0, 16.5), 40)

# ---------------------------------------------------------------- export GLB
bpy.ops.object.select_all(action='DESELECT')
for obj in COLL.objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = parts["Body"]
bpy.ops.export_scene.gltf(
    filepath=os.path.join(EXPORTS, "the_rage_monstre_roblox.glb"),
    use_selection=True,
    export_format='GLB',
    export_animations=True,
    export_frame_range=False,
    export_force_sampling=True,
    export_yup=True,
)
bpy.ops.export_scene.fbx(
    filepath=os.path.join(EXPORTS, "the_rage_monstre_roblox.fbx"),
    use_selection=True,
    add_leaf_bones=False,
    object_types={'MESH'},
    mesh_smooth_type='FACE',
    bake_anim=True,
)

print("MONSTRE ROBLOX BUILD OK")
