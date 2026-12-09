import bpy, bmesh, math
from mathutils import Vector, Matrix

C = bpy.context

def clear_scene():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.armatures, bpy.data.actions):
        for x in list(block):
            if x.users == 0:
                block.remove(x)

def make_mat(name, color, rough=0.6, metal=0.0, emit=None, emit_strength=0.0):
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = emit_strength
    return m

def obj_from_bm(name, bm, mat=None, smooth=True):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new(name, mesh)
    C.collection.objects.link(ob)
    if mat:
        mesh.materials.append(mat)
    for p in mesh.polygons:
        p.use_smooth = smooth
    return ob

def sphere(name, center, scale, mat=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, radius=1, location=center)
    ob = C.active_object
    ob.name = name
    ob.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    if mat:
        ob.data.materials.append(mat)
    return ob

def box(name, center, scale, rot=(0, 0, 0), mat=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center, rotation=rot)
    ob = C.active_object
    ob.name = name
    ob.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    if mat:
        ob.data.materials.append(mat)
    return ob

def make_tube(name, spine, radii, segments=14, mat=None):
    bm = bmesh.new()
    spine = [Vector(p) for p in spine]
    n = len(spine)
    up = Vector((0, 0, 1))
    t0 = (spine[1] - spine[0]).normalized()
    if abs(t0.dot(up)) > 0.9:
        up = Vector((0, 1, 0))
    normal = t0.cross(up).normalized()
    prev_t = t0
    rings = []
    for i, p in enumerate(spine):
        if i < n - 1:
            t = (spine[i + 1] - p).normalized()
        else:
            t = (p - spine[i - 1]).normalized()
        axis = prev_t.cross(t)
        if axis.length > 1e-6:
            ang = prev_t.angle(t)
            normal = Matrix.Rotation(ang, 4, axis.normalized()) @ normal
        normal = (normal - t * normal.dot(t)).normalized()
        binorm = t.cross(normal).normalized()
        ring = []
        for s in range(segments):
            a = 2 * math.pi * s / segments
            v = normal * (math.cos(a) * radii[i]) + binorm * (math.sin(a) * radii[i]) + p
            ring.append(bm.verts.new(v))
        rings.append(ring)
        prev_t = t
    for i in range(n - 1):
        for s in range(segments):
            bm.faces.new((rings[i][s], rings[i][(s + 1) % segments],
                          rings[i + 1][(s + 1) % segments], rings[i + 1][s]))
    try:
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
    except ValueError:
        pass
    return obj_from_bm(name, bm, mat)

def flat_poly(name, pts, y, thick, mat):
    """Extruded flat polygon in XZ plane at depth y."""
    bm = bmesh.new()
    vs = [bm.verts.new((p[0], y + thick / 2, p[1])) for p in pts]
    vs2 = [bm.verts.new((p[0], y - thick / 2, p[1])) for p in pts]
    n = len(pts)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((vs[i], vs[j], vs2[j], vs2[i]))
    bm.faces.new(vs)
    bm.faces.new(vs2[::-1])
    return obj_from_bm(name, bm, mat, smooth=False)

def tri_plate(name, tris, y, mat):
    """List of 2D triangles (x,z) as thin plates at depth y."""
    bm = bmesh.new()
    for tri in tris:
        vs = [bm.verts.new((p[0], y, p[1])) for p in tri]
        bm.faces.new(vs)
    return obj_from_bm(name, bm, mat, smooth=False)

clear_scene()

mat_black = make_mat("RAGE_Black", (0.010, 0.010, 0.013), rough=0.55)
mat_charcoal = make_mat("RAGE_Charcoal", (0.055, 0.055, 0.062), rough=0.62)
mat_eyes = make_mat("RAGE_EyesEmissive", (1.0, 1.0, 1.0), rough=0.25,
                    emit=(1.0, 1.0, 1.0), emit_strength=3.0)
mat_red = make_mat("RAGE_RedAccent", (0.11, 0.008, 0.008), rough=0.45)
mat_teeth = make_mat("RAGE_Teeth", (0.85, 0.85, 0.85), rough=0.35,
                     emit=(0.9, 0.9, 0.9), emit_strength=0.25)

parts = []

