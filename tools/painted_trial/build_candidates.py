"""PAINTED-MODEL TRIAL (2026-12-23, worker painted-trial): build the candidate models for one vat (VatT1) and one unit (VEX)
from the game's own copies, never from the approved originals, and write them as NEW files into assets/painted_trial/.

  blender -b --factory-startup --python tools/painted_trial/build_candidates.py -- <game root> [pitch_deg]

B  = closed reduced mesh + ONE painted atlas (For Better or Rift's method, adapted: the mesh stays CLOSED because the Ooze camera
     sees every side of a turning unit). Vat body: 30 % of its triangles, re-atlased into one 512 map = base colour x baked AO.
     Unit: 10 % of its triangles, same UVs, one 512 RGBA map = diffuse x baked AO, alpha = the ONE MAIN COLOUR neon mask.
C  = light painted in for the play camera. Vat: B's mesh and atlas UVs with the full LIT look baked from the play camera
     (a flat camera projection smeared on the outer nodes: the perspective view turns by up to ~27 deg across the map). Unit: 8 painted directional sprites rendered at the
     play pitch (colour) + their neon mask, one quad per unit.
Lighting in Blender is a stand-in rig (one sun + grey world), not the game's light: say so wherever C pictures are shown.
"""
import bpy, bmesh, sys, os, math
from mathutils import Vector, Matrix
from bpy_extras.object_utils import world_to_camera_view

argv = sys.argv[sys.argv.index("--") + 1:]
ROOT = argv[0]
PITCH = float(argv[1]) if len(argv) > 1 else 45.0
OUT = os.path.join(ROOT, "assets", "painted_trial")
os.makedirs(OUT, exist_ok=True)
VAT_RATIO = 0.30
UNIT_RATIO = 0.10
TEX = 512


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 64
    sc.render.film_transparent = True
    sc.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new("W")
    sc.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs[0].default_value = (0.32, 0.33, 0.36, 1)
    bg.inputs[1].default_value = 1.0
    return sc


def select_only(objs, active):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = active


def decimate(o, ratio):
    m = o.modifiers.new("dec", 'DECIMATE')
    m.decimate_type = 'COLLAPSE'
    m.ratio = ratio
    m.use_collapse_triangulate = True
    select_only([o], o)
    bpy.ops.object.modifier_apply(modifier=m.name)


def weld(o):
    """glTF splits vertices at every seam: weld them, or the reduction opens facets along the seams (seen in the first build)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    bm.to_mesh(o.data)
    bm.free()


def normals_from(o, src):
    """The reduced mesh keeps the full model's shading: loop normals copied from the nearest point of the original."""
    for poly in o.data.polygons:
        poly.use_smooth = True
    m = o.modifiers.new("nrm", 'DATA_TRANSFER')
    m.object = src
    m.use_loop_data = True
    m.data_types_loops = {'CUSTOM_NORMAL'}
    m.loop_mapping = 'POLYINTERP_NEAREST'
    select_only([o], o)
    bpy.ops.object.modifier_apply(modifier=m.name)


def lift(img, k=1.9):
    """Brighten dark paint in the file (1-(1-c)^k, no clipping) so block compression is not amplified by a shader gain."""
    import array
    n = img.size[0] * img.size[1] * 4
    d = array.array('f', [0.0]) * n
    img.pixels.foreach_get(d)
    for i in range(n):
        if i % 4 != 3:
            d[i] = 1.0 - (1.0 - min(max(d[i], 0.0), 1.0)) ** k
    img.pixels.foreach_set(d)


def tris(o):
    o.data.calc_loop_triangles()
    return len(o.data.loop_triangles)


def new_image(name, size, alpha=False):
    im = bpy.data.images.new(name, size, size, alpha=alpha)
    im.colorspace_settings.name = 'sRGB'
    return im


def bake_target(o, img):
    """Give every material of o an active image node holding img (the bake writes there)."""
    for m in o.data.materials:
        if m is None:
            continue
        m.use_nodes = True
        for n in m.node_tree.nodes:
            n.select = False
        tn = m.node_tree.nodes.new('ShaderNodeTexImage')
        tn.image = img
        tn.select = True
        m.node_tree.nodes.active = tn


def emit_base_colour(o):
    """Rewire each material so its surface is pure emission of the base colour (bake EMIT = the painted colour, no light)."""
    for m in o.data.materials:
        if m is None or not m.use_nodes:
            continue
        nt = m.node_tree
        bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        out = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'), None)
        if bsdf is None or out is None:
            continue
        em = nt.nodes.new('ShaderNodeEmission')
        src = bsdf.inputs['Base Color']
        if src.is_linked:
            nt.links.new(src.links[0].from_socket, em.inputs['Color'])
        else:
            em.inputs['Color'].default_value = src.default_value
        nt.links.new(em.outputs[0], out.inputs[0])


