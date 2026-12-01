"""Bake the painted conveyor pieces (0.30.5, Daniele 2026-12-01: conveyor = "Bake curve pieces").

Run in BACKGROUND Blender only (never the owner's live session):
  blender -b --factory-startup --python tools/kit3/bake_conveyor.py -- "<Models/2.0 dir>" <out dir = assets/kit3conv>

Source (never changed): Models/2.0/export-relays-r1/OOZE3_ConveyorBelt_r1_1k.glb, the painted r1 belt: a 12.776 m core
(top / bottom / two side strips of 26 slices of 0.4914 m, one UV strip each) + two 0.12 m end bars + 7 lit chevrons
(VAT_Neon_conveyor, 24 flat tris each).

Piece set and joints = the 4.1 conveyor kit (Models/2.0/conveyors-4.1/conveyors_4_1.json):
  Conveyor_L<L>      straight, L = 2 4 6 8 10 12 14 16 20 m (port to port); origin = start port, belt along +X;
                     core + an end bar at each port (the bar sits inside the length, as on the r1 belt).
  Conveyor_<Curve>   Curve_30 / 60 (r 7.64), Curve_45 / 90 (r 5.09), Curve_W45 / W90 (r 10.19): the 4.1 frame
                     (origin = start port, starts along +X, pivot (0, r) Blender, end port as in the json), the painted core
                     bent round the pivot, no end bars and no end caps (the straights' bars mark the joints).
  Conveyor_Chevron   one painted lit chevron (pointing +X, centred) for the game's running chevrons (MultiMesh).
One look for relay and plain belts (the 4.1 kit had two); the game tints the running chevrons with the flow / relay colour.
Width 3.9 m core / 4.0 m bars = the r1 belt the game already shows on straights (the 4.1 kit was 2.8 m).

Each slice keeps its own painted UVs (slice k uses interior source slice 1 + k mod 24); slices are fitted to a whole number per piece
(stretch <= 1/2 slice). Images are NOT stored: tools/kit3/conveyor_uris.py points the GLBs at assets/kit3/tex (shared).
"""
import bpy, bmesh, sys, os, math, json
from mathutils import Vector

argv = sys.argv[sys.argv.index('--') + 1:]
src_root = argv[0]
out = argv[1] if len(argv) > 1 else 'assets/kit3conv'
os.makedirs(out, exist_ok=True)
SRC = os.path.join(src_root, 'export-relays-r1', 'OOZE3_ConveyorBelt_r1_1k.glb')
KIT41 = os.path.join(src_root, 'conveyors-4.1', 'conveyors_4_1.json')

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
body = next(o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith('RBCONV'))
neon = next(o for o in bpy.data.objects if o.type == 'MESH' and 'neon' in o.name)
body_mat, neon_mat = body.data.materials[0], neon.data.materials[0]

X0, X1 = -6.388, 6.388          # core ends
NS = 26
SL = (X1 - X0) / NS             # 0.4914 m
BAR = 0.12                      # bar length along the belt (x 6.328..6.448)


def faces_of(o):
    me = o.data
    uv = me.uv_layers.active.data
    res = []
    for p in me.polygons:
        res.append(([Vector(me.vertices[i].co) for i in p.vertices], [tuple(uv[li].uv) for li in p.loop_indices]))
    return res


src = faces_of(body)
core_slices = {q: [] for q in range(NS)}
caps, bar_lo, bar_hi = [], [], []
for vs, uvs in src:
    xs = [v.x for v in vs]
    cx = sum(xs) / len(xs)
    if max(xs) - min(xs) < 1e-4 and abs(abs(cx) - 6.388) < 1e-3 and min(abs(v.y) for v in vs) < 1.96 and max(abs(v.y) for v in vs) <= 1.951:
        caps.append((vs, uvs))                       # core end caps (x = +-6.388)
    elif cx < X0 + 0.07:
        bar_lo.append((vs, uvs))
    elif cx > X1 - 0.07:
        bar_hi.append((vs, uvs))
    else:
        q = min(NS - 1, max(0, int((cx - X0) / SL)))
        core_slices[q].append((vs, uvs))
assert all(len(v) == 8 for v in core_slices.values()), {k: len(v) for k, v in core_slices.items()}
assert len(bar_lo) == 12 and len(bar_hi) == 12 and len(caps) == 4, (len(bar_lo), len(bar_hi), len(caps))