# ---------------- HEAD ----------------
head = sphere("Head", (0, 0, 2.12), (0.20, 0.19, 0.23), mat_black)
parts.append(head)

# Neck
parts.append(make_tube("Neck", [(0, 0, 1.66), (0, 0, 1.80), (0, 0, 1.94)],
                       [0.085, 0.08, 0.075], mat=mat_black))

# Torso (charcoal)
torso = make_tube("Torso",
                  [(0, -0.01, 0.90), (0, 0, 1.06), (0, 0, 1.28),
                   (0, 0, 1.48), (0, 0, 1.64), (0, 0, 1.78)],
                  [0.115, 0.135, 0.15, 0.165, 0.175, 0.155], segments=20, mat=mat_charcoal)
bpy.ops.object.select_all(action='DESELECT')
torso.select_set(True)
C.view_layer.objects.active = torso
bpy.ops.object.transform_apply(scale=False, rotation=False)
# flatten front-back
for v in torso.data.vertices:
    v.co.y *= 0.78
parts.append(torso)

# Pelvis block
parts.append(sphere("Pelvis", (0, 0, 0.93), (0.12, 0.10, 0.10), mat_charcoal))

# ---------------- FACE ----------------
# Eyes: emissive white, slightly narrowed
for s in (-1, 1):
    e = sphere("EyeL" if s < 0 else "EyeR",
               (0.085 * s, -0.163, 2.13), (0.050, 0.036, 0.044), mat_eyes)
    parts.append(e)

# Angry eyebrows: inner ends tilted down
for s in (-1, 1):
    rot_y = math.radians(24 * s)   # left brow (+24) lowers its +X (inner) end
    b = box("BrowL" if s < 0 else "BrowR",
            (0.09 * s, -0.168, 2.225), (0.125, 0.028, 0.038),
            rot=(0, rot_y, 0), mat=mat_black)
    parts.append(b)

# Mouth: jagged angry snarl (modeled geometry, red-dark interior)
mouth_pts = [
    (-0.15, 0.055), (-0.11, -0.005), (-0.07, 0.050), (-0.035, -0.015),
    (0.0, 0.055), (0.035, -0.015), (0.07, 0.050), (0.11, -0.005),
    (0.15, 0.055), (0.165, -0.02),
    (0.11, -0.085), (0.055, -0.115), (0.0, -0.128), (-0.055, -0.115),
    (-0.11, -0.085), (-0.165, -0.02),
]
mouth = flat_poly("Mouth", mouth_pts, -0.152, 0.026, mat_red)
bpy.ops.object.select_all(action='DESELECT')
mouth.select_set(True)
C.view_layer.objects.active = mouth
mouth.location = (0, 0, 1.98)
bpy.ops.object.transform_apply(location=True)
# scale the snarl to the smaller head
for v in mouth.data.vertices:
    v.co.x *= 0.8
    v.co.z = (v.co.z - 1.98) * 0.7 + 1.98
parts.append(mouth)

# Fangs: white triangles from top edge
fang_xs = [-0.11, -0.035, 0.035, 0.11]
fang_tris = []
for fx in fang_xs:
    ztop = 0.052 if abs(fx) > 0.06 else 0.052
    fang_tris.append([(fx - 0.022, ztop), (fx + 0.022, ztop), (fx, ztop - 0.055)])
fangs = tri_plate("Teeth", fang_tris, -0.172, mat_teeth)
bpy.ops.object.select_all(action='DESELECT')
fangs.select_set(True)
C.view_layer.objects.active = fangs
fangs.location = (0, 0, 1.98)
bpy.ops.object.transform_apply(location=True)
for v in fangs.data.vertices:
    v.co.x *= 0.8
    v.co.z = (v.co.z - 1.98) * 0.7 + 1.98
parts.append(fangs)