def save(img, path):
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()


def pixels_mul(dst, ao, strength=0.85):
    """dst.rgb *= mix(1, ao, strength) in place (both same size)."""
    import array
    n = dst.size[0] * dst.size[1] * 4
    d = array.array('f', [0.0]) * n
    a = array.array('f', [0.0]) * n
    dst.pixels.foreach_get(d)
    ao.pixels.foreach_get(a)
    for i in range(0, n, 4):
        k = 1.0 - strength + strength * a[i]
        d[i] *= k
        d[i + 1] *= k
        d[i + 2] *= k
    dst.pixels.foreach_set(d)


def play_camera(target_obj, pad=1.08):
    """An orthographic camera at the play pitch, looking from the model's front (-Y in Blender = glTF +Z = toward the game
    camera), framing target_obj."""
    sc = bpy.context.scene
    cam_d = bpy.data.cameras.new("cam")
    cam_d.type = 'ORTHO'
    cam = bpy.data.objects.new("cam", cam_d)
    sc.collection.objects.link(cam)
    sc.camera = cam
    bb = [target_obj.matrix_world @ Vector(c) for c in target_obj.bound_box]
    centre = sum(bb, Vector()) / 8.0
    p = math.radians(PITCH)
    d = Vector((0, -math.cos(p), math.sin(p)))
    cam.location = centre + d * 50.0
    cam.rotation_euler = (math.pi / 2 - p, 0, 0)
    bpy.context.view_layer.update()
    # fit the ortho scale to the projected bounds
    inv = cam.matrix_world.inverted()
    xs = [(inv @ v).x for v in bb]
    ys = [(inv @ v).y for v in bb]
    cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    cam.location = cam.matrix_world @ Vector((cx, cy, 0))
    cam_d.ortho_scale = max(max(xs) - min(xs), max(ys) - min(ys)) * pad
    bpy.context.view_layer.update()
    return cam


def stand_in_light():
    sc = bpy.context.scene
    ld = bpy.data.lights.new("sun", 'SUN')
    ld.energy = 3.2
    ld.angle = math.radians(8)
    lo = bpy.data.objects.new("sun", ld)
    sc.collection.objects.link(lo)
    lo.rotation_euler = (math.radians(50), math.radians(-25), math.radians(-30))


# ------------------------------------------------------------------ VAT T1
def build_vat():
    sc = reset()
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "kit3", "VatT1.glb"))
    root = next(o for o in bpy.data.objects if o.type == 'EMPTY' and o.parent is None)
    body = bpy.data.objects["VatT1__body"]
    hi_tris = tris(body)
    # lo = closed reduced copy of the body (body + both pipe surfaces in one mesh, one material)
    lo = body.copy()
    lo.data = body.data.copy()
    sc.collection.objects.link(lo)
    lo.name = "VatT1__body_lo"
    decimate(lo, VAT_RATIO)          # not welded: a welded housing collapses over the count screen
    normals_from(lo, body)
    lo_tris = tris(lo)
    while len(lo.data.uv_layers) > 0:
        lo.data.uv_layers.remove(lo.data.uv_layers[0])
    lo.data.uv_layers.new(name="atlas")
    lo.data.materials.clear()
    mat = bpy.data.materials.new("PT_BODY_B")
    mat.use_nodes = True
    lo.data.materials.append(mat)
    select_only([lo], lo)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.01)
    bpy.ops.uv.pack_islands(margin=0.004)
    bpy.ops.object.mode_set(mode='OBJECT')

    # Everything but the original body is hidden while baking (selected-to-active leaves the reduced copy out of the rays):
    # a coincident copy or the glass / goo in the scene would shadow it (first build: AO came out black).
    live = [o for o in bpy.data.objects if o.type == 'MESH' and o not in (body, lo)]
    for o in live:
        o.hide_render = True
    bk = sc.render.bake
    bk.use_selected_to_active = True
    bk.cage_extrusion = 0.06
    bk.margin = 16
    # C first, while the body still has its real materials: the full LIT look (metal reflections as the play camera sees them)
    sc.cycles.samples = 128
    sc.cycles.use_denoising = False
    play_camera(body)
    stand_in_light()
    lit = new_image("vat_lit", TEX * 2)
    bake_target(lo, lit)
    select_only([body, lo], lo)
    bk.view_from = 'ACTIVE_CAMERA'
    bpy.ops.object.bake(type='COMBINED')
    # B: the paint alone x baked AO
    ao = new_image("vat_ao", TEX * 2)
    bake_target(lo, ao)
    select_only([body, lo], lo)
    bpy.ops.object.bake(type='AO')
    sc.cycles.samples = 4
    col = new_image("vat_col", TEX * 2)
    bake_target(lo, col)
    emit_base_colour(body)
    select_only([body, lo], lo)
    bpy.ops.object.bake(type='EMIT')
    pixels_mul(col, ao, 0.7)
    for im, n in ((lit, "VatT1_C_paint.png"), (col, "VatT1_B_paint.png")):
        im.scale(TEX, TEX)
        lift(im)
        save(im, os.path.join(OUT, n))
    lo_c = lo.copy()
    lo_c.data = lo.data.copy()
    sc.collection.objects.link(lo_c)
    lo_c.data.materials.clear()
    lo_c.data.materials.append(bpy.data.materials.new("PT_BODY_C"))

    # live surfaces (neon, goo, glass, screen, hatch) are kept exactly as the game copy has them
    for o in live:
        o.hide_render = False
    # exports: B = live + lo, C = live + lo_c (both under a root empty named like the original)
    for tag, piece in (("B", lo), ("C", lo_c)):
        r = bpy.data.objects.new("OOZE3_VatT1_" + tag, None)
        sc.collection.objects.link(r)
        r.matrix_world = Matrix.Identity(4)
        parts = []
        for o in live:
            c = o.copy()
            c.data = o.data
            sc.collection.objects.link(c)
            c.matrix_world = o.matrix_world.copy()
            c.parent = r
            c.matrix_parent_inverse = r.matrix_world.inverted()
            parts.append(c)
        pc = piece.copy()
        pc.data = piece.data
        sc.collection.objects.link(pc)
        pc.matrix_world = piece.matrix_world.copy()
        pc.parent = r
        pc.name = "VatT1__body"
        parts.append(pc)
        select_only([r] + parts, r)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "VatT1_%s.glb" % tag), export_format='GLB',
                                  use_selection=True, export_texcoords=True, export_normals=True, export_materials='EXPORT')
    print("PT vat body tris hi %d lo %d" % (hi_tris, lo_tris))


