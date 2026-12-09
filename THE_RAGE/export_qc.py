import bpy, os, math

bpy.ops.wm.open_mainfile(filepath="/workspace/rage/THE_RAGE_MONSTER.blend")
arm = bpy.data.objects["RageArmature"]
body = bpy.data.objects["RageMonsterMesh"]

OUT = "/workspace/rage"
ANIMDIR = os.path.join(OUT, "animations")
os.makedirs(ANIMDIR, exist_ok=True)

def select_main():
    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = arm

# ---------- MAIN FBX (no animation) ----------
select_main()
bpy.ops.export_scene.fbx(
    filepath=os.path.join(OUT, "THE_RAGE_MONSTER.fbx"),
    use_selection=True,
    bake_anim=False,
    add_leaf_bones=False,
    mesh_smooth_type='FACE',
)
print("MAIN_FBX_OK")

# ---------- ANIMATION FBX ----------
bpy.ops.object.mode_set(mode='OBJECT')
select_main()
names = sorted(a.name for a in bpy.data.actions if a.name != "IdleRage" or True)
for name in names:
    act = bpy.data.actions[name]
    arm.animation_data.action = act
    bpy.context.scene.frame_start, bpy.context.scene.frame_end = (
        int(act.frame_range[0]), int(act.frame_range[1]))
    fpath = os.path.join(ANIMDIR, f"THE_RAGE_{name}.fbx")
    bpy.ops.export_scene.fbx(
        filepath=fpath,
        use_selection=True,
        bake_anim=True,
        bake_anim_use_nla_strips=False,
        bake_anim_use_all_actions=False,
        add_leaf_bones=False,
        mesh_smooth_type='FACE',
    )
print("ANIM_FBX_OK", len(names))

# ---------- TEXTURE BAKE (base color) ----------
try:
    body = bpy.data.objects["RageMonsterMesh"]
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode='OBJECT')
    img = bpy.data.images.new("RageBaseColor", 1024, 1024)
    for i, slot in enumerate(body.material_slots):
        node = slot.material.node_tree.nodes.new('ShaderNodeTexImage')
        node.image = img
        node.name = "BAKE_TARGET"
        node.select = True
        slot.material.node_tree.nodes.active = node
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 16
    scene.render.bake.use_pass_direct = False
    scene.render.bake.use_pass_indirect = False
    scene.render.bake.use_pass_color = True
    scene.cycles.bake_type = 'DIFFUSE'
    bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'})
    img.filepath_raw = os.path.join(OUT, "textures", "RageBaseColor.png")
    os.makedirs(os.path.dirname(img.filepath_raw), exist_ok=True)
    img.file_format = 'PNG'
    img.save()
    print("BAKE_OK")
except Exception as e:
    print("BAKE_SKIPPED", e)

# ---------- QC RENDERS ----------
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 24
scene.cycles.use_denoising = False
scene.render.resolution_x = 512
scene.render.resolution_y = 512
scene.render.image_settings.file_format = 'PNG'
scene.world = bpy.data.worlds.new("QCWorld") if scene.world is None else scene.world
scene.world.use_nodes = True
bg = scene.world.node_tree.nodes.get("Background")
if bg:
    bg.inputs[0].default_value = (0.25, 0.25, 0.28, 1)
    bg.inputs[1].default_value = 1.0

sun_data = bpy.data.lights.new("Sun", 'SUN')
sun_data.energy = 3.0
sun = bpy.data.objects.new("Sun", sun_data)
scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(50), 0, math.radians(30))

cam_data = bpy.data.cameras.new("QCCam")
cam = bpy.data.objects.new("QCCam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam

views = {"front": (0, -6.5, 1.25, 0), "side": (6.5, 0, 1.25, 90), "back": (0, 6.5, 1.25, 180),
         "iso": (-4.2, -4.2, 2.4, -45)}
os.makedirs(os.path.join(OUT, "qc"), exist_ok=True)
arm.animation_data.action = bpy.data.actions["IdleRage"]
scene.frame_set(1)
for vname, (cx, cy, cz, rz) in views.items():
    cam.location = (cx, cy, cz)
    cam.rotation_euler = (math.radians(80), 0, math.radians(rz))
    scene.render.filepath = os.path.join(OUT, "qc", f"qc_{vname}.png")
    bpy.ops.render.render(write_still=True)
print("RENDERS_OK")

# ---------- RE-IMPORT TEST ----------
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=os.path.join(OUT, "THE_RAGE_MONSTER.fbx"))
meshes = [o for o in bpy.data.objects if o.type == 'MESH']
armas = [o for o in bpy.data.objects if o.type == 'ARMATURE']
n_bones = len(armas[0].data.bones) if armas else 0
n_mats = sum(len(m.data.materials) for m in meshes)
vtotal = sum(len(m.data.vertices) for m in meshes)
print(f"REIMPORT_OK meshes={len(meshes)} armatures={len(armas)} bones={n_bones} mats={n_mats} verts={vtotal}")
bb = meshes[0].bound_box if meshes else None
print("DONE")