def build(name, length, path, bars):
    """path(s, y, z) -> Vector (Blender); s along the belt 0..length from the start port."""
    c0, c1 = (BAR / 2, length - BAR / 2) if bars else (0.0, length)
    n = max(1, round((c1 - c0) / SL))
    ds = (c1 - c0) / n
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new('UVMap')
    mats = []

    def add(vs, uvs, mat_i, xmap):
        verts = [bm.verts.new(path(xmap(v.x), v.y, v.z)) for v in vs]
        f = bm.faces.new(verts)
        f.material_index = mat_i
        for lp, uv in zip(f.loops, uvs):
            lp[uvl].uv = uv
        return f

    for k in range(n):
        q = 1 + k % (NS - 2)               # the interior slices only: slices 0 and 25 reach the orange border rows (under the bars)
        sx0 = X0 + q * SL
        for vs, uvs in core_slices[q]:
            add(vs, uvs, 0, lambda x, k=k, sx0=sx0: c0 + k * ds + (x - sx0) * ds / SL)
    if bars:
        for vs, uvs in caps:                          # caps under the bars (straights only)
            add(vs, uvs, 0, lambda x: c0 if x < 0 else c1)
        for vs, uvs in bar_lo:
            add(vs, uvs, 0, lambda x: x - (X0 - 0.06))          # bar x 6.328..6.448 -> s 0..0.12
        for vs, uvs in bar_hi:
            add(vs, uvs, 0, lambda x: length - (X1 + 0.06 - x))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(body_mat)
    for p in me.polygons:
        p.use_smooth = False
    ob = bpy.data.objects.new(name, me)
    return ob, n, ds


def export(ob, name):
    for o in list(bpy.context.scene.objects):
        bpy.context.scene.collection.objects.unlink(o) if o.name in bpy.context.scene.collection.objects else None
    for c in list(bpy.context.scene.collection.children):
        bpy.context.scene.collection.children.unlink(c)
    bpy.context.scene.collection.objects.link(ob)
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + '.glb'), export_format='GLB', use_selection=True,
                              export_apply=True, export_yup=True, export_normals=True, export_tangents=False,
                              export_materials='EXPORT', export_image_format='AUTO')
    bpy.context.scene.collection.objects.unlink(ob)


report = {"source": "Models/2.0/export-relays-r1/OOZE3_ConveyorBelt_r1_1k.glb", "slice_m": SL, "pieces": {}}
kit = json.load(open(KIT41))['pieces']

for L in [2, 4, 6, 8, 10, 12, 14, 16, 20]:
    nm = 'Conveyor_L%d' % L
    ob, n, ds = build(nm, float(L), lambda s, y, z: Vector((s, y, z)), True)
    export(ob, nm)
    report["pieces"][nm] = {"length_m": L, "slices": n, "slice_m": round(ds, 4), "ports": [[0, 0, 0], [L, 0, 0]],
                            "tris": sum(len(p.vertices) - 2 for p in ob.data.polygons)}

for cv in ['Curve_30', 'Curve_45', 'Curve_60', 'Curve_90', 'Curve_W45', 'Curve_W90']:
    k41 = kit[cv + '_Conveyor_Belt_v4']
    r, deg = float(k41['radius']), float(k41['deg'])
    L = r * math.radians(deg)

    def bend(s, y, z, r=r):
        a = s / r
        return Vector(((r - y) * math.sin(a), r - (r - y) * math.cos(a), z))

    nm = 'Conveyor_' + cv
    ob, n, ds = build(nm, L, bend, False)
    end = bend(L, 0.0, 0.0)
    want = k41['ports'][1]['edge_centre']
    err = math.hypot(end.x - want[0], end.y - want[1])
    assert err < 0.01, (cv, end, want)
    export(ob, nm)
    report["pieces"][nm] = {"radius": r, "deg": deg, "arc_m": round(L, 4), "slices": n, "slice_m": round(ds, 4),
                            "pivot_blender": [0.0, r], "end_port": [round(end.x, 4), round(end.y, 4), 0.0],
                            "end_port_4_1": want, "port_err_m": round(err, 5),
                            "tris": sum(len(p.vertices) - 2 for p in ob.data.polygons)}

# one lit chevron (the first of the seven), centred, pointing +X, lifted onto the belt
nf = faces_of(neon)
first = [f for f in nf if sum(v.x for v in f[0]) / len(f[0]) < -4.0]
xs = [v.x for f in first for v in f[0]]
cx = (min(xs) + max(xs)) / 2
bm = bmesh.new()
for vs, uvs in first:
    bm.faces.new([bm.verts.new(Vector((v.x - cx, v.y, v.z))) for v in vs])
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
me = bpy.data.meshes.new('Conveyor_Chevron')
bm.to_mesh(me)
bm.free()
me.materials.append(neon_mat)
ob = bpy.data.objects.new('Conveyor_Chevron', me)
export(ob, 'Conveyor_Chevron')
report["pieces"]["Conveyor_Chevron"] = {"tris": len(me.polygons), "length_m": round(max(xs) - min(xs), 3),
                                        "width_m": round(max(v.y for f in first for v in f[0]) - min(v.y for f in first for v in f[0]), 3)}
json.dump(report, open(os.path.join(out, 'CONVEYOR_BAKE.json'), 'w'), indent=1)
print('BAKE_DONE', json.dumps(report))
