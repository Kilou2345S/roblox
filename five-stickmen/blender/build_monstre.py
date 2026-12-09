"""THE RAGE - Monstre complet dans Blender (headless).
Modélisation séparée (tête, corps, bras, mains 5 doigts, jambes), rig avec
armature, matériaux noirs détaillés, yeux blancs émissifs, animations
(idle menaçant, respiration, inclinaison tête, marche, course).
Run:  blender --background --python build_monstre.py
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

# ------------------------------------------------------------ matériaux
def pbr(name, color, rough=0.85, emit=None, strength=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    if emit:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
        bsdf.inputs["Emission Strength"].default_value = strength
    return mat

def noir_detaille(name, base):
    """Noir avec bruit de surface subtil + bump."""
    mat = pbr(name, base, rough=0.55)
    nt = mat.node_tree
    tex = nt.nodes.new("ShaderNodeTexNoise")
    tex.inputs["Scale"].default_value = 9.0
    tex.inputs["Detail"].default_value = 8.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.18
    nt.links.new(tex.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], nt.nodes["Principled BSDF"].inputs["Normal"])
    return mat

MAT_NOIR = noir_detaille("RageNoir", (0.012, 0.01, 0.012))
MAT_NOIR2 = noir_detaille("RageNoirClaire", (0.05, 0.045, 0.05))
MAT_OEIL = pbr("RageOeilBlanc", (1, 1, 1), rough=0.2, emit=(1, 1, 1), strength=30.0)
MAT_BOUCHE = pbr("RageBouche", (0.25, 0.02, 0.02), rough=0.4)
MAT_DENT = pbr("RageDent", (0.95, 0.93, 0.85), rough=0.3)

# ------------------------------------------------------------ helpers
def part(name, create, mat, coll):
    obj = create()
    obj.name = name
    obj.data.materials.append(mat)
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    coll.objects.link(obj)
    return obj

def sphere(name, r, loc, mat, coll, seg=24):
    def make():
        bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=12, radius=r, location=loc)
        bpy.ops.object.shade_smooth()
        return bpy.context.active_object
    return part(name, make, mat, coll)

def cyl(name, r, depth, loc, mat, coll, rot=(0, 0, 0)):
    def make():
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=r, depth=depth,
                                            location=loc, rotation=rot)
        bpy.ops.object.shade_smooth()
        return bpy.context.active_object
    return part(name, make, mat, coll)

def box(name, size, loc, mat, coll, rot=(0, 0, 0)):
    def make():
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
        obj = bpy.context.active_object
        obj.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
        bpy.ops.object.transform_apply(scale=True)
        return obj
    return part(name, make, mat, coll)

def cone(name, r, depth, loc, mat, coll, rot=(0, 0, 0)):
    def make():
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=r, depth=depth,
                                        location=loc, rotation=rot)
        bpy.ops.object.shade_smooth()
        return bpy.context.active_object
    return part(name, make, mat, coll)

# ------------------------------------------------------------ collection
COLL = bpy.data.collections.new("MonstreRage")
scene.collection.children.link(COLL)

# ============================================================ TÊTE (géante)
HEAD_C = Vector((0, 0, 13.2))
parts = {}
parts["Tete"] = sphere("Tete", 3.1, HEAD_C, MAT_NOIR, COLL)

# Yeux blancs très lumineux, expression de rage (inclinés)
for side, sx in (("G", -1), ("D", 1)):
    ex = sx * 1.15
    parts[f"Oeil{side}"] = sphere(f"Oeil{side}", 0.68,
                                  HEAD_C + Vector((ex, -2.5, 1.15)), MAT_OEIL, COLL, seg=12)
    parts[f"Pupille{side}"] = sphere(f"Pupille{side}", 0.2,
                                     HEAD_C + Vector((ex * 1.05, -2.85, 1.1)), MAT_NOIR, COLL, seg=8)
    # Sourcil furieux incliné vers le centre
    parts[f"Sourcil{side}"] = box(f"Sourcil{side}", (1.7, 0.34, 0.3),
                                  HEAD_C + Vector((ex, -2.55, 2.15)), MAT_NOIR2, COLL,
                                  rot=(0, 0, math.radians(-sx * 26)))

# Bouche agressive grande ouverte avec dents
mouth_c = HEAD_C + Vector((0, -2.15, -1.3))
parts["Bouche"] = sphere("Bouche", 1.5, mouth_c, MAT_BOUCHE, COLL, seg=16)
parts["Bouche"].scale = (1.75, 0.6, 0.8)
for i in range(11):
    x = -1.75 + i * 0.35
    tilt = math.radians(-16 + i * 3.2)
    parts[f"DentH{i}"] = cone(f"DentH{i}", 0.13, 0.55,
                              (x, mouth_c.y - 0.1, mouth_c.z + 0.5), MAT_DENT, COLL,
                              rot=(math.pi, 0, tilt))
    parts[f"DentB{i}"] = cone(f"DentB{i}", 0.12, 0.5,
                              (x, mouth_c.y - 0.1, mouth_c.z - 0.5), MAT_DENT, COLL,
                              rot=(0, 0, tilt + math.pi))

# ============================================================ CORPS (long et fin)
parts["Cou"] = cyl("Cou", 0.3, 1.6, (0, 0, 9.4), MAT_NOIR, COLL)
parts["Torse"] = cyl("Torse", 0.42, 6.2, (0, 0, 5.6), MAT_NOIR, COLL)
parts["Bassin"] = sphere("Bassin", 0.55, (0, 0, 2.4), MAT_NOIR2, COLL, seg=12)

# ============================================================ BRAS démesurés + MAINS 5 doigts
def bras(side, sx):
    shoulder = Vector((sx * 0.7, 0, 8.1))
    elbow = Vector((sx * 2.6, 0, 4.6))
    wrist = Vector((sx * 3.9, 0, 1.6))
    d1 = elbow - shoulder
    parts[f"Bras{side}Haut"] = cyl(f"Bras{side}Haut", 0.26, d1.length,
                                   (shoulder + elbow) / 2, MAT_NOIR, COLL,
                                   rot=d1.to_track_quat('Z', 'Y').to_euler())
    d2 = wrist - elbow
    parts[f"Bras{side}Bas"] = cyl(f"Bras{side}Bas", 0.22, d2.length,
                                  (elbow + wrist) / 2, MAT_NOIR, COLL,
                                  rot=d2.to_track_quat('Z', 'Y').to_euler())
    # Main gigantesque : paume + 5 doigts
    palm = wrist + Vector((sx * 0.25, 0, -0.9))
    parts[f"Main{side}"] = box(f"Main{side}", (1.5, 0.55, 1.7), palm, MAT_NOIR, COLL)
    for f in range(5):
        fx = (f - 2) * 0.3
        flen = 1.15 - abs(f - 2) * 0.12
        parts[f"Doigt{side}{f}"] = cyl(f"Doigt{side}{f}", 0.11, flen,
                                       palm + Vector((fx, 0, -0.85 - flen / 2)), MAT_NOIR2, COLL)

bras("G", -1)
bras("D", 1)

# ============================================================ JAMBES longues
for side, sx in (("G", -1), ("D", 1)):
    hip = Vector((sx * 0.55, 0, 2.2))
    foot = Vector((sx * 0.8, 0, 0.3))
    d = foot - hip
    parts[f"Jambe{side}"] = cyl(f"Jambe{side}", 0.3, d.length,
                                (hip + foot) / 2, MAT_NOIR, COLL,
                                rot=d.to_track_quat('Z', 'Y').to_euler())
    parts[f"Pied{side}"] = box(f"Pied{side}", (0.75, 1.3, 0.35),
                               foot + Vector((0, 0.3, -0.15)), MAT_NOIR, COLL)

# ============================================================ RIG (armature)
bpy.ops.object.armature_add(enter_editmode=False, location=(0, 0, 0))
arm = bpy.context.active_object
arm.name = "RigMonstre"
bpy.ops.object.mode_set(mode='EDIT')
bones = {
    "Root": ((0, 0, 0.4), (0, 0, 3.2)),
    "Spine": ((0, 0, 3.2), (0, 0, 8.6)),
    "Tete": ((0, 0, 8.6), (0, 0, 13.2)),
    "BrasG": ((-0.7, 0, 8.1), (-3.9, 0, 1.6)),
    "MainG": ((-3.9, 0, 1.6), (-4.1, 0, -0.4)),
    "BrasD": ((0.7, 0, 8.1), (3.9, 0, 1.6)),
    "MainD": ((3.9, 0, 1.6), (4.1, 0, -0.4)),
    "JambeG": ((-0.55, 0, 2.2), (-0.8, 0, 0.3)),
    "JambeD": ((0.55, 0, 2.2), (0.8, 0, 0.3)),
}
for name, (h, t) in bones.items():
    b = arm.data.edit_bones.new(name)
    b.head = h
    b.tail = t
    if name not in ("Root",):
        parent = {"Spine": "Root", "Tete": "Spine",
                  "BrasG": "Spine", "MainG": "BrasG",
                  "BrasD": "Spine", "MainD": "BrasD",
                  "JambeG": "Root", "JambeD": "Root"}
        b.parent = arm.data.edit_bones[parent[name]]
bpy.ops.object.mode_set(mode='OBJECT')

BONE_FOR = {"Tete": "Tete", "Cou": "Tete", "Torse": "Spine", "Bassin": "Root",
            "OeilG": "Tete", "OeilD": "Tete", "PupilleG": "Tete", "PupilleD": "Tete",
            "SourcilG": "Tete", "SourcilD": "Tete", "Bouche": "Tete"}
for obj in COLL.all_objects:
    bone = BONE_FOR.get(obj.name)
    if not bone:
        n = obj.name
        if n.startswith("Dent"):
            bone = "Tete"
        elif "BrasG" in n or "MainG" in n or (n.startswith("DoigtG")):
            bone = "BrasG" if "BrasG" in n else "MainG"
        elif "BrasD" in n or "MainD" in n or (n.startswith("DoigtD")):
            bone = "BrasD" if "BrasD" in n else "MainD"
        elif "JambeG" in n or "PiedG" in n:
            bone = "JambeG"
        elif "JambeD" in n or "PiedD" in n:
            bone = "JambeD"
    if bone:
        obj.parent = arm
        obj.parent_bone = bone
        obj.matrix_parent_inverse = arm.matrix_world.inverted()

# ============================================================ ANIMATIONS
def new_action(name):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    return act

if not arm.animation_data:
    arm.animation_data_create()
scene.frame_start = 1
scene.frame_end = 96

def key(bone_name, frame, rot=(0, 0, 0)):
    pb = arm.pose.bones[bone_name]
    pb.rotation_euler = rot
    pb.keyframe_insert(data_path="rotation_euler", frame=frame)

# --- Idle menaçant + respiration lourde (4 s @24fps)
act = new_action("IdleMenace")
arm.animation_data.action = act
for f in (1, 24, 48, 72, 96):
    ph = f / 24.0 * math.pi
    key("Spine", f, (math.sin(ph) * 0.03, 0, 0))
    key("Tete", f, (math.sin(ph) * 0.045 + 0.06, math.sin(ph * 0.5) * 0.1, 0))
    key("BrasG", f, (math.sin(ph) * 0.05, 0, math.radians(12) + math.sin(ph) * 0.02))
    key("BrasD", f, (math.sin(ph) * 0.05, 0, -math.radians(12) - math.sin(ph) * 0.02))

# --- Inclinaison de la tête (regard agressif)
act = new_action("InclinaisonTete")
arm.animation_data.action = act
key("Tete", 1, (0, 0, 0))
key("Tete", 24, (0.18, 0, 0.35))
key("Tete", 48, (0.22, 0, -0.35))
key("Tete", 72, (0.18, 0, 0.35))
key("Tete", 96, (0, 0, 0))

# --- Marche lente (cycle 2 s)
act = new_action("MarcheLente")
arm.animation_data.action = act
for i, f in enumerate(range(1, 97, 12)):
    ph = i * math.pi / 4
    key("JambeG", f, (math.sin(ph) * 0.55, 0, 0))
    key("JambeD", f, (-math.sin(ph) * 0.55, 0, 0))
    key("BrasG", f, (-math.sin(ph) * 0.4, 0, math.radians(10)))
    key("BrasD", f, (math.sin(ph) * 0.4, 0, -math.radians(10)))
    key("Spine", f, (0.06 + math.sin(ph * 2) * 0.02, 0, 0))
    key("Tete", f, (0.12 + math.sin(ph * 2) * 0.03, 0, 0))
    key("Root", f, (0, 0, 0))

# --- Course (cycle 1 s, amplitudes fortes)
act = new_action("Course")
arm.animation_data.action = act
for i, f in enumerate(range(1, 97, 6)):
    ph = i * math.pi / 4
    key("JambeG", f, (math.sin(ph) * 1.1, 0, 0))
    key("JambeD", f, (-math.sin(ph) * 1.1, 0, 0))
    key("BrasG", f, (-math.sin(ph) * 0.9 - 0.3, 0, math.radians(18)))
    key("BrasD", f, (math.sin(ph) * 0.9 - 0.3, 0, -math.radians(18)))
    key("Spine", f, (0.28 + math.sin(ph * 2) * 0.04, 0, 0))
    key("Tete", f, (-0.15 + math.sin(ph * 2) * 0.04, 0, 0))

# --- Apparition : lever du sol, tête se relève, bras s'écartent
act = new_action("Apparition")
arm.animation_data.action = act
key("Root", 1, (math.radians(-70), 0, 0))
key("Spine", 1, (math.radians(35), 0, 0))
key("Tete", 1, (math.radians(-45), 0, 0))
key("BrasG", 1, (math.radians(-40), 0, math.radians(4)))
key("BrasD", 1, (math.radians(-40), 0, -math.radians(4)))
key("Root", 30, (math.radians(-30), 0, 0))
key("Tete", 30, (math.radians(-10), 0, 0))
key("BrasG", 30, (math.radians(-15), 0, math.radians(20)))
key("BrasD", 30, (math.radians(-15), 0, -math.radians(20)))
key("Root", 60, (0, 0, 0))
key("Spine", 60, (0.05, 0, 0))
key("Tete", 60, (0.08, 0, 0))
key("BrasG", 60, (0, 0, math.radians(16)))
key("BrasD", 60, (0, 0, -math.radians(16)))
for b in ("Root", "Spine", "Tete", "BrasG", "BrasD"):
    key(b, 96, (0, 0, 0) if b != "Spine" else (0.05, 0, 0))

# ============================================================ petit stickman pour l'échelle
def mini_stickman(x):
    m = bpy.data.collections.new(f"Mini{x}")
    scene.collection.children.link(m)
    sphere(f"mTete{x}", 0.34, (x, 0, 2.25), pbr("Blanc", (0.93, 0.92, 0.88), 0.35), m)
    cyl(f"mTorse{x}", 0.07, 1.0, (x, 0, 1.45), MAT_NOIR2, m)
    for sx in (-1, 1):
        cyl(f"mB{x}{sx}", 0.05, 0.85, (x + sx * 0.28, 0, 1.35), MAT_NOIR2, m)
        cyl(f"mJ{x}{sx}", 0.055, 0.9, (x + sx * 0.16, 0, 0.45), MAT_NOIR2, m)

for i, x in enumerate((8.5, 10.5, 12.5, 14.5, 16.5)):
    mini_stickman(x)

# ============================================================ lumière + rendus
sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", 'SUN'))
sun.data.energy = 5
sun.rotation_euler = (math.radians(45), 0, math.radians(30))
scene.collection.objects.link(sun)
ember = bpy.data.objects.new("Braise", bpy.data.lights.new("Braise", 'POINT'))
ember.data.energy = 3500
ember.data.color = (1.0, 0.45, 0.1)
ember.location = (-7, 6, 9)
scene.collection.objects.link(ember)

fill = bpy.data.objects.new("Remplissage", bpy.data.lights.new("Remplissage", 'AREA'))
fill.data.energy = 5000
fill.data.size = 40
fill.location = (12, -22, 14)
fill.rotation_euler = (math.radians(60), 0, math.radians(-25))
scene.collection.objects.link(fill)
world = bpy.data.worlds.new("Monde")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.1, 0.1, 0.16, 1)
scene.world = world
scene.view_settings.view_transform = 'Standard'
scene.view_settings.exposure = 0.85

cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
scene.collection.objects.link(cam)
scene.camera = cam

scene.render.engine = 'CYCLES'
scene.cycles.samples = 64
scene.cycles.use_denoising = False
scene.render.resolution_x = 960
scene.render.resolution_y = 540
scene.render.image_settings.file_format = 'PNG'

def render(path, loc, look, lens=40):
    cam.location = loc
    cam.rotation_euler = (Vector(look) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = lens
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

render(os.path.join(RENDERS, "monstre_visage.png"), (0, -11, 14.5), (0, 0, 12.6), 50)
render(os.path.join(RENDERS, "monstre_corps.png"), (16, -13, 9), (2, 0, 7.5), 40)
render(os.path.join(RENDERS, "monstre_echelle.png"), (24, -26, 8), (7, 0, 6), 45)

# ============================================================ EXPORTS
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "the_rage_monstre.blend"))

bpy.ops.object.select_all(action='DESELECT')
for obj in COLL.all_objects:
    obj.select_set(True)
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.fbx(filepath=os.path.join(EXPORTS, "monstre_rage.fbx"),
                         use_selection=True, add_leaf_bones=False,
                         object_types={'ARMATURE', 'MESH'}, mesh_smooth_type='FACE',
                         bake_anim=True, bake_anim_use_all_bones=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(EXPORTS, "monstre_rage.glb"),
                          use_selection=True, export_format='GLB', export_animations=True)

print("MONSTRE BUILD OK")
