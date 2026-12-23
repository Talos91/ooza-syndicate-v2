"""ARENA A batch 2 templates. Background Blender only:
blender -b --factory-startup --python make_templates_b2.py -- <clone> <out folder>
Roots: one limit box and one centre line tube per piece. Relays: the shipped meshes at game size with their paint inside."""
import bpy, sys, math, os
from mathutils import Vector
C, OUT = sys.argv[sys.argv.index('--') + 1:][:2]
os.makedirs(OUT, exist_ok=True)
K = 7.6 / 7.66
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(name, rgb, a=1):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name); m.use_nodes = True; m.diffuse_color = (*rgb, a)
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (*rgb, 1); b.inputs['Roughness'].default_value = .8; return m
def obj(name, v, f, m, e=()):
    me = bpy.data.meshes.new(name); me.from_pydata(v, e, f); me.validate(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); me.materials.append(m); return o
def save(name):
    bpy.ops.export_scene.gltf(filepath=OUT + '/' + name, export_format='GLB', export_yup=True, export_animations=False); print('TEMPLATE', name, sum(len(o.data.loop_triangles) or len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH'), os.path.getsize(OUT + '/' + name))
def shoot(png, loc, target, fov=42):
    c = bpy.data.cameras.new('c'); c.angle = math.radians(fov); c.clip_end = 900; o = bpy.data.objects.new('c', c); bpy.context.scene.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    s = bpy.context.scene; s.camera = o; s.render.engine = 'BLENDER_WORKBENCH'; s.render.resolution_x = 1624; s.render.resolution_y = 750; s.display.shading.light = 'STUDIO'; s.display.shading.color_type = 'MATERIAL'; s.display.shading.show_cavity = True
    s.render.filepath = png; bpy.ops.render.render(write_still=True); bpy.data.objects.remove(o)
def box(name, x0, x1, y0, y1, z0, z1, m):        # edges as thin bars, so the piece inside stays visible
    t = .06; P = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]; v, f = [], []
    for i in range(8):
        for j in range(i + 1, 8):
            if sum(abs(a - b) > 1e-6 for a, b in zip(P[i], P[j])) == 1:
                a, b = P[i], P[j]; k = len(v)
                v += [(min(a[0], b[0]) - t + (sx * (abs(a[0] - b[0]) + 2 * t)), min(a[1], b[1]) - t + (sy * (abs(a[1] - b[1]) + 2 * t)), min(a[2], b[2]) - t + (sz * (abs(a[2] - b[2]) + 2 * t))) for sx in (0, 1) for sy in (0, 1) for sz in (0, 1)]
                f += [tuple(k + q for q in w) for w in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
    return obj(name, v, f, m)
def tube(name, path, m, n=12):                    # path: [(x, y, z, radius)]
    v, f = [], []
    for i, p in enumerate(path):
        a = Vector(path[max(i - 1, 0)][:3]); b = Vector(path[min(i + 1, len(path) - 1)][:3]); d = (b - a).normalized(); s = d.cross(Vector((0, 0, 1))).normalized(); u = s.cross(d)
        for k in range(n): w = 2 * math.pi * k / n; v.append(tuple(Vector(p[:3]) + (s * math.cos(w) + u * math.sin(w)) * p[3]))
    for i in range(len(path) - 1):
        for k in range(n): f.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
    f += [tuple(range(n))[::-1], tuple((len(path) - 1) * n + k for k in range(n))]
    return obj(name, v, f, m)
# T7 roots: every joint is the same circle, 3.0 m across, square to the root, centre 1.5 m above the ground line
reset(); g = mat('centre_line_guide', (.30, .24, .20)); L = mat('limit_box', (.9, .75, .2)); J = mat('JOINT_circle_3.0m_LOCKED', (.1, .8, .9)); y = 0
def arc(a0, a1, r, cx, cy, n=9): return [(cx + r * math.sin(a0 + (a1 - a0) * i / n), cy - r * math.cos(a0 + (a1 - a0) * i / n), 1.5, 1.5) for i in range(n + 1)]
for nm, bx, paths, joints in (
    ('RT1_straight', (0, 18, -2.5, 2.5, -1, 4.5), [[(0, 0, 1.5, 1.5), (6, 0, 1.8, 1.7), (12, 0, 1.7, 1.6), (18, 0, 1.5, 1.5)]], [(0, 0, 0), (18, 0, 0)]),
    ('RT2_bend_60deg', (0, 16, -2.5, 10, -1, 4.5), [arc(0, math.radians(60), 16, 0, 16)], [(0, 0, 0), (16 * math.sin(math.radians(60)), 8, 60)]),
    ('RT3_fork', (0, 20, -7, 7, -1, 5.5), [[(0, 0, 1.5, 1.5), (7, 0, 2, 2)], [(7, 0, 2, 1.9), (13, 3, 1.7, 1.6), (18, 5, 1.5, 1.5)], [(7, 0, 2, 1.9), (13, -3, 1.7, 1.6), (18, -5, 1.5, 1.5)]], [(0, 0, 0), (18, 5, 21.8), (18, -5, -21.8)]),
    ('RT4_tip', (0, 14, -3, 3, -1, 4), [[(0, 0, 1.5, 1.5), (6, .5, 1.3, 1.1), (11, -.3, .7, .6), (14, 0, .2, .25)]], [(0, 0, 0)])):
    e = bpy.data.objects.new(nm + '__origin_thick_end', None); bpy.context.scene.collection.objects.link(e)
    parts = [box('%s__LIMIT_%gx%gx%gm' % (nm, bx[1] - bx[0], bx[3] - bx[2], bx[5] - bx[4]), *bx, L)] + [tube('%s__guide_%d' % (nm, i), p, g) for i, p in enumerate(paths)]
    for i, (jx, jy, a) in enumerate(joints):
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)); p = Vector((jx, jy, 1.5)); parts.append(tube('%s__JOINT_%d' % (nm, i), [(*(p - d * .05), 1.56), (*(p + d * .05), 1.56)], J, 12))
    for o in parts: o.parent = e
    e.location.y = -y; y += 17
    print('ROOT', nm, 'box', bx)
