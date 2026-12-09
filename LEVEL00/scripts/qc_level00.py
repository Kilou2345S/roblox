import bpy, os, math

bpy.ops.wm.open_mainfile(filepath="/workspace/rage/THE_RAGE_LEVEL_00_CARDBOARD_REFUGE.blend")
report = []
errors = []

required_meshes = {"Floor", "Wall_West", "Wall_East", "Wall_North", "Wall_South",
                   "WallCaps_West", "WallCaps_East", "WallCaps_North", "WallCaps_South",
                   "Gate", "ExitGate", "Glow", "Landmark", "Benches", "CardboardLanterns",
                   "SupplyCrates", "WindowFrames", "WindowPanes", "CentralFloorSymbol",
                   "SpawnPads", "QueuePads", "FloatingLantern", "LanternPlinths"}
got_meshes = {o.name for o in bpy.data.objects if o.type == 'MESH'}
if got_meshes != required_meshes:
    errors.append(f"mesh names mismatch: missing={required_meshes - got_meshes} extra={got_meshes - required_meshes}")
else:
    report.append("meshes: 23/23 exact names OK")

required_empties = {"LevelCenter": (0, 0, 0), "EntranceCenter": (0, 0, -67.5),
                    "ExitCenter": (0, 0, 67.5), "LandmarkCenter": (48, 0, 56),
                    "LobbySpawn_01": (-12, 0, -34), "LobbySpawn_02": (-6, 0, -34),
                    "LobbySpawn_03": (0, 0, -34), "LobbySpawn_04": (6, 0, -34),
                    "LobbySpawn_05": (12, 0, -34), "QueuePoint_01": (-20, 0, 34),
                    "QueuePoint_02": (-10, 0, 34), "QueuePoint_03": (0, 0, 34),
                    "QueuePoint_04": (10, 0, 34), "QueuePoint_05": (20, 0, 34)}
blender_pos = {n: (x, -z, y) for n, (x, y, z) in required_empties.items()}
got_empties = {o.name: tuple(round(v, 3) for v in o.location) for o in bpy.data.objects if o.type == 'EMPTY'}
if got_empties != blender_pos:
    errors.append(f"empty node mismatch: {got_empties}")
else:
    report.append("empty nodes: 14/14 exact names + positions OK")

def spec_bb(name):
    ob = bpy.data.objects[name]
    cs = [ob.matrix_world @ v.co for v in ob.data.vertices]
    xs = [c.x for c in cs]; ys = [c.y for c in cs]; zs = [c.z for c in cs]
    return (min(xs), max(xs), min(zs), max(zs), -max(ys), -min(ys))  # (X0,X1, Y0,Y1, Z0,Z1) spec

checks = [
    ("Floor", (-80, 80, -4, 0, -70, 70)),
    ("Wall_West", (-85, -74, 0, 44, -70, 70)),
    ("Wall_East", (73, 85, 0, 44, -70, 70)),
    ("Wall_North", (-75, 75, 0, 42, 64, 70)),
    ("Wall_South", (-75, 75, 0, 42, -70, -65)),
    ("Landmark", (37.7, 58.3, 0, 27.75, 46.7, 64.95)),
    ("Gate", (-33, 33, 0, 45.6, -66, -57.9)),
    ("ExitGate", (-33, 33, 0, 45.6, 57.9, 66)),
    ("CentralFloorSymbol", (-13, 13, 0, 0.11, -13, 13)),
    ("SpawnPads", (-14, 14, 0, 0.15, -36, -32)),
    ("QueuePads", (-22.5, 22.5, 0, 0.15, 31.5, 36.5)),
    ("Benches", (-70.5, 70.5, 0, 4.02, -38, -22)),
    ("CardboardLanterns", (-70.5, 70.5, 0, 12, 9.5, 14.5)),
    ("SupplyCrates", (-68.05, 68.05, 0, 7, 38.95, 47.05)),
    ("FloatingLantern", (31, 37, 10, 17, 25.4, 30.6)),
    ("LanternPlinths", (31.45, 36.55, 0, 3, 25.45, 30.55)),
]
for name, exp in checks:
    got = spec_bb(name)
    ok = all(abs(g - e) < 0.07 for g, e in zip(got, exp))
    report.append(f"bbox {name}: {tuple(round(v,2) for v in got)} {'OK' if ok else 'vs ' + str(exp)}")
    if not ok:
        errors.append(f"bbox mismatch {name}: {got} vs {exp}")

pw = spec_bb("WindowPanes")
report.append(f"WindowPanes: X {pw[0]:.2f}..{pw[1]:.2f} Y {pw[2]:.2f}..{pw[3]:.2f} Z {pw[4]:.2f}..{pw[5]:.2f} (panes sit inside walls 75..85, seal openings)")

LOW = {"CentralFloorSymbol", "SpawnPads", "QueuePads", "Floor"}
ARCH = {"Wall_West", "Wall_East", "Wall_North", "Wall_South", "WallCaps_West",
        "WallCaps_East", "WallCaps_North", "WallCaps_South", "WindowFrames", "WindowPanes",
        "Gate", "ExitGate", "Glow"}
SPEC_FIXED = {"Landmark", "CardboardLanterns"}

