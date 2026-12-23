"""Workbench views of the rock kit: 4 turns per piece from the game's 45 degree pitch. blender -b --python rock_views.py -- <rock-kit.glb> <out.png>"""
import bpy, sys, math
from mathutils import Vector
f, out = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); ms = sorted([o for o in bpy.data.objects if o.type == 'MESH'], key=lambda o: o.name)
x = 0
for i, o in enumerate(ms):
    w = 34 if i == 0 else 19
    for k in range(4):
        c = o.copy(); bpy.context.scene.collection.objects.link(c); c.rotation_mode = 'XYZ'; c.rotation_euler = (o.matrix_world.to_euler().x, 0, k * math.pi / 2); c.location = (x + w / 2, -k * 40, 0)
    x += w; bpy.data.objects.remove(o)
s = bpy.context.scene; cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; cd.ortho_scale = x + 6; c = bpy.data.objects.new('c', cd); s.collection.objects.link(c); c.rotation_euler = (math.radians(50), 0, 0); c.location = Vector((x / 2, -60, 10)) + Vector((0, -math.sin(math.radians(50)), math.cos(math.radians(50)))) * 200; cd.clip_end = 900
s.camera = c; s.render.engine = 'BLENDER_WORKBENCH'; s.render.resolution_x = 1800; s.render.resolution_y = 1800; s.display.shading.light = 'STUDIO'; s.display.shading.show_cavity = True; s.render.filepath = out; bpy.ops.render.render(write_still=True)
