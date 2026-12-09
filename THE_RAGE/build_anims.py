import bpy, math

bpy.ops.wm.open_mainfile(filepath="/workspace/rage/THE_RAGE_MONSTER.blend")
arm = bpy.data.objects["RageArmature"]
pb = arm.pose.bones

def set_ik_off():
    for suf in ("Left", "Right"):
        for bn in (f"{suf}LowerArm", f"{suf}LowerLeg"):
            for c in pb[bn].constraints:
                if c.type == 'IK':
                    c.influence = 0.0

def key(bone, rot=None, loc=None, frame=1):
    b = pb[bone]
    if rot is not None:
        b.rotation_euler = rot
        b.keyframe_insert("rotation_euler", frame=frame)
    if loc is not None:
        b.location = loc
        b.keyframe_insert("location", frame=frame)

D = math.radians

ANIMS = {}

# 1. Idle Rage
ANIMS["IdleRage"] = (120, [
    ("UpperTorso", [(1, (D(-2), 0, 0)), (60, (D(-3.5), 0, 0)), (120, (D(-2), 0, 0))]),
    ("Head", [(1, (D(4), 0, D(-4))), (60, (D(6), 0, D(-6))), (120, (D(4), 0, D(-4)))]),
    ("LeftShoulder", [(1, (0, 0, 0)), (60, (0, 0, D(2))), (120, (0, 0, 0))]),
    ("RightShoulder", [(1, (0, 0, 0)), (60, (0, 0, D(-2))), (120, (0, 0, 0))]),
])

# 2. Heavy Breathing
ANIMS["HeavyBreathing"] = (160, [
    ("UpperTorso", [(1, (D(0), 0, 0)), (40, (D(-8), 0, 0)), (80, (D(2), 0, 0)),
                    (120, (D(-8), 0, 0)), (160, (D(0), 0, 0))]),
    ("Head", [(1, (D(2), 0, 0)), (40, (D(-6), 0, 0)), (80, (D(4), 0, 0)),
              (120, (D(-6), 0, 0)), (160, (D(2), 0, 0))]),
    ("LeftShoulder", [(1, (0, 0, 0)), (40, (0, 0, D(4))), (80, (0, 0, 0)),
                      (120, (0, 0, D(4))), (160, (0, 0, 0))]),
    ("RightShoulder", [(1, (0, 0, 0)), (40, (0, 0, D(-4))), (80, (0, 0, 0)),
                       (120, (0, 0, D(-4))), (160, (0, 0, 0))]),
])

# 3. Head Tilt
ANIMS["HeadTilt"] = (150, [
    ("Head", [(1, (D(4), 0, 0)), (50, (0, 0, D(20))), (100, (0, 0, D(-20))), (150, (D(4), 0, 0))]),
    ("Neck", [(1, (0, 0, 0)), (50, (0, 0, D(6))), (100, (0, 0, D(-6))), (150, (0, 0, 0))]),
    ("UpperTorso", [(1, (D(-2), 0, 0)), (150, (D(-2), 0, 0))]),
])

# 4. Angry Stare
ANIMS["AngryStare"] = (100, [
    ("Head", [(1, (D(-5), 0, 0)), (30, (D(-6), 0, D(2))), (60, (D(-6), 0, D(-2))),
              (100, (D(-5), 0, 0))]),
    ("UpperTorso", [(1, (D(-3), 0, 0)), (100, (D(-3), 0, 0))]),
    ("Neck", [(1, (D(2), 0, 0)), (100, (D(2), 0, 0))]),
])

# 5. Arm Reach (right arm forward)
ANIMS["ArmReach"] = (120, [
    ("RightUpperArm", [(1, (0, 0, 0)), (25, (0, 0, D(-40))), (55, (0, 0, D(-78))),
                       (90, (0, 0, D(-78))), (120, (0, 0, 0))]),
    ("RightLowerArm", [(1, (0, 0, 0)), (55, (0, 0, D(-20))), (90, (0, 0, D(-24))),
                       (120, (0, 0, 0))]),
    ("RightHand", [(1, (0, 0, 0)), (55, (D(-15), 0, 0)), (90, (D(-15), 0, 0)), (120, (0, 0, 0))]),
    ("UpperTorso", [(1, (D(-2), 0, 0)), (55, (D(-6), 0, D(-6))), (90, (D(-6), 0, D(-6))),
                    (120, (D(-2), 0, 0))]),
])

# 6. Slow Walk
walk_keys = [(1, 24), (13, 12), (25, -24), (37, -12), (49, 24), (61, 12),
             (73, -24), (85, -12), (96, 24)]
ANIMS["SlowWalk"] = (96, [
    ("LeftUpperLeg", [(f, (0, D(a), 0)) for f, a in walk_keys]),
    ("RightUpperLeg", [(f, (0, D(-a), 0)) for f, a in walk_keys]),
    ("LeftLowerLeg", [(1, (0, D(5), 0)), (13, (0, D(30), 0)), (25, (0, D(5), 0)),
                      (49, (0, D(5), 0)), (61, (0, D(30), 0)), (73, (0, D(5), 0)), (96, (0, D(5), 0))]),
    ("RightLowerLeg", [(1, (0, D(5), 0)), (13, (0, D(5), 0)), (25, (0, D(5), 0)),
                       (37, (0, D(30), 0)), (49, (0, D(5), 0)), (61, (0, D(5), 0)),
                       (73, (0, D(5), 0)), (85, (0, D(30), 0)), (96, (0, D(5), 0))]),
    ("LeftUpperArm", [(1, (0, 0, D(10))), (25, (0, 0, D(-12))), (49, (0, 0, D(10))),
                      (73, (0, 0, D(-12))), (96, (0, 0, D(10)))]),
    ("RightUpperArm", [(1, (0, 0, D(-10))), (25, (0, 0, D(12))), (49, (0, 0, D(-10))),
                       (73, (0, 0, D(12))), (96, (0, 0, D(-10)))]),
    ("HumanoidRootPart", [(1, None, (0, 0, 0)), (13, None, (0, 0, -0.03)),
                          (25, None, (0, 0, 0.02)), (37, None, (0, 0, -0.03)),
                          (49, None, (0, 0, 0.02)), (61, None, (0, 0, -0.03)),
                          (73, None, (0, 0, 0.02)), (85, None, (0, 0, -0.03)),
                          (96, None, (0, 0, 0))]),
    ("UpperTorso", [(1, (D(-4), 0, 0)), (96, (D(-4), 0, 0))]),
])

