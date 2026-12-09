import bpy, math

bpy.ops.wm.open_mainfile(filepath="/workspace/rage/THE_RAGE_LEVEL_00_CARDBOARD_REFUGE.blend")
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 32
scene.cycles.use_denoising = False
scene.render.resolution_x = 960
scene.render.resolution_y = 720

scene.world = bpy.data.worlds.get("QCWorld") or bpy.data.worlds.new("QCWorld")
scene.world.use_nodes = True
bg = scene.world.node_tree.nodes.get("Background")
if bg:
    bg.inputs[0].default_value = (0.05, 0.05, 0.07, 1)
    bg.inputs[1].default_value = 1.0

sd = bpy.data.lights.new("Sun", 'SUN')
sd.energy = 3.5
sd.angle = 0.3
sun = bpy.data.objects.new("Sun", sd)
scene.collection.objects.link(sun)
sun.rotation_euler = (math.radians(55), 0, math.radians(35))

cd = bpy.data.cameras.new("QCCam")
cam = bpy.data.objects.new("QCCam", cd)
scene.collection.objects.link(cam)
scene.camera = cam

import os
os.makedirs("/workspace/rage/qc_l00", exist_ok=True)

# iso: from spec (+75, 55, -75) -> blender (75, 75, 55), look at (0,0,8)
cam.location = (75, 75, 55)
d = cam.location - __import__('mathutils').Vector((0, 0, 8))
cam.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
scene.render.filepath = "/workspace/rage/qc_l00/iso.png"
bpy.ops.render.render(write_still=True)

# top ortho
cd.type = 'ORTHO'
cd.ortho_scale = 190
cam.location = (0, 0, 130)
cam.rotation_euler = (0, 0, 0)
scene.render.filepath = "/workspace/rage/qc_l00/top.png"
bpy.ops.render.render(write_still=True)
cd.type = 'PERSP'

# ground-level player view: spec (0, 4.5, -45) looking north (+spec z = -blender y)
cam.location = (0, 45, 4.5)
cam.rotation_euler = (math.radians(85), 0, math.radians(180))
scene.render.filepath = "/workspace/rage/qc_l00/ground.png"
bpy.ops.render.render(write_still=True)

# north view toward exit
cam.location = (0, -45, 5)
cam.rotation_euler = (math.radians(85), 0, 0)
scene.render.filepath = "/workspace/rage/qc_l00/ground_north.png"
bpy.ops.render.render(write_still=True)
print("L00_RENDERS_OK")
