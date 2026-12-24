# STAND-IN PAINT (run inside build.py): the locked style read as rules, baked into the new layout. Placeholder for Astra's paint, not art.
# Structures: worn steel, small brass, soft key from the upper left, warm edge light; reflections baked for the play camera (they never turn).
# Units: form light from above only (true for every heading); alpha = goo mask; highlight and dark edge come from the shader.
from mathutils import Vector
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = SPP; sc.cycles.use_denoising = False
sc.render.threads_mode = 'FIXED'; sc.render.threads = 8
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'
img = bpy.data.images.new("paint", SIZE, SIZE, alpha=False, float_buffer=True); img.colorspace_settings.name = 'Non-Color'
MATS = {}

def nodes(m):
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); out = nt.nodes.new('ShaderNodeOutputMaterial'); return nt, out

def target(nt):
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = img; t.select = True; nt.nodes.active = t

def edge(nt, r):
    """0..1 where a corner is near (worn bright edge)"""
    b = nt.nodes.new('ShaderNodeBevel'); b.samples = 8; b.inputs['Radius'].default_value = r; g = nt.nodes.new('ShaderNodeNewGeometry')
    d = nt.nodes.new('ShaderNodeVectorMath'); d.operation = 'DOT_PRODUCT'; nt.links.new(b.outputs[0], d.inputs[0]); nt.links.new(g.outputs['Normal'], d.inputs[1])
    k = nt.nodes.new('ShaderNodeMapRange'); k.inputs['From Min'].default_value = .995; k.inputs['From Max'].default_value = .86; nt.links.new(d.outputs['Value'], k.inputs['Value']); return k.outputs[0]

def metal(name, col, rough, edgecol, edge_k, metallic=.8, streak=.18, radius=.035):
    m = bpy.data.materials.new(name); nt, out = nodes(m); p = nt.nodes.new('ShaderNodeBsdfPrincipled'); p.inputs['Metallic'].default_value = metallic; p.inputs['Roughness'].default_value = rough
    co = nt.nodes.new('ShaderNodeNewGeometry'); mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (.7, 5, 5); mp.inputs['Rotation'].default_value = (0, 0, .5)
    nz = nt.nodes.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 1.6; nz.inputs['Detail'].default_value = 5
    nt.links.new(co.outputs['Position'], mp.inputs[0]); nt.links.new(mp.outputs[0], nz.inputs['Vector'])
    r = nt.nodes.new('ShaderNodeMapRange'); r.inputs['From Min'].default_value = .3; r.inputs['From Max'].default_value = .7; r.inputs['To Min'].default_value = 1 - streak; r.inputs['To Max'].default_value = 1 + streak; nt.links.new(nz.outputs[0], r.inputs['Value'])
    v = nt.nodes.new('ShaderNodeVectorMath'); v.operation = 'SCALE'; v.inputs[0].default_value = col; nt.links.new(r.outputs[0], v.inputs['Scale']); nt.links.new(v.outputs[0], p.inputs['Base Color'])
    ao = nt.nodes.new('ShaderNodeAmbientOcclusion'); ao.samples = 8; ao.inputs['Distance'].default_value = .7
    e = edge(nt, radius); x = nt.nodes.new('ShaderNodeMath'); x.operation = 'MULTIPLY'; nt.links.new(e, x.inputs[0]); nt.links.new(ao.outputs['AO'], x.inputs[1])
    y = nt.nodes.new('ShaderNodeMath'); y.operation = 'MULTIPLY'; y.inputs[1].default_value = edge_k; nt.links.new(x.outputs[0], y.inputs[0])
    p.inputs['Emission Color'].default_value = (*edgecol, 1); nt.links.new(y.outputs[0], p.inputs['Emission Strength'])
    nt.links.new(p.outputs[0], out.inputs[0]); target(nt); return m

def sample(tex, uv):
    im = bpy.data.images.load(tex); w, h = im.size; a = np.empty(w * h * 4, 'f4'); im.pixels.foreach_get(a); a = a.reshape(h, w, 4)
    return a[np.clip((uv[:, 1] * h).astype(int), 0, h - 1), np.clip((uv[:, 0] * w).astype(int), 0, w - 1), :3]

def plain(name, v):
    m = bpy.data.materials.new(name); nt, out = nodes(m); d = nt.nodes.new('ShaderNodeBsdfDiffuse'); d.inputs[0].default_value = (v, v, v, 1); nt.links.new(d.outputs[0], out.inputs[0]); return m

