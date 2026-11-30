# kit3 copy of Models/2.0/export-r8/check_glb_r8.py: re-import check of the assets/kit3 GLBs (512 px external textures)
# usage: blender -b --factory-startup --python tools/kit3/check_kit3.py -- assets/kit3 "<Models/2.0>" <out.json>
# Re-import check of the export r1 GLBs (fresh Blender): tris vs the export JSON, pivot nodes present, floating parts
# (a mesh is floating when its BVH overlaps no other mesh and its nearest vertex to any other mesh is > 2 cm),
# touching / overlapping pairs counted (structures are built from intersecting parts, so overlaps are information only).
#  blender -b --factory-startup --python check_glb.py -- <dir>
import bpy, sys, os, json, glob
from mathutils.bvhtree import BVHTree
D = sys.argv[sys.argv.index("--") + 1]; SRC = sys.argv[sys.argv.index("--") + 2]; OUT = sys.argv[sys.argv.index("--") + 3]; out = {}
for g in sorted(glob.glob(os.path.join(D, "*.glb"))):
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    for m in list(bpy.data.meshes): bpy.data.meshes.remove(m)
    bpy.ops.import_scene.gltf(filepath=g); bpy.context.view_layer.update()
    rep = json.load(open(glob.glob(os.path.join(SRC, "export-*", "OOZE3_%s_r?_1k.json" % os.path.basename(g)[:-4]))[0]))
    ms = [o for o in bpy.data.objects if o.type == "MESH"]
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in ms)
    dg = bpy.context.evaluated_depsgraph_get()
    bv = {o.name: BVHTree.FromObject(o, dg, deform=False) for o in ms}
    # world-space BVHs
    from mathutils import Matrix
    wv = {}
    for o in ms:
        me = o.data; vs = [o.matrix_world @ v.co for v in me.vertices]
        wv[o.name] = (BVHTree.FromPolygons(vs, [p.vertices[:] for p in me.polygons]), vs)
    floating = []; overl = 0
    for a in ms:
        ta, va = wv[a.name]; hit = False
        for b in ms:
            if a is b: continue
            tb, vb = wv[b.name]
            if ta.overlap(tb): hit = True; overl += 1; break
        if not hit:
            near = min((wv[b.name][0].find_nearest(v)[3] or 9e9) for b in ms if b is not a for v in va[::max(1, len(va) // 200)]) if len(ms) > 1 else 0
            if near > 0.02: floating.append((a.name, round(near, 3)))
    roots = [o.name for o in bpy.data.objects if o.parent is None]
    pv = [n["name"].split(".")[0] for n in rep["pivot_nodes"]]
    got = [o.name.split(".")[0] for o in bpy.data.objects if o.type == "EMPTY"]
    out[os.path.basename(g)] = {"tris": tris, "json_tris": rep["tris"], "meshes": len(ms), "roots": roots, "pivots_missing": [p for p in pv if p not in got], "floating": floating}
    print("CHK", os.path.basename(g), out[os.path.basename(g)])
json.dump(out, open(OUT, "w"), indent=1)
