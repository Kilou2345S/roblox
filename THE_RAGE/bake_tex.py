import bpy, os, math

bpy.ops.wm.open_mainfile(filepath="/workspace/rage/THE_RAGE_MONSTER.blend")
body = bpy.data.objects["RageMonsterMesh"]

bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
bpy.ops.object.mode_set(mode='OBJECT')

img = bpy.data.images.new("RageBaseColor", 1024, 1024)
for slot in body.material_slots:
    node = slot.material.node_tree.nodes.new('ShaderNodeTexImage')
    node.image = img
    node.name = "BAKE_TARGET"
    slot.material.node_tree.nodes.active = node

scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 16
scene.cycles.bake_type = 'DIFFUSE'
scene.render.bake.use_pass_direct = False
scene.render.bake.use_pass_indirect = False
scene.render.bake.use_pass_color = True

bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, use_clear=True)
out = "/workspace/rage/textures"
os.makedirs(out, exist_ok=True)
img.filepath_raw = os.path.join(out, "RageBaseColor.png")
img.file_format = 'PNG'
img.save()
print("BAKE_OK", img.size[0], img.size[1])

bpy.ops.wm.save_as_mainfile(filepath="/workspace/rage/THE_RAGE_MONSTER.blend")
print("SAVED")
