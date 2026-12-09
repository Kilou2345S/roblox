import bpy, math, sys
sys.path.append("/workspace/rage")
from claw_defs import PALM_CENTER, PALM_SCALE, CLAWS, CLAW_SEGMENTS, CLAW_CURL, THUMB_POINTS

C = bpy.context
bpy.ops.wm.open_mainfile(filepath="/workspace/rage/THE_RAGE_MONSTER.blend")

body = bpy.data.objects["RageMonsterMesh"]

# ---------------- ARMATURE ----------------
arm_data = bpy.data.armatures.new("RageRig")
arm = bpy.data.objects.new("RageArmature", arm_data)
C.collection.objects.link(arm)
arm.location = (0, 0, 0)
C.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')

E = arm_data.edit_bones

def bone(name, head, tail, parent=None, deform=True):
    b = E.new(name)
    b.head = head
    b.tail = tail
    b.use_deform = deform
    if parent:
        b.parent = E[parent]
    return b

V = lambda x, y, z: (x, y, z)

# Core chain
bone("HumanoidRootPart", V(0, 0, 1.00), V(0, 0, 1.16), deform=False)
bone("LowerTorso", V(0, 0, 0.86), V(0, 0, 1.08), "HumanoidRootPart")
bone("UpperTorso", V(0, 0, 1.08), V(0, 0, 1.70), "LowerTorso")
bone("Neck", V(0, 0, 1.70), V(0, 0, 1.84), "UpperTorso")
bone("Head", V(0, 0, 1.84), V(0, 0, 2.32), "Neck")

for S, suf in ((-1, "Left"), (1, "Right")):
    bone(f"{suf}Shoulder", V(0.06 * S, 0, 1.68), V(0.20 * S, 0, 1.70), "UpperTorso")
    bone(f"{suf}UpperArm", V(0.20 * S, 0, 1.70), V(0.66 * S, 0.01, 1.645), f"{suf}Shoulder")
    bone(f"{suf}LowerArm", V(0.66 * S, 0.01, 1.645), V(1.10 * S, 0.012, 1.602), f"{suf}UpperArm")
    bone(f"{suf}Hand", V(1.10 * S, 0.012, 1.602), V(1.30 * S, 0.012, 1.60), f"{suf}LowerArm")

    fingers = [
        ("Index", -0.085, 1.15, -0.020),
        ("Middle", -0.028, 1.30, -0.006),
        ("Ring", 0.030, 1.18, 0.006),
        ("Pinky", 0.088, 0.92, 0.018),
    ]
    for fname, zoff, flen, fan in fingers:
        L = [c * flen for c in CLAW_SEGMENTS]
        x0 = 1.34 * S
        z0 = 1.60 + zoff
        p = V(x0, 0.012, z0)
        prev = f"{suf}Hand"
        for i in range(3):
            x1 = x0 + (sum(L[:i + 1])) * S
            y1 = 0.012 - sum(CLAW_CURL[:i + 1])
            z1 = z0 + fan * (i + 1)
            nm = f"{suf}Hand{fname}{i + 1}"
            bone(nm, p, V(x1, y1, z1), prev)
            p = V(x1, y1, z1)
            prev = nm
    # Thumb
    tsp = [(px * S, py, pz) for px, py, pz in THUMB_POINTS]
    prev = f"{suf}Hand"
    for i in range(3):
        bone(f"{suf}HandThumb{i + 1}", tsp[i], tsp[i + 1], prev)
        prev = f"{suf}HandThumb{i + 1}"

    bone(f"{suf}UpperLeg", V(0.095 * S, 0, 0.95), V(0.10 * S, 0, 0.52), "LowerTorso")
    bone(f"{suf}LowerLeg", V(0.10 * S, 0, 0.52), V(0.10 * S, 0, 0.10), f"{suf}UpperLeg")
    bone(f"{suf}Foot", V(0.10 * S, 0, 0.10), V(0.10 * S, -0.13, 0.05), f"{suf}LowerLeg")

    # IK targets (non-deform)
    bone(f"{suf}HandIK", V(1.30 * S, 0.012, 1.60), V(1.45 * S, 0.012, 1.60),
         "HumanoidRootPart", deform=False)
    bone(f"{suf}FootIK", V(0.10 * S, 0, 0.10), V(0.10 * S, -0.13, 0.05),
         "HumanoidRootPart", deform=False)

bpy.ops.object.mode_set(mode='OBJECT')

# IK constraints
for S, suf in ((-1, "Left"), (1, "Right")):
    la = arm.pose.bones[f"{suf}LowerArm"]
    c = la.constraints.new('IK')
    c.target = arm
    c.subtarget = f"{suf}HandIK"
    c.chain_count = 2
    ll = arm.pose.bones[f"{suf}LowerLeg"]
    c = ll.constraints.new('IK')
    c.target = arm
    c.subtarget = f"{suf}FootIK"
    c.chain_count = 2

# ---------------- WEIGHTS ----------------
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
arm.select_set(True)
C.view_layer.objects.active = arm
bpy.ops.object.parent_set(type='ARMATURE_AUTO')

n_def = sum(1 for b in arm_data.bones if b.use_deform)
print("RIG_OK deform_bones:", n_def, "total_bones:", len(arm_data.bones))
bpy.ops.wm.save_as_mainfile(filepath="/workspace/rage/THE_RAGE_MONSTER.blend")
print("SAVED")
