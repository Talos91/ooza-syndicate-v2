"""blender -b -P uv_ao.py -- <work dir> <size>: lays the seen triangles of parts.npz out on one square and bakes how open each spot is. -> work/uv.npz, work/ao.png"""
import bpy, bmesh, sys, numpy as np, math
W, S = sys.argv[sys.argv.index('--') + 1:][:2]; S = int(S); d = np.load(f'{W}/parts.npz', allow_pickle=True); T, own, see, ctx, cown = (d[k] for k in ('T', 'own', 'see', 'ctx', 'cown'))
bpy.ops.wm.read_factory_settings(use_empty=True); n = own.max() + 1; g = int(math.ceil(n ** .5)); off = np.array([[(i % g) * 30., (i // g) * 30., 0] for i in range(n)])
yup = lambda P: np.stack([P[..., 0], -P[..., 2], P[..., 1]], -1)
def mesh(name, P):
    v, inv = np.unique(np.round(P.reshape(-1, 3), 4), axis=0, return_inverse=True); F = inv.reshape(-1, 3); m = bpy.data.meshes.new(name); m.vertices.add(len(v)); m.vertices.foreach_set('co', v.ravel()); m.loops.add(len(F) * 3); m.loops.foreach_set('vertex_index', F.ravel()); m.polygons.add(len(F)); m.polygons.foreach_set('loop_start', np.arange(len(F)) * 3); m.update(calc_edges=True); o = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(o); return o
k = np.where(see)[0]; o = mesh('seen', yup(T[k]) + off[own[k]][:, None]); assert len(o.data.polygons) == len(k); hid = mesh('rest', np.concatenate([yup(T[~see]) + off[own[~see]][:, None], yup(ctx) + off[cown][:, None] if len(ctx) else np.zeros((0, 3, 3))]))
bpy.context.view_layer.objects.active = o; o.select_set(True); o.data.uv_layers.new(name='uv'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=0, area_weight=.5, scale_to_bounds=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=2.5 / S, shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
uv = np.zeros(len(k) * 6, 'f4'); o.data.uv_layers[0].data.foreach_get('uv', uv); np.savez(f'{W}/uv.npz', uv=uv.reshape(-1, 3, 2), tri=k)
im = bpy.data.images.new('ao', S, S, float_buffer=True); m = bpy.data.materials.new('m'); m.use_nodes = True; t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = im; m.node_tree.nodes.active = t; o.data.materials.append(m)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 48; sc.cycles.device = 'CPU'; w = bpy.data.worlds.new('w'); sc.world = w; w.light_settings.distance = 1.4; hid.select_set(False)
bpy.ops.object.bake(type='AO', margin=4); a = np.zeros(S * S * 4, 'f4'); im.pixels.foreach_get(a); np.save(f'{W}/ao.npy', a.reshape(S, S, 4)[::-1, :, 0]); print('UV_AO done, used', len(k), 'triangles')