save('T7-root-limits.glb'); shoot(OUT + '/check-root-limits.png', (-34, -112, 80), (9, -31, 0))
# T8-T10 the three moving bridges; T11 the buttons
import_ = lambda f: bpy.ops.import_scene.gltf(filepath=f)
for f, t, cam in (('RelayRetract', 'T8-retracting-bridge-today', ((14.5, -19, 14), (14.5, 0, 0))), ('RelaySwitch', 'T9-switch-bridge-today', ((20, -17, 13), (20, 0, 0))), ('RelayRotor', 'T10-rotating-bridge-today', ((12, -44, 34), (12, 0, -1)))):
    reset(); import_(C + '/assets/kit3/%s.glb' % f)
    for o in [o for o in bpy.data.objects if o.parent is None]: o.scale = [s * K for s in o.scale]; o.location *= K
    for o in bpy.data.objects:                    # Blender's empty shapes and other helpers must not go out
        if o.type == 'MESH' and not o.users_scene: bpy.data.objects.remove(o)
    bpy.context.view_layer.update(); w = [o.matrix_world @ Vector(c) for o in bpy.data.objects if o.type == 'MESH' for c in o.bound_box]
    print('SIZE', f, [round(min(p[a] for p in w), 2) for a in range(3)], [round(max(p[a] for p in w), 2) for a in range(3)])
    save(t + '.glb')
    for m in bpy.data.materials: m.diffuse_color = (.1, .8, .9, 1) if 'Neon' in m.name else ((.62, .52, .3, 1) if 'RBPOST' in m.name else (.4, .45, .52, 1))
    shoot(OUT + '/check-%s.png' % t.split('-', 1)[1], *cam)
reset()
for i, k in enumerate(('Retract', 'Switch', 'Rotation')):
    old = set(bpy.data.objects); import_(C + '/assets/kit/Relay_Button_%s_v2.glb' % k); e = bpy.data.objects.new('BUTTON_' + k, None); bpy.context.scene.collection.objects.link(e)
    for o in set(bpy.data.objects) - old - {e}:
        if o.parent is None: o.parent = e
    e.location.x = i * 7
for m in bpy.data.materials:
    b = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if b: c = b.inputs['Base Color'].default_value; m.diffuse_color = c; print('MAT', m.name, [round(x, 3) for x in c[:3]], 'metal', round(b.inputs['Metallic'].default_value, 2), 'rough', round(b.inputs['Roughness'].default_value, 2))
bpy.context.view_layer.update(); w = [o.matrix_world @ Vector(c) for o in bpy.data.objects if o.type == 'MESH' for c in o.bound_box]; print('SIZE buttons', [round(min(p[a] for p in w), 2) for a in range(3)], [round(max(p[a] for p in w), 2) for a in range(3)])
save('T11-relay-buttons-today.glb'); shoot(OUT + '/check-relay-buttons.png', (6.5, -20, 19), (6.5, 0, 0))

# T12 the lake bed as built in the game (Y-06 size) with one limit box per shelf piece
reset(); bpy.ops.import_scene.gltf(filepath=C + '/assets/arena_a/lake-bed.glb'); q = .78927 * 1.3
for o in list(bpy.data.objects):
    o.scale = (q, q, q); o.name = 'BED_stand_in_REFERENCE' if o.name == 'bed' else 'LAST_' + o.name
    for sl in o.material_slots: sl.material = mat('bed', (.2, .22, .26)) if 'BED' in o.name else mat('last_pools', (.45, .5, .1))
L = mat('limit_box', (.9, .75, .2))
for i, (nm, w, dp, h) in enumerate((('BD1_long_shelf', 18, 9, 3), ('BD2_curved_ledge', 14, 8, 2.5), ('BD3_stump_group', 8, 6, 4))):
    x = -24 + i * 24; box('%s__LIMIT_%gx%gx%gm' % (nm, w, dp, h), x - w / 2, x + w / 2, -dp / 2, dp / 2, 0, h, L)
save('T12-lake-bed-and-shelf-limits.glb'); shoot(OUT + '/check-lake-bed-and-shelf-limits.png', (0, -70, 62), (0, 0, -6))
