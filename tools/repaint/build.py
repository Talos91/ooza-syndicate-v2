"""REPAINT PREP: new UV layout (one atlas per structure) + stand-in paint, in a background Blender. The model stays: same triangles, normals, parts.
  blender -b --factory-startup --python tools/repaint/build.py -- <game root> <out dir> <model> [size=512] [samples=48] [--uv-only]
Writes <out>/<model>_uv.npz (new UV per triangle corner, in glb.py order), <model>_paint.png, <model>_layout.png data for the templates."""
import bpy, bmesh, sys, os, math, numpy as np
argv = sys.argv[sys.argv.index("--") + 1:]
sys.path.insert(0, os.path.join(argv[0], "tools", "repaint"))
import glb, vis
ROOT, OUT, NAME = argv[:3]; SIZE = int(argv[3]) if len(argv) > 3 and argv[3].isdigit() else 512
SPP = int(argv[4]) if len(argv) > 4 and argv[4].isdigit() else 48
UNIT = NAME in ("vex", "null", "bloom", "ember", "solar")
src = f"{ROOT}/assets/units/{NAME}.glb" if UNIT else f"{ROOT}/assets/kit3/{NAME}.glb"
prims = glb.load(src); paint = [g for g in prims if glb.painted(g, UNIT)]
os.makedirs(OUT, exist_ok=True)
bl = lambda a: np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1)          # glTF -> Blender axes

# ---- one mesh of every painted triangle, welded per node so shells stay whole
T = np.concatenate([g['pos'][g['idx']] for g in paint]); NN = np.concatenate([g['nrm'][g['idx']] for g in paint])
OLD = np.concatenate([(g['uv'] if g['uv'] is not None else np.zeros((len(g['pos']), 2)))[g['idx']] for g in paint])
part = np.concatenate([[k] * len(g['idx']) for k, g in enumerate(paint)]); turn = np.array([glb.turns(g) for g in paint])[part]
kind = np.array([glb.kind(g) for g in paint])[part]
nid = {n: i for i, n in enumerate(dict.fromkeys(g['node'] for g in paint))}; node = np.array([nid[g['node']] for g in paint])[part]
key = np.concatenate([np.round(T.reshape(-1, 3), 4), np.repeat(node, 3)[:, None]], 1)
uq, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); F = inv.reshape(-1, 3)
ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])
fid = np.where(ok)[0]
me = bpy.data.meshes.new(NAME); me.from_pydata(bl(T.reshape(-1, 3)[first]).tolist(), [], F[fid].tolist())
assert len(me.polygons) == len(fid)
me.polygons.foreach_set("use_smooth", np.ones(len(fid), bool)); 
uo = me.uv_layers.new(name="old"); un = me.uv_layers.new(name="new")
o = OLD[fid].reshape(-1, 2).copy(); o[:, 1] = 1 - o[:, 1]; uo.data.foreach_set("uv", o.ravel().astype('f4'))
me.normals_split_custom_set(bl(NN[fid].reshape(-1, 3)).tolist())
sc = bpy.context.scene
for ob in list(sc.objects): bpy.data.objects.remove(ob)
ob = bpy.data.objects.new(NAME, me); sc.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; ob.select_set(True)

# ---- which faces the player can see (turning parts: from every side)
vfile = f"{OUT}/{NAME}_seen.npy"
if os.path.exists(vfile): seen = np.load(vfile)
else: seen = vis.seen(prims, paint, UNIT); np.save(vfile, seen)
print("SEEN", NAME, "%.0f %% of triangles, %.0f %% of area" % (seen.mean() * 100, 100 * (vis.area(T) * seen).sum() / vis.area(T).sum()))

# ---- new layout: seen faces first, hidden faces at a quarter of the size
cache = f"{OUT}/{NAME}_uv.npz"
if UNIT:
    un.data.foreach_set("uv", o.ravel().astype('f4'))
elif os.path.exists(cache) and "--uv-only" not in argv:
    c = np.load(cache)['uv'][fid].copy(); c[..., 1] = 1 - c[..., 1]; un.data.foreach_set("uv", c.ravel().astype('f4'))
else:
    me.uv_layers.active = un; sf = seen[fid]
    def pick(m):
        me.polygons.foreach_set("select", m); me.edges.foreach_set("select", np.zeros(len(me.edges), bool)); me.vertices.foreach_set("select", np.zeros(len(me.vertices), bool))
        me.update()
    def ops(m, f):
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.select_all(action='DESELECT')
        bm = bmesh.from_edit_mesh(me); bm.faces.ensure_lookup_table()
        for i in np.where(m)[0]: bm.faces[i].select_set(True)
        bmesh.update_edit_mesh(me); f(); bpy.ops.object.mode_set(mode='OBJECT')
    for m in (sf, ~sf):
        if m.any(): ops(m, lambda: (bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, correct_aspect=False, scale_to_bounds=False)))
    ops(np.ones(len(fid), bool), lambda: (bpy.ops.uv.select_all(action='SELECT'), bpy.ops.uv.average_islands_scale()))
    un = me.uv_layers["new"]; u = np.empty(len(me.loops) * 2, 'f4'); un.data.foreach_get("uv", u); u = u.reshape(-1, 3, 2); u[~sf] *= .25; un.data.foreach_set("uv", u.ravel())
    ops(np.ones(len(fid), bool), lambda: (bpy.ops.uv.select_all(action='SELECT'), bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=1.6 / SIZE, shape_method='CONCAVE')))
un = me.uv_layers["new"]; u = np.empty(len(me.loops) * 2, 'f4'); un.data.foreach_get("uv", u); u = u.reshape(-1, 3, 2)
new = np.zeros((len(T), 3, 2)); new[fid] = u; new[..., 1] = 1 - new[..., 1]                 # back to glTF v
np.savez_compressed(f"{OUT}/{NAME}_uv.npz", uv=new, seen=seen, turn=turn, part=part)
e1, e2 = new[:, 1] - new[:, 0], new[:, 2] - new[:, 0]; ua = np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]) / 2
print("LAYOUT %s used %.0f %% seen part %.1f texels/m at %d" % (NAME, 100 * ua.sum(), math.sqrt(ua[seen].sum() * SIZE ** 2 / vis.area(T)[seen].sum()), SIZE))
if "--uv-only" in argv: sys.exit()
exec(open(os.path.join(ROOT, "tools", "repaint", "standin.py")).read())