# 7. Run
run_keys = [(1, 34), (7, -14), (13, -34), (19, 14), (25, 34), (31, -14), (37, -34), (43, 14), (48, 34)]
ANIMS["Run"] = (48, [
    ("LeftUpperLeg", [(f, (0, D(a), 0)) for f, a in run_keys]),
    ("RightUpperLeg", [(f, (0, D(-a), 0)) for f, a in run_keys]),
    ("LeftLowerLeg", [(1, (0, D(20), 0)), (7, (0, D(70), 0)), (13, (0, D(20), 0)),
                      (25, (0, D(20), 0)), (31, (0, D(70), 0)), (37, (0, D(20), 0)), (48, (0, D(20), 0))]),
    ("RightLowerLeg", [(1, (0, D(20), 0)), (19, (0, D(20), 0)), (25, (0, D(20), 0)),
                       (31, (0, D(70), 0)), (37, (0, D(20), 0)), (43, (0, D(70), 0)), (48, (0, D(20), 0))]),
    ("LeftUpperArm", [(1, (0, 0, D(20))), (13, (0, 0, D(-24))), (25, (0, 0, D(20))),
                      (37, (0, 0, D(-24))), (48, (0, 0, D(20)))]),
    ("RightUpperArm", [(1, (0, 0, D(-20))), (13, (0, 0, D(24))), (25, (0, 0, D(-20))),
                       (37, (0, 0, D(24))), (48, (0, 0, D(-20)))]),
    ("HumanoidRootPart", [(1, None, (0, 0, 0)), (7, None, (0, 0, -0.07)),
                          (13, None, (0, 0, 0.03)), (19, None, (0, 0, -0.07)),
                          (25, None, (0, 0, 0.03)), (31, None, (0, 0, -0.07)),
                          (37, None, (0, 0, 0.03)), (43, None, (0, 0, -0.07)),
                          (48, None, (0, 0, 0))]),
    ("UpperTorso", [(1, (D(-14), 0, 0)), (48, (D(-14), 0, 0))]),
    ("Head", [(1, (D(10), 0, 0)), (48, (D(10), 0, 0))]),
])

# 8. Roar
ANIMS["Roar"] = (140, [
    ("Head", [(1, (0, 0, 0)), (20, (D(18), 0, 0)), (45, (D(22), 0, 0)),
              (75, (D(20), 0, D(-6))), (100, (D(8), 0, 0)), (140, (0, 0, 0))]),
    ("Neck", [(1, (0, 0, 0)), (45, (D(8), 0, 0)), (100, (0, 0, 0)), (140, (0, 0, 0))]),
    ("UpperTorso", [(1, (D(-2), 0, 0)), (45, (D(-14), 0, 0)), (100, (D(-4), 0, 0)),
                    (140, (D(-2), 0, 0))]),
    ("LowerTorso", [(1, (0, 0, 0)), (45, (D(6), 0, 0)), (100, (0, 0, 0)), (140, (0, 0, 0))]),
    ("LeftShoulder", [(1, (0, 0, 0)), (45, (0, 0, D(35))), (100, (0, 0, D(10))), (140, (0, 0, 0))]),
    ("RightShoulder", [(1, (0, 0, 0)), (45, (0, 0, D(-35))), (100, (0, 0, D(-10))), (140, (0, 0, 0))]),
    ("LeftUpperArm", [(1, (0, 0, 0)), (45, (0, 0, D(18))), (100, (0, 0, 0)), (140, (0, 0, 0))]),
    ("RightUpperArm", [(1, (0, 0, 0)), (45, (0, 0, D(-18))), (100, (0, 0, 0)), (140, (0, 0, 0))]),
    ("HumanoidRootPart", [(1, None, (0, 0, 0)), (45, None, (0, 0, 0.06)), (100, None, (0, 0, 0)),
                          (140, None, (0, 0, 0))]),
])

made = []
for name, (end, tracks) in ANIMS.items():
    for b in pb.values():
        b.rotation_euler = (0, 0, 0)
        b.location = (0, 0, 0)
    set_ik_off()
    act = bpy.data.actions.new(name)
    arm.animation_data_create()
    arm.animation_data.action = act
    for entry in tracks:
        bone = entry[0]
        keys = entry[1]
        for k in keys:
            rot = k[1] if len(k) > 1 else None
            loc = k[2] if len(k) > 2 else None
            key(bone, rot, loc, frame=k[0])
    act.use_fake_user = True
    made.append(name)

arm.animation_data.action = bpy.data.actions["IdleRage"]
print("ANIMS_OK", made)
bpy.ops.wm.save_as_mainfile(filepath="/workspace/rage/THE_RAGE_MONSTER.blend")
print("SAVED")