# ------------------------------------------------------------------ UNIT VEX
def build_unit(faction="vex"):
    sc = reset()
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "units", "%s.glb" % faction))
    hi = next(o for o in bpy.data.objects if o.type == 'MESH')
    hi_tris = tris(hi)
    lo = hi.copy()
    lo.data = hi.data.copy()
    sc.collection.objects.link(lo)
    lo.name = "model_lo"
    weld(lo)
    decimate(lo, UNIT_RATIO)
    normals_from(lo, hi)
    lo_tris = tris(lo)
    # B atlas = diffuse x AO (AO baked on the full mesh in its own UVs), alpha = the widened neon mask
    sc.cycles.samples = 96
    ao = new_image("unit_ao", 1024)
    bake_target(hi, ao)
    select_only([hi], hi)
    sc.render.bake.use_selected_to_active = False
    sc.render.bake.margin = 4
    lo.hide_render = True               # the coincident reduced copy would shadow the bake (black blotches)
    bpy.ops.object.bake(type='AO')
    lo.hide_render = False
    save(ao, os.path.join(OUT, "_%s_B_ao_debug.png" % faction))
    lo.data.materials.clear()
    m = bpy.data.materials.new("PT_UNIT_B")
    lo.data.materials.append(m)
    lo.matrix_world = Matrix.Identity(4)
    select_only([lo], lo)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "%s_B.glb" % faction), export_format='GLB', use_selection=True,
                              export_texcoords=True, export_normals=True, export_materials='PLACEHOLDER')
    lo.hide_render = True

    # C = 8 directional sprites of the FULL model at the play pitch: colour (stand-in light) + neon mask
    N = 8
    S = 128
    stand_in_light()
    cam = play_camera(hi, pad=1.12)
    # a square frame that holds the tilted body at every yaw (the first build clipped the feet)
    p = math.radians(PITCH)
    rad = max((Vector((v.co.x, v.co.y))).length for v in hi.data.vertices)
    zs = [v.co.z for v in hi.data.vertices]
    span = max(2 * rad, (max(zs) - min(zs)) * math.cos(p) + 2 * rad * math.sin(p)) * 1.04
    cam.data.ortho_scale = span
    print("PT sprite half_size %.4f centre_h %.4f" % (span / 2, (max(zs) + min(zs)) / 2))
    centre = Vector((0, 0, (max(zs) + min(zs)) / 2))
    cam.location = centre + Vector((0, -math.cos(p), math.sin(p))) * 50.0
    sc.render.resolution_x = S
    sc.render.resolution_y = S
    sc.cycles.samples = 48
    mat_full = hi.data.materials[0]
    mask = bpy.data.materials.new("mask")
    mask.use_nodes = True
    nt = mask.node_tree
    out = next(n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL')
    for n in list(nt.nodes):
        if n is not out:
            nt.nodes.remove(n)
    tn = nt.nodes.new('ShaderNodeTexImage')
    tw = os.path.join(ROOT, "assets", "units", "%s_tint_w.png" % faction)
    if not os.path.exists(tw):
        tw = os.path.join(ROOT, "assets", "units", "%s_tint.png" % faction)
    tn.image = bpy.data.images.load(tw)
    tn.image.colorspace_settings.name = 'Non-Color'
    em = nt.nodes.new('ShaderNodeEmission')
    nt.links.new(tn.outputs['Color'], em.inputs['Color'])
    nt.links.new(em.outputs[0], out.inputs[0])
    frames = []
    for k in range(N):
        hi.rotation_mode = 'XYZ'
        hi.rotation_euler = (hi.rotation_euler[0], hi.rotation_euler[1], k * 2 * math.pi / N)
        for tag, mt in (("col", mat_full), ("mask", mask)):
            hi.data.materials[0] = mt
            sc.cycles.samples = 48 if tag == "col" else 8
            f = os.path.join(OUT, "_spr_%s_%d.png" % (tag, k))
            sc.render.filepath = f
            bpy.ops.render.render(write_still=True)
            frames.append((tag, k, f))
    hi.data.materials[0] = mat_full
    # compose: one RGBA strip N*S x S for colour, one for the mask (R = neon), by Blender image pixels
    import array
    for tag in ("col", "mask"):
        strip = bpy.data.images.new("strip_" + tag, N * S, S, alpha=True)
        buf = array.array('f', [0.0]) * (N * S * S * 4)
        for (t, k, f) in frames:
            if t != tag:
                continue
            im = bpy.data.images.load(f)
            px = array.array('f', [0.0]) * (S * S * 4)
            im.pixels.foreach_get(px)
            for y in range(S):
                row = y * N * S * 4 + k * S * 4
                buf[row:row + S * 4] = px[y * S * 4:(y + 1) * S * 4]
        strip.pixels.foreach_set(buf)
        save(strip, os.path.join(OUT, "%s_C_%s.png" % (faction, "sprites" if tag == "col" else "sprites_mask")))
    for (t, k, f) in frames:
        try:
            os.remove(f)
        except OSError:
            pass
    print("PT unit %s tris hi %d lo %d sprite %dx%d" % (faction, hi_tris, lo_tris, N * S, S))


# ------------------------------------------------------------------ VAT T1, original mesh and UVs (only the paint changes)
def build_vat_full():
    """The r8 body is stacked thin shells: a reduced copy picks up the wrong shell when it is re-baked (gold / black wedges on the
    tank tops). So the paint itself is judged on the approved mesh and its own atlas: B = paint x AO, C = the full lit look."""
    sc = reset()
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "kit3", "VatT1.glb"))
    body = bpy.data.objects["VatT1__body"]
    for o in bpy.data.objects:
        if o.type == 'MESH' and o is not body:
            o.hide_render = True
    body.data.uv_layers.active_index = 0
    play_camera(body)
    stand_in_light()
    bk = sc.render.bake
    bk.use_selected_to_active = False
    bk.margin = 8
    bk.view_from = 'ACTIVE_CAMERA'
    imgs = {}
    for kind, n in (("COMBINED", 128), ("AO", 96), ("EMIT", 4)):
        if kind == "EMIT":
            emit_base_colour(body)
        sc.cycles.samples = n
        im = new_image("full_" + kind, TEX * 2)
        scrap = new_image("scrap_" + kind, 64)
        for i, m in enumerate(body.data.materials):      # only the painted surface bakes into the atlas; the pipes keep their own maps
            for nd in m.node_tree.nodes:
                nd.select = False
            tn = m.node_tree.nodes.new('ShaderNodeTexImage')
            tn.image = im if i == 0 else scrap
            tn.select = True
            m.node_tree.nodes.active = tn
        select_only([body], body)
        bpy.ops.object.bake(type=kind)
        imgs[kind] = im
    pixels_mul(imgs["EMIT"], imgs["AO"], 0.7)
    for kind, n in (("EMIT", "VatT1_Bf_paint.png"), ("COMBINED", "VatT1_Cf_paint.png")):
        imgs[kind].scale(TEX, TEX)
        lift(imgs[kind])
        save(imgs[kind], os.path.join(OUT, n))
    print("PT vat full-mesh paint done")


ONLY = argv[2] if len(argv) > 2 else "all"      # all | unit | vatfull
if ONLY == "all":
    build_vat()
if ONLY in ["all", "unit"]:
    build_unit("vex")
if ONLY in ["all", "vatfull"]:
    build_vat_full()
