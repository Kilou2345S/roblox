"""The Rage - Blender asset build (headless).
Creates the five Stickmen, the giant enraged Stickman and a cardboard
architecture kit, with PBR cardboard material, then renders previews and
exports FBX + glTF + .blend.
Run:  blender --background --python build_assets.py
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

# ---------------------------------------------------------------- clean scene
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ---------------------------------------------------------------- materials
def pbr(name, color, rough=0.85, metal=0.0, emit=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 4.0
    return mat

def cardboard_material(name, base):
    """Cardboard with procedural fiber noise + corrugation bump."""
    mat = pbr(name, base, rough=0.92)
    nt = mat.node_tree
    tex = nt.nodes.new("ShaderNodeTexNoise")
    tex.inputs["Scale"].default_value = 18.0
    tex.inputs["Detail"].default_value = 6.0
    bump = nt.nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value = 0.35
    nt.links.new(tex.outputs["Fac"], bump.inputs["Height"])
    nt.links.new(bump.outputs["Normal"], nt.nodes["Principled BSDF"].inputs["Normal"])
    return mat

MAT_STICK = pbr("StickInk", (0.04, 0.04, 0.05), rough=0.5)
MAT_HEAD = pbr("HeadWhite", (0.93, 0.92, 0.88), rough=0.35)
MAT_EYE = pbr("EyeGlow", (1.0, 0.1, 0.05), rough=0.3, emit=(1.0, 0.08, 0.02))
MAT_KRAFT = cardboard_material("Kraft", (0.62, 0.45, 0.28))
MAT_DARKKRAFT = cardboard_material("KraftSombre", (0.45, 0.31, 0.19))
MAT_TAPE = pbr("Scotch", (0.62, 0.60, 0.55), rough=0.25)
MAT_INKWALL = cardboard_material("MurDessin", (0.70, 0.53, 0.35))

# ---------------------------------------------------------------- helpers
def box(name, size, loc, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = (size[0] / 2, size[1] / 2, size[2] / 2)
    bpy.ops.object.transform_apply(scale=True)
    obj.data.materials.append(mat)
    return obj

def cylinder(name, radius, depth, loc, mat, rot=(0, 0, 0), verts=10):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth,
                                        location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj

def sphere(name, radius, loc, mat, segments=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=8,
                                         radius=radius, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.shade_smooth()
    obj.data.materials.append(mat)
    return obj

# ---------------------------------------------------------------- stickman
def stickman(name, origin, scale=1.0, tint=None, eye_mat=None):
    """Classic stickman: round white head, thin ink limbs. Height ~2.6 studs."""
    mat_body = MAT_STICK
    eyes = eye_mat or MAT_STICK
    parts = []
    head = sphere(name + "_Tete", 0.34, (0, 0, 2.25), tint or MAT_HEAD)
    parts.append(head)
    face = sphere(name + "_Oeil", 0.045, (-0.13, -0.30, 2.32), eyes, segments=8)
    face2 = sphere(name + "_Oeil2", 0.045, (0.13, -0.30, 2.32), eyes, segments=8)
    parts += [face, face2]
    parts.append(cylinder(name + "_Torse", 0.07, 1.0, (0, 0, 1.45), mat_body))
    for sx in (-1, 1):
        parts.append(cylinder(name + f"_Bras{sx}", 0.05, 0.85,
                              (sx * 0.28, 0, 1.35), mat_body,
                              rot=(0, 0, math.radians(sx * 18))))
        parts.append(cylinder(name + f"_Jambe{sx}", 0.055, 0.9,
                              (sx * 0.16, 0, 0.45), mat_body,
                              rot=(0, 0, math.radians(sx * 8))))
    for p in parts:
        p.scale = tuple(s * scale for s in p.scale)
        p.location = origin + Vector(p.location) * scale
    return parts

COLL_STICK = bpy.data.collections.new("Stickmen")
scene.collection.children.link(COLL_STICK)
for i in range(5):
    group = bpy.data.collections.new(f"Stickman{i + 1}")
    COLL_STICK.children.link(group)
    for p in stickman(f"Stickman{i + 1}", Vector((i * 2.0, 0, 0))):
        for c in list(p.users_collection):
            c.objects.unlink(p)
        group.objects.link(p)

# ---------------------------------------------------------------- giant
COLL_GIANT = bpy.data.collections.new("GeantEnrage")
scene.collection.children.link(COLL_GIANT)
giant_parts = stickman("Geant", Vector((0, 30, 0)), scale=9.0)
giant_parts.append(sphere("Geant_OeilG", 0.5, (-1.35, -2.6, 21.0), MAT_EYE))
giant_parts.append(sphere("Geant_OeilD", 0.5, (1.35, -2.6, 21.0), MAT_EYE))
giant_parts.append(box("Geant_SourcilG", (1.3, 0.22, 0.22), (-1.35, -2.45, 21.9), MAT_EYE, rot=(0, 0, math.radians(20))))
giant_parts.append(box("Geant_SourcilD", (1.3, 0.22, 0.22), (1.35, -2.45, 21.9), MAT_EYE, rot=(0, 0, math.radians(-20))))
# angry mouth: angled boxes
giant_parts.append(box("Geant_Bouche", (2.4, 0.3, 0.35), (0, -2.85, 19.4), MAT_EYE))
for p in giant_parts:
    for c in list(p.users_collection):
        c.objects.unlink(p)
    COLL_GIANT.objects.link(p)

# ---------------------------------------------------------------- cardboard kit
COLL_KIT = bpy.data.collections.new("KitCarton")
scene.collection.children.link(COLL_KIT)

def corrugated_wall(name, width, height, thickness=0.5, loc=(0, 0, 0), rot=0):
    """Wall panel: two faces + visible corrugation stripes on the edge."""
    parts = []
    base = box(name + "_Face", (width, thickness, height),
               (loc[0], loc[1], loc[2] + height / 2), MAT_KRAFT, rot=(0, 0, rot))
    parts.append(base)
    n = max(3, int(width / 1.2))
    for i in range(n):
        off = -width / 2 + (i + 0.5) * (width / n)
        dx = math.cos(rot) * off
        dy = math.sin(rot) * off
        parts.append(box(f"{name}_Onde{i}", (0.12 * math.cos(rot), 0.12 * math.sin(rot), height * 0.94),
                         (loc[0] + dx, loc[1] + dy, loc[2] + height / 2 + 0.02),
                         MAT_DARKKRAFT))
    return parts

def cardboard_window(name, loc, width=4.0, height=3.0, rot=0):
    """Window = kraft frame + glass pane, mounted at 3m high."""
    t = 0.3
    cx, cy, cz = loc
    parts = []
    for w_, h_, dx, dz in ((width + t * 2, t, 0, (height + t) / 2),
                           (width + t * 2, t, 0, -(height + t) / 2),
                           (t, height + t * 2, -(width + t) / 2, 0),
                           (t, height + t * 2, (width + t) / 2, 0)):
        x = cx + dx * math.cos(rot)
        y = cy + dx * math.sin(rot)
        parts.append(box(f"{name}_Cadre", (w_, 0.55, h_), (x, y, cz + dz), MAT_DARKKRAFT, rot=(0, 0, rot)))
    parts.append(box(name + "_Vitre", (width, 0.12, height), (cx, cy, cz), MAT_TAPE, rot=(0, 0, rot)))
    # hand drawn marker arrows on frame
    return parts

def cardboard_door(name, loc, rot=0):
    parts = [box(name + "_Panneau", (3.4, 0.4, 6.5), (loc[0], loc[1], loc[2] + 3.25), MAT_KRAFT, rot=(0, 0, rot))]
    parts.append(sphere(name + "_Poignee", 0.22,
                        (loc[0] + 1.3 * math.cos(rot), loc[1] + 1.3 * math.sin(rot), loc[2] + 3.1),
                        MAT_STICK, segments=8))
    parts.append(box(name + "_CadreH", (4.0, 0.6, 0.4), (loc[0], loc[1], loc[2] + 6.7), MAT_DARKKRAFT, rot=(0, 0, rot)))
    return parts

def crate(name, loc, size=1.6, rot=0):
    parts = [box(name, (size, size, size), (loc[0], loc[1], loc[2] + size / 2), MAT_KRAFT, rot=(0, 0, rot))]
    parts.append(box(name + "_Scotch", (size, size * 1.02, 0.18),
                     (loc[0], loc[1], loc[2] + size / 2), MAT_TAPE, rot=(0, 0, rot)))
    return parts

def staircase(name, loc, steps=8):
    parts = []
    for i in range(steps):
        parts.append(box(f"{name}_Marche{i}", (3.0, 0.9, 0.4),
                         (loc[0], loc[1] + i * 0.9, loc[2] + i * 0.4), MAT_KRAFT))
        parts.append(box(f"{name}_Contre{i}", (3.0, 0.15, 0.4),
                         (loc[0], loc[1] + i * 0.9 - 0.45, loc[2] + i * 0.4 + 0.2), MAT_DARKKRAFT))
    return parts

# demo room: floor, two walls with window + door + furniture
kit = []
kit.append(box("Sol", (16, 12, 0.4), (0, 0, 0.2), MAT_KRAFT))
kit += corrugated_wall("MurNord", 16, 7, loc=(0, 6, 0))
kit += corrugated_wall("MurOuest", 12, 7, loc=(-8, 0, 0), rot=math.pi / 2)
kit += cardboard_window("Fenetre", (2.5, 6.05, 3.6))
kit += cardboard_door("Porte", (-4.5, 5.8, 0))
kit += crate("Boite1", (5.0, -3.0, 0.4))
kit += crate("Boite2", (5.0, -3.0, 2.0))
kit += crate("Boite3", (6.8, -3.4, 0.4), size=1.2, rot=0.4)
kit += staircase("Escalier", (-6.0, -4.0, 0.4))
# marker doodles on walls
for i, (x, z, txt) in enumerate(((3, 5.5, 1), (-2, 4.8, 1))):
    kit.append(box(f"Dessin{i}", (2.0, 0.1, 1.4), (x, 6.0 - 0.05, z), MAT_INKWALL))

for p in kit:
    for c in list(p.users_collection):
        c.objects.unlink(p)
    COLL_KIT.objects.link(p)

# ---------------------------------------------------------------- lighting + camera
sun = bpy.data.objects.new("Soleil", bpy.data.lights.new("Soleil", 'SUN'))
sun.data.energy = 6.0
sun.rotation_euler = (math.radians(45), 0, math.radians(35))
scene.collection.objects.link(sun)

fill = bpy.data.objects.new("Remplissage", bpy.data.lights.new("Remplissage", 'AREA'))
fill.data.energy = 4000
fill.data.size = 30
fill.location = (10, -18, 12)
fill.rotation_euler = (math.radians(55), 0, math.radians(-30))
scene.collection.objects.link(fill)

fill2 = bpy.data.objects.new("Contre", bpy.data.lights.new("Contre", 'AREA'))
fill2.data.energy = 2500
fill2.data.size = 20
fill2.location = (-14, -6, 10)
fill2.rotation_euler = (math.radians(70), 0, math.radians(65))
scene.collection.objects.link(fill2)

world = bpy.data.worlds.new("Monde")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.12, 0.12, 0.18, 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.0
scene.world = world

scene.view_settings.view_transform = 'Standard'
scene.view_settings.exposure = 0.9

cam = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
scene.collection.objects.link(cam)
scene.camera = cam

def render_to(path, location, look_at, lens=40):
    cam.location = location
    direction = Vector(look_at) - Vector(location)
    cam.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()
    cam.data.lens = lens
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

scene.render.engine = 'CYCLES'
scene.cycles.samples = 64
scene.cycles.use_denoising = False
scene.render.resolution_x = 960
scene.render.resolution_y = 540
scene.render.image_settings.file_format = 'PNG'

render_to(os.path.join(RENDERS, "stickmen_lineup.png"), (4, -6.5, 2.4), (4, 0, 1.5), 45)
render_to(os.path.join(RENDERS, "geant_enrage.png"), (0, 6, 24), (0, 30, 17), 40)
render_to(os.path.join(RENDERS, "salle_carton.png"), (-6, -9, 4.5), (1, 2, 2.5), 35)

# ---------------------------------------------------------------- exports
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "the_rage_assets.blend"))

for coll_name, fname in (("Stickmen", "stickmen"), ("GeantEnrage", "geant"), ("KitCarton", "kit_carton")):
    coll = bpy.data.collections[coll_name]
    for obj in list(bpy.data.objects):
        if obj.users_collection and coll_name not in [c.name for c in obj.users_collection]:
            pass
    bpy.ops.object.select_all(action='DESELECT')
    for obj in coll.all_objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = coll.all_objects[0]
    fbx = os.path.join(EXPORTS, fname + ".fbx")
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, apply_scale_options='FBX_SCALE_ALL',
                             object_types={'MESH'}, mesh_smooth_type='FACE')
    glb = os.path.join(EXPORTS, fname + ".glb")
    bpy.ops.export_scene.gltf(filepath=glb, use_selection=True, export_format='GLB')

print("BLENDER BUILD OK")
