import bpy, os

bpy.ops.wm.open_mainfile(filepath="/workspace/rage/THE_RAGE_MONSTER.blend")
arm = bpy.data.objects["RageArmature"]
body = bpy.data.objects["RageMonsterMesh"]
ANIMDIR = "/workspace/rage/animations"

bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True)
body.select_set(True)
bpy.context.view_layer.objects.active = arm

names = sorted(a.name for a in bpy.data.actions)
for name in names:
    arm.animation_data.action = bpy.data.actions[name]
    bpy.context.scene.frame_start = int(bpy.data.actions[name].frame_range[0])
    bpy.context.scene.frame_end = int(bpy.data.actions[name].frame_range[1])
    bpy.ops.export_scene.fbx(
        filepath=os.path.join(ANIMDIR, f"THE_RAGE_{name}.fbx"),
        use_selection=True, bake_anim=True,
        bake_anim_use_nla_strips=False, bake_anim_use_all_actions=False,
        add_leaf_bones=False, mesh_smooth_type='FACE',
    )
print("ANIM_REEXPORT_OK", len(names))
