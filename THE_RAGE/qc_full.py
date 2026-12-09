import bpy, os, math
from mathutils import Vector

bpy.ops.wm.open_mainfile(filepath="/workspace/rage/THE_RAGE_MONSTER.blend")
arm = bpy.data.objects["RageArmature"]
body = bpy.data.objects["RageMonsterMesh"]
OUT = "/workspace/rage"

# ---------- re-export main FBX with UVs ----------
bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True)
body.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.fbx(
    filepath=os.path.join(OUT, "THE_RAGE_MONSTER.fbx"),
    use_selection=True, bake_anim=False, add_leaf_bones=False,
    mesh_smooth_type='FACE',
)
print("REEXPORT_FBX_OK")

# ---------- QC PASS 1: geometry ----------
errors, infos = [], []
me = body.data
xs = [v.co.x for v in me.vertices]
ys = [v.co.y for v in me.vertices]
zs = [v.co.z for v in me.vertices]
height = max(zs) - min(zs)
span = max(xs) - min(xs)
infos.append(f"height={height:.3f} span={span:.3f} verts={len(me.vertices)} polys={len(me.polygons)}")
if not (2.2 < height < 2.6):
    errors.append(f"height out of range: {height:.3f}")

left = [v for v in me.vertices if v.co.x < -0.005]
right = [v for v in me.vertices if v.co.x > 0.005]
infos.append(f"left_verts={len(left)} right_verts={len(right)}")
if abs(len(left) - len(right)) > len(left) * 0.02:
    errors.append(f"asymmetry: {len(left)} vs {len(right)}")

# eye symmetry
eyes = [v for v in me.vertices if v.co.z > 2.0 and v.co.y < -0.1 and abs(v.co.x) > 0.03
        and abs(v.co.x) < 0.2 and v.co.z < 2.2]
infos.append(f"face_verts_detected={len(eyes)}")

# material slots
expect_mats = {'RAGE_Black', 'RAGE_Charcoal', 'RAGE_EyesEmissive', 'RAGE_RedAccent', 'RAGE_Teeth'}
got_mats = {m.name for m in me.materials}
if got_mats != expect_mats:
    errors.append(f"materials mismatch: {got_mats}")

# ---------- QC PASS 2: rig ----------
bones = arm.data.bones
deform = [b.name for b in bones if b.use_deform]
finger_bones = [b for b in deform if 'Hand' in b and any(k in b for k in ('Thumb', 'Index', 'Middle', 'Ring', 'Pinky'))]
infos.append(f"deform={len(deform)} finger_bones={len(finger_bones)}")
if len(finger_bones) != 30:
    errors.append(f"expected 30 finger bones, got {len(finger_bones)}")
required = ['Head', 'Neck', 'UpperTorso', 'LowerTorso', 'HumanoidRootPart']
for s in ('Left', 'Right'):
    required += [f"{s}Shoulder", f"{s}UpperArm", f"{s}LowerArm", f"{s}Hand",
                 f"{s}UpperLeg", f"{s}LowerLeg", f"{s}Foot"]
missing = [r for r in required if r not in bones]
if missing:
    errors.append(f"missing bones: {missing}")

# vertex groups coverage
counts = {}
for v in me.vertices:
    for el in v.groups:
        name = body.vertex_groups[el.group].name
        counts[name] = counts.get(name, 0) + 1
deform_names = list(deform)
empties = [n for n in deform_names if counts.get(n, 0) == 0]
if empties:
    errors.append(f"empty deform groups: {empties}")
infos.append(f"vertex_groups={len(body.vertex_groups)}")

# ---------- QC PASS 3: deformation under pose ----------
scene = bpy.context.scene
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='POSE')
rest_co = [v.co.copy() for v in me.vertices]
dg = bpy.context.evaluated_depsgraph_get()

def posed_test(name, setup):
    setup()
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    ev = body.evaluated_get(dg)
    bad = 0
    for i, v in enumerate(ev.data.vertices):
        c = v.co
        if not (math.isfinite(c.x) and math.isfinite(c.y) and math.isfinite(c.z)):
            bad += 1
    zmax = max(v.co.z for v in ev.data.vertices)
    zmin = min(v.co.z for v in ev.data.vertices)
    bpy.context.scene.frame_set(1)
    return bad, zmax, zmin

def setup_roar():
    arm.animation_data.action = bpy.data.actions["Roar"]
    bpy.context.scene.frame_set(45)

def setup_walk():
    arm.animation_data.action = bpy.data.actions["SlowWalk"]
    bpy.context.scene.frame_set(37)

def setup_run():
    arm.animation_data.action = bpy.data.actions["Run"]
    bpy.context.scene.frame_set(19)

for nm, st in (("Roar", setup_roar), ("SlowWalk", setup_walk), ("Run", setup_run)):
    bad, zmax, zmin = posed_test(nm, st)
    infos.append(f"pose[{nm}] nonfinite={bad} zrange=({zmin:.2f},{zmax:.2f})")
    if bad > 0:
        errors.append(f"pose {nm}: {bad} non-finite vertices")

bpy.ops.object.mode_set(mode='OBJECT')

# ---------- QC renders (posed) ----------
scene.render.engine = 'CYCLES'
scene.cycles.samples = 24
scene.cycles.use_denoising = False
scene.render.resolution_x = 512
scene.render.resolution_y = 512
cam = bpy.data.objects.get("QCCam")
if cam is None:
    cam_data = bpy.data.cameras.new("QCCam")
    cam = bpy.data.objects.new("QCCam", cam_data)
    bpy.context.scene.collection.objects.link(cam)
scene.camera = cam
sun = bpy.data.objects.get("Sun")
if sun is None:
    sd = bpy.data.lights.new("Sun", 'SUN')
    sd.energy = 3.0
    sun = bpy.data.objects.new("Sun", sd)
    bpy.context.scene.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(50), 0, math.radians(30))
bpy.context.scene.world = bpy.data.worlds.get("QCWorld") or bpy.data.worlds.new("QCWorld")
bpy.context.scene.world.use_nodes = True
bg = bpy.context.scene.world.node_tree.nodes.get("Background")
if bg:
    bg.inputs[0].default_value = (0.25, 0.25, 0.28, 1)
posed_shots = [("Roar", 45, "iso"), ("ArmReach", 70, "front"), ("SlowWalk", 37, "front")]
for act_name, frame, view in posed_shots:
    arm.animation_data.action = bpy.data.actions[act_name]
    scene.frame_set(frame)
    if view == "front":
        cam.location, cam.rotation_euler = (0, -6.5, 1.25), (math.radians(80), 0, 0)
    else:
        cam.location, cam.rotation_euler = (-4.2, -4.2, 2.4), (math.radians(80), 0, math.radians(-45))
    scene.render.filepath = os.path.join(OUT, "qc", f"qc_pose_{act_name}.png")
    bpy.ops.render.render(write_still=True)
arm.animation_data.action = bpy.data.actions["IdleRage"]
print("POSED_RENDERS_OK")

print("QC_INFOS:", infos)
print("QC_ERRORS:", errors if errors else "NONE")