# ---------------- ARMS + HANDS ----------------
def build_arm(s, suffix, mat):
    sh = sphere(f"Shoulder{suffix}", (0.20 * s, 0, 1.70), (0.11, 0.10, 0.11), mat)
    up = make_tube(f"UpperArm{suffix}",
                   [(0.19 * s, 0, 1.70), (0.34 * s, 0.005, 1.685),
                    (0.52 * s, 0.008, 1.665), (0.66 * s, 0.01, 1.645)],
                   [0.085, 0.075, 0.065, 0.058], mat=mat)
    fore = make_tube(f"ForeArm{suffix}",
                     [(0.66 * s, 0.01, 1.645), (0.85 * s, 0.012, 1.625),
                      (1.00 * s, 0.012, 1.610), (1.10 * s, 0.012, 1.602)],
                     [0.056, 0.052, 0.049, 0.047], mat=mat)
    # Big claw hand: large palm, long sharp downward-curved claws
    palm = sphere(f"Hand{suffix}", (1.22 * s, 0.012, 1.60),
                  (0.185, 0.06, 0.145), mat)
    objs = [sh, up, fore, palm]
    # Claws (index, middle, ring, pinky) fanned along Z, hooked downward
    fingers = [
        ("Index", -0.085, 1.15, -0.020, 0.036),
        ("Middle", -0.028, 1.30, -0.006, 0.038),
        ("Ring", 0.030, 1.18, 0.006, 0.036),
        ("Pinky", 0.088, 0.92, 0.018, 0.032),
    ]
    SEG = [0.155, 0.135, 0.125]
    TAPER = [1.0, 0.72, 0.45, 0.05]
    CURL = [0.020, 0.065, 0.135]
    for fname, zoff, flen, fan, frad in fingers:
        L = [c * flen for c in SEG]
        y0 = 0.012
        sp = [(1.34 * s, y0, 1.60 + zoff)]
        xx, yy, zz = 1.34 * s, y0, 1.60 + zoff
        for i in range(3):
            xx += L[i] * s
            yy -= CURL[i]
            zz += fan * (i + 1)
            sp.append((xx, yy, zz))
        r = [frad * t for t in TAPER]
        parts_idx = make_tube(f"Claw{suffix}{fname}", sp, r, segments=10, mat=mat)
        objs.append(parts_idx)
    # Thumb-claw toward front
    tsp = [(1.16 * s, -0.075, 1.50), (1.24 * s, -0.150, 1.455),
           (1.31 * s, -0.205, 1.400), (1.36 * s, -0.245, 1.335)]
    thumb = make_tube(f"Claw{suffix}Thumb", tsp,
                      [0.040, 0.030, 0.019, 0.002], segments=10, mat=mat)
    objs.append(thumb)
    return objs

for s, suf in ((-1, "L"), (1, "R")):
    parts.extend(build_arm(s, suf, mat_black))

# ---------------- LEGS + FEET ----------------
def build_leg(s, suffix, mat):
    thigh = make_tube(f"Thigh{suffix}",
                      [(0.095 * s, 0, 0.95), (0.10 * s, 0, 0.78),
                       (0.10 * s, 0, 0.62), (0.10 * s, 0, 0.52)],
                      [0.062, 0.052, 0.046, 0.043], mat=mat)
    shin = make_tube(f"Shin{suffix}",
                     [(0.10 * s, 0, 0.52), (0.10 * s, 0, 0.34),
                      (0.10 * s, 0, 0.18), (0.10 * s, 0, 0.10)],
                     [0.042, 0.038, 0.035, 0.034], mat=mat)
    knee = sphere(f"Knee{suffix}", (0.10 * s, 0, 0.52), (0.045, 0.045, 0.045), mat)
    foot = sphere(f"Foot{suffix}", (0.10 * s, -0.045, 0.055), (0.055, 0.125, 0.055), mat)
    return [thigh, shin, knee, foot]

for s, suf in ((-1, "L"), (1, "R")):
    parts.extend(build_leg(s, suf, mat_black))

# ---------------- JOIN ----------------
bpy.ops.object.select_all(action='DESELECT')
for ob in parts:
    ob.select_set(True)
C.view_layer.objects.active = parts[0]
bpy.ops.object.join()
body = C.active_object
body.name = "RageMonsterMesh"

stats = {
    "verts": len(body.data.vertices),
    "faces": len(body.data.polygons),
    "materials": [m.name for m in body.data.materials],
    "bbox": [tuple(round(v, 3) for v in (body.matrix_world @ Vector(c))) for c in body.bound_box],
}
print("BUILD_OK", stats)
bpy.ops.wm.save_as_mainfile(filepath="/workspace/rage/THE_RAGE_MONSTER.blend")
print("SAVED")