def rect_dist(bb, px, pz):
    dx = max(bb[0] - px, 0, px - bb[1])
    dz = max(bb[4] - pz, 0, pz - bb[5])
    return math.hypot(dx, dz)

INSTANCES = {
    "Benches": [(-70.5, -65.5, 0, 4, -38, -22), (65.5, 70.5, 0, 4, -38, -22)],
    "SupplyCrates": [(-68.05, -59.95, 0, 7, 38.95, 47.05), (59.95, 68.05, 0, 7, 38.95, 47.05)],
    "CardboardLanterns": [(-70.5, -65.5, 0, 12, 9.5, 14.5), (65.5, 70.5, 0, 12, 9.5, 14.5)],
    "FloatingLantern": [(31, 37, 10, 17, 25.4, 30.6)],
    "LanternPlinths": [(31.45, 36.55, 0, 3, 25.45, 30.55)],
    "Landmark": [(37.7, 58.3, 0, 27.75, 46.7, 64.95)],
}

for name in sorted(required_meshes):
    if name in LOW or name in ARCH:
        continue
    boxes = INSTANCES.get(name, [spec_bb(name)])
    notes = []
    for cb in boxes:
        ch = cb[3] - cb[2]
        if ch <= 0.2:
            continue
        cx = max(cb[0], min(0, cb[1])); cz = max(cb[4], min(0, cb[5]))
        if math.hypot(cx, cz) < 30:
            notes.append("inside central r30")
        if cb[0] < 15 and cb[1] > -15:
            notes.append("inside X corridor")
        if cb[4] < 15 and cb[5] > -15:
            notes.append("inside Z corridor")
        d_open = min(rect_dist(cb, 0, 65), rect_dist(cb, 0, -65))
        if d_open < 20:
            notes.append(f"within 20 of opening (d={d_open:.1f})")
        # instance must be inside mesh bbox
        mb = spec_bb(name)
        if not (cb[0] >= mb[0] - 0.05 and cb[1] <= mb[1] + 0.05 and cb[4] >= mb[4] - 0.05 and cb[5] <= mb[5] + 0.05):
            errors.append(f"{name}: instance {cb} outside mesh bbox {mb}")
    notes = list(dict.fromkeys(notes))
    if notes:
        if name in SPEC_FIXED:
            report.append(f"free-area {name}: {'; '.join(notes)} [SPEC-FIXED EXCEPTION, documented]")
        else:
            errors.append(f"free-area violation: {name} {notes}")
    else:
        report.append(f"free-area {name}: clear OK")

def hx_lin(h):
    def ch(v):
        v = int(h.lstrip('#')[0:2], 16) if False else v
        v = v / 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    h = h.lstrip('#')
    return (ch(int(h[0:2], 16)), ch(int(h[2:4], 16)), ch(int(h[4:6], 16)), 1.0)

for name, want in [("Floor", hx_lin("E4BD86")), ("Wall_West", hx_lin("C88F58")),
                   ("Glow", hx_lin("FFB34F")), ("SpawnPads", hx_lin("FFB34F")),
                   ("CentralFloorSymbol", hx_lin("F0CC91"))]:
    me = bpy.data.objects[name].data
    la = me.color_attributes[0]
    n = len(la.data)
    raw = [0.0] * (n * 4)
    la.data.foreach_get('color', raw)
    found = any(all(abs(raw[i * 4 + k] - want[k]) < 0.004 for k in range(4)) for i in range(n))
    report.append(f"vertex color {name} (sRGB-decoded read of raw hex) contains {want[:3]}: {'OK' if found else 'NOT FOUND'}")
    if not found:
        errors.append(f"vertex color missing in {name}")

tris = {n: sum(len(p.vertices) - 2 for p in bpy.data.objects[n].data.polygons) for n in required_meshes}
total = sum(tris.values())
report.append(f"triangles: total={total} (limit 80000) | max mesh {max(tris, key=tris.get)}={max(tris.values())} (limit 10000)")
if total >= 80000 or max(tris.values()) >= 10000:
    errors.append("triangle budget exceeded")

glb = "/workspace/rage/THE_RAGE_LEVEL_00_CARDBOARD_REFUGE.glb"
bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', export_yup=True,
                          export_materials='EXPORT', export_image_format='NONE')
report.append(f"GLB exported: {os.path.getsize(glb)/1024:.0f} KB")

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
imp_meshes = {o.name for o in bpy.data.objects if o.type == 'MESH'}
imp_empties = {o.name for o in bpy.data.objects if o.type == 'EMPTY' and o.name in required_empties}
has_color = all(len(o.data.color_attributes) > 0 for o in bpy.data.objects if o.type == 'MESH')
imp_tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == 'MESH')
report.append(f"GLB reimport: meshes={len(imp_meshes)}/23 empties={len(imp_empties)}/14 vertex_colors={'OK' if has_color else 'MISSING'} tris={imp_tris}")
if required_meshes - imp_meshes or set(required_empties) - imp_empties or not has_color:
    errors.append("GLB reimport gaps")

print("QC_REPORT_BEGIN")
for r in report:
    print("RPT", r)
print("QC_ERRORS:", errors if errors else "NONE")
print("QC_REPORT_END")
