"""Reopens every template cold and prints what is inside; renders the drained-lake guide from the board .blend."""
import bpy, sys, glob, os
from mathutils import Vector
T = sys.argv[sys.argv.index('--') + 1]
for f in sorted(glob.glob(T + '/*.glb')):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f)
    ms = [o for o in bpy.data.objects if o.type == 'MESH']; bpy.context.view_layer.update()
    w = [o.matrix_world @ Vector(c) for o in ms for c in o.bound_box]
    print('OPEN', os.path.basename(f), len(ms), 'meshes', sum(len(o.data.loop_triangles) or len(o.data.polygons) for o in ms), 'tris, images', len([i for i in bpy.data.images if i.size[0]]), 'size', [round(max(p[a] for p in w) - min(p[a] for p in w), 2) for a in (0, 2, 1)])
bpy.ops.wm.open_mainfile(filepath=T + '/T1-board-Y06-with-game-camera.blend')
s = bpy.context.scene; o = next(o for o in bpy.data.objects if o.name.startswith('LAKE_')); o.location.z = -14.0 + 8.6
s.render.resolution_x, s.render.resolution_y = 2532, 1170; s.render.filepath = T + '/../sources/Y06-lake-drained-low-shape-guide-2532x1170.png'; bpy.ops.render.render(write_still=True); print('OPEN .blend camera', s.camera.name)