w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True; nt = w.node_tree; bg = next(n for n in nt.nodes if n.type == 'BACKGROUND')
if not UNIT:
    # sky: light from the upper left, dark low right
    tc = nt.nodes.new('ShaderNodeTexCoord'); d = nt.nodes.new('ShaderNodeVectorMath'); d.operation = 'DOT_PRODUCT'; d.inputs[1].default_value = Vector((-.55, -.25, .8)).normalized()
    nt.links.new(tc.outputs['Generated'], d.inputs[0]); rp = nt.nodes.new('ShaderNodeValToRGB'); rp.color_ramp.elements[0].position = .0; rp.color_ramp.elements[0].color = (.05, .055, .07, 1)
    rp.color_ramp.elements[1].position = .95; rp.color_ramp.elements[1].color = (.85, .92, 1.0, 1); e = rp.color_ramp.elements.new(.55); e.color = (.17, .19, .23, 1)
    nt.links.new(d.outputs['Value'], rp.inputs[0]); nt.links.new(rp.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = 1.0
    def area(loc, size, power, col):
        l = bpy.data.lights.new("a", 'AREA'); l.size = size; l.energy = power; l.color = col; a = bpy.data.objects.new("a", l); a.location = loc; a.rotation_euler = (Vector((0, 0, 2.5)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(a)
    area((-9, -7, 14), *((13, 1700) if NAME == "VatT1" else (4, 3600)), (1, .97, .92)); area((9, -8, 3), 3, 420, (1, .72, .42))
    if NAME == "VatT1": area((8, -9, 13), 9, 1700, (.80, .90, 1.0))      # fill: no lid may sink to the deck's brightness
    # what is not painted still shades its neighbours (goo, neon and screen stay the game's)
    rest = [g for g in prims if not glb.painted(g) and not g['mat'].startswith('VAT_Glass')]
    V = np.concatenate([g['pos'][g['idx']].reshape(-1, 3) for g in rest]); r = bpy.data.meshes.new("rest"); r.from_pydata(bl(V).tolist(), [], np.arange(len(V)).reshape(-1, 3).tolist()); r.materials.append(plain("rest", .05)); sc.collection.objects.link(bpy.data.objects.new("rest", r))
    fl = bpy.data.meshes.new("deck"); z = float(T[..., 1].min()) - .01; fl.from_pydata([(-9, -9, z), (9, -9, z), (9, 9, z), (-9, 9, z)], [], [(0, 1, 2, 3)]); fl.materials.append(plain("deck", .05)); sc.collection.objects.link(bpy.data.objects.new("deck", fl))
    # steel / brass / dark, per shell: today's gold stays only on small parts
    par = np.arange(len(uq))
    for a, b in np.concatenate([F[fid][:, :2], F[fid][:, 1:]]):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        while par[b] != b: par[b] = par[par[b]]; b = par[b]
        par[a] = b
    def rt(x):
        while par[x] != x: x = par[x]
        return x
    root = np.array([rt(x) for x in F[fid][:, 0]]); ext = np.zeros(len(fid)); P0 = T[fid]
    for q in np.unique(root): k = root == q; ext[k] = np.ptp(P0[k].reshape(-1, 3), axis=0).max()
    texname = {g['mat']: None for g in paint}
    import json, struct
    b = open(src, 'rb').read(); n = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20 + n]); col = np.zeros((len(fid), 3))
    for g_i, g in enumerate(paint):
        if glb.kind(g) != 'body': continue
        mt = next(m for m in J['materials'] if m['name'] == g['mat']); tx = J['images'][J['textures'][mt['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]['uri']
        k = part[fid] == g_i; col[k] = sample(f"{ROOT}/assets/kit3/{tx}", o.reshape(-1, 3, 2)[k].mean(1))
    mx, mn = col.max(1), col.min(1); sat = (mx - mn) / np.maximum(mx, 1e-3); brass = (sat > .4) & (mx > .25) & (col[:, 0] > col[:, 2] * 1.4) & (ext < .95) & (ext > .12) & ((np.abs(np.cross(P0[:,1]-P0[:,0],P0[:,2]-P0[:,0])[:,2]) < 1.2 * vis.area(P0)) | (ext < .5))
    N = lambda h: tuple(((int(h[i:i + 2], 16) / 255) ** 2.2) for i in (0, 2, 4))
    me.materials.append(metal("steel", N("9aa2ac"), .34, N("f0e2cc"), .34, streak=.3)); me.materials.append(metal("brass", N("c99646"), .30, N("ffe0a0"), .35)); me.materials.append(metal("dark", N("4a4d53"), .30, N("b9bcc2"), .35))
    for q in (("lid", N("a4aab2"), .42, N("ffffff"), .95, .25, .26, .08), ("black", N("191b1f"), .35, N("c9d0d8"), .55, .5, .10, .045), ("core", N("33363c"), .4, N("8c929a"), .2, .6, .2, .03), ("ring", N("8a6434"), .35, N("ffd9a0"), .3, .8, .2, .03)):
        me.materials.append(metal(q[0], q[1], q[2], q[3], q[4], metallic=q[5], streak=q[6], radius=q[7]))
    mi = np.where(brass, 1, 0)
    if NAME == 'VatT1':                                          # the locked picture, part by part (lid, ribs, core, base ring, screen, box)
        for q in np.unique(root):
            k = root == q; V = P0[k].reshape(-1, 3); lo, hi = V.min(0), V.max(0); e = ext[k][0]; h = hi[1] - lo[1]; drum = 2.1 < e < 2.7 and lo[1] < 1.2 and abs((lo[0] + hi[0]) / 2) > 1.5
            if drum: mi[k] = 6 if lo[1] < .01 else 5 if h > .5 else 3 if (abs(lo[1] - .85) < .02 or abs(lo[1] - 1.06) < .02) else 0
            elif e > 4.4 or (e > 1.2 and abs(lo[0] + hi[0]) < .1 and hi[1] < 4.3 and lo[2] < 2.0): mi[k] = 4
            elif lo[1] > 5.9 or (e < .5 and hi[1] < 2.3): mi[k] = 1
    mi[kind[fid] != 'body'] = 2; me.polygons.foreach_set("material_index", mi.astype('i4'))
    print("BRASS %.1f %% of area" % (100 * vis.area(P0)[brass].sum() / vis.area(P0).sum()))
    cam = bpy.data.cameras.new("c"); cam.angle = math.radians(42); co = bpy.data.objects.new("c", cam); f = math.radians(50); co.location = (0, -55 * math.cos(f), 55 * math.sin(f) + 2.5); co.rotation_euler = (math.radians(90) - f, 0, 0); sc.collection.objects.link(co); sc.camera = co
    sc.render.bake.view_from = 'ACTIVE_CAMERA'; mode = 'COMBINED'
else:
    bg.inputs[0].default_value = (1, 1, 1, 1); bg.inputs[1].default_value = 1
    m = bpy.data.materials.new("u"); nt, out = nodes(m); em = nt.nodes.new('ShaderNodeEmission'); ao = nt.nodes.new('ShaderNodeAmbientOcclusion'); ao.samples = 16; ao.inputs['Distance'].default_value = .45
    g = nt.nodes.new('ShaderNodeNewGeometry'); s = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(g.outputs['Normal'], s.inputs[0]); ps = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(g.outputs['Position'], ps.inputs[0])
    c = nt.nodes.new('ShaderNodeCombineXYZ'); nt.links.new(ao.outputs['AO'], c.inputs[0]); a = nt.nodes.new('ShaderNodeMapRange'); a.inputs['From Min'].default_value = -1; nt.links.new(s.outputs[2], a.inputs['Value']); nt.links.new(a.outputs[0], c.inputs[1])
    hh = nt.nodes.new('ShaderNodeMapRange'); hh.inputs['From Max'].default_value = 1.9; nt.links.new(ps.outputs[2], hh.inputs['Value']); nt.links.new(hh.outputs[0], c.inputs[2])
    nt.links.new(c.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], out.inputs[0]); target(nt); me.materials.append(m); mode = 'EMIT'
me.uv_layers.active = me.uv_layers["new"]; me.uv_layers["new"].active_render = True
for q in sc.objects: q.select_set(q == ob)
bpy.context.view_layer.objects.active = ob
sc.render.bake.margin = 6; sc.render.bake.margin_type = 'EXTEND'
kw = dict(pass_filter={'DIRECT', 'INDIRECT', 'DIFFUSE', 'GLOSSY', 'TRANSMISSION', 'EMIT'}) if mode == 'COMBINED' else {}
bpy.ops.object.bake(type=mode, use_clear=True, **kw)
a = np.empty(SIZE * SIZE * 4, 'f4'); img.pixels.foreach_get(a); np.save(f"{OUT}/{NAME}_bake.npy", a.reshape(SIZE, SIZE, 4)[::-1, :, :3])
print("BAKED", NAME)
