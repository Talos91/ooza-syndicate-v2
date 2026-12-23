"""ARENA A templates for the artist, from what the game really draws (dump_board.gd's folder). Background Blender only:
blender -b --factory-startup --python make_templates.py -- <dump dir> <clone> <out templates dir>
Game metres everywhere. In Blender: x = game x, y = -game z, z = game y (up); the GLBs come out Y up, like the game."""
import bpy, json, struct, sys, math, os
D, CLONE, OUT = sys.argv[sys.argv.index('--') + 1:][:3]
d = json.load(open(D + '/board.json')); rows = d['rows']
R = 7.6


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name); m.use_nodes = True; m.diffuse_color = (*rgb, 1)
        b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Base Color'].default_value = (*rgb, 1); b.inputs['Roughness'].default_value = .8
        m.use_backface_culling = False
    return m


def obj(name, verts, faces, uvs=None, m=None, parent=None):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces)
    if uvs:
        l = me.uv_layers.new(name='UVMap')
        for i, uv in enumerate(uvs): l.data[i].uv = (uv[0], 1 - uv[1])
    me.validate(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    if m: me.materials.append(m)
    return o


def soup(idx, keep=None):
    v, uv = [], []
    for i in idx:
        b = open('%s/mesh_%04d.bin' % (D, i), 'rb').read(); o = 0
        while o < len(b):
            s, n = struct.unpack_from('<II', b, o); o += 8
            a = struct.unpack_from('<%df' % (n * 5), b, o); o += n * 20
            for t in range(0, n, 3):
                q = [a[(t + k) * 5:(t + k) * 5 + 5] for k in (0, 2, 1)]          # Godot winds front faces the other way
                if keep and not keep(q): continue
                for p in q: v.append((p[0], -p[2], p[1])); uv.append((p[3], p[4]))
    return v, uv


def soup_obj(name, idx, m, keep=None):
    v, uv = soup(idx, keep)
    o = obj(name, v, [(i, i + 1, i + 2) for i in range(0, len(v), 3)], uv, m)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0005); bm.to_mesh(o.data); bm.free()
    return o


def find(*subs, no=('MapBatch',)):
    return [i for i, r in enumerate(rows) if all(s in r['path'] for s in subs) and not any(n in r['path'] for n in no)]


def save(name):
    bpy.ops.export_scene.gltf(filepath=OUT + '/' + name, export_format='GLB', export_yup=True, export_cameras=True)
    print('TEMPLATE', name, sum(len(o.data.polygons) for o in bpy.data.objects if o.type == 'MESH'), os.path.getsize(OUT + '/' + name))


def shoot(png, cam, w=1624, h=750):
    s = bpy.context.scene; s.camera = cam; s.render.engine = 'BLENDER_WORKBENCH'; s.render.resolution_x = w; s.render.resolution_y = h; s.render.resolution_percentage = 100
    s.display.shading.light = 'STUDIO'; s.display.shading.color_type = 'MATERIAL'; s.display.shading.show_cavity = True
    s.render.filepath = png; bpy.ops.render.render(write_still=True)


def camera(name, loc, target=None, fov=42, rot=None):
    c = bpy.data.cameras.new(name); c.sensor_fit = 'VERTICAL'; c.angle = math.radians(fov); c.clip_end = 2000
    o = bpy.data.objects.new(name, c); bpy.context.scene.collection.objects.link(o); o.location = loc
    if rot: o.rotation_euler = rot
    else:
        from mathutils import Vector
        o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    return o


def plane(name, y, m, x=118.5, z0=-92.2, z1=36.5):
    return obj(name, [(-x, -z1, y), (x, -z1, y), (x, -z0, y), (-x, -z0, y)], [(0, 1, 2, 3)], None, m)


# 1 ---- the whole board with the game camera
reset()
soup_obj('BOARD_platforms_LOCKED', find('_Platform/'), mat('platforms', (.25, .3, .38)))
bridge = [i for i, r in enumerate(rows) if 'BRIDGEKIT_trim' in str(r['mats']) and 'MapBatch' in r['path']]
soup_obj('BOARD_bridges_LOCKED', bridge, mat('bridges', (.35, .4, .5)))
soup_obj('BOARD_moving_bridges_LOCKED', find('/Bent_'), mat('moving', (.9, .35, .3)))
soup_obj('BOARD_machines_DO_NOT_TOUCH', find('_VatT') + find('_Laser/'), mat('machines', (.06, .06, .06)))
soup_obj('BOARD_support_columns_KEEP', [i for i, r in enumerate(rows) if 'DRILL11' in str(r['mats']) or 'world_tube' in str(r['mats'])], mat('columns', (.1, .1, .1)))
soup_obj('BOARD_units_for_scale', [i for i, r in enumerate(rows) if r['class'].startswith('MultiMesh') and 'creature' in str(r['mats'])], mat('units', (.1, .7, .8)))
soup_obj('PIT_today_REPLACE_walls', find('wall'), mat('pit_walls', (.42, .33, .24)))
soup_obj('PIT_today_bed_KEEP_SHAPE', find('FLOOR'), mat('pit_bed', (.34, .27, .2)))
plane('LAKE_at_this_moment_y-8.6', -8.6, mat('lake', (.12, .2, .04)))
g = d['camera']
# the phone layout's camera of the 2532 x 1170 source shots (fit_camera.py: platform side edges within 4 px), with its screen shift
cam = camera('GAME_CAMERA_Y06', (0, -53.372, 52.972), fov=42, rot=(math.radians(45), 0, 0))
cam.data.shift_x = (1266 - 1134.3) / 1170; cam.data.shift_y = (624.5 - 585) / 1170
for o in list(bpy.data.objects):
    k = {'BOARD_units_for_scale': .06, 'BOARD_machines_DO_NOT_TOUCH': .35, 'BOARD_support_columns_KEEP': .3}.get(o.name)
    if k:
        q = o.modifiers.new('d', 'DECIMATE'); q.ratio = k; bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.modifier_apply(modifier='d'); o.select_set(False)
shoot(OUT + '/check-board-from-game-camera-2532x1170.png', cam, 2532, 1170)
save('T1-board-Y06.glb')
bpy.context.scene.render.film_transparent = False
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=OUT + '/T1-board-Y06-with-game-camera.blend', compress=True)

# 2 ---- lake levels, on their own
reset()
for n, y, c in (('LAKE_full_y-2.98', -2.98, (.3, .5, .05)), ('LAKE_low_y-11.0', -11.0, (.2, .35, .05)), ('LAKE_dry_y-15.9', -15.9, (.1, .2, .04))): plane(n, y, mat(n, c))
save('T2-lake-levels-Y06.glb')

# 3 ---- today's platform, at game scale, textures inside
reset()
bpy.ops.import_scene.gltf(filepath=CLONE + '/assets/kit3/Platform.glb')
k = R / 7.66
for o in [o for o in bpy.data.objects if o.parent is None]: o.scale = [s * k for s in o.scale]; o.location *= k
bpy.context.view_layer.update()
from mathutils import Vector
for o in bpy.data.objects:
    if o.type == 'MESH':
        w = [o.matrix_world @ Vector(c) for c in o.bound_box]
        print('PLAT', o.name, len(o.data.polygons), [round(min(p[a] for p in w), 2) for a in range(3)], [round(max(p[a] for p in w), 2) for a in range(3)])
save('T3-platform-today.glb')
cam = camera('c', (0, -16, 14), (0, 0, -1), 42); shoot(OUT + '/check-platform-today.png', cam)

# 4 ---- platform limits: what a new platform must fit
reset()


def ring(name, r0, r1, y, c, n=96, y1=None):
    v, f = [], []
    for i in range(n):
        a = 2 * math.pi * i / n; v += [(r0 * math.cos(a), r0 * math.sin(a), y), (r1 * math.cos(a), r1 * math.sin(a), y if y1 is None else y1)]
    for i in range(n): f.append((2 * i, 2 * i + 1, (2 * i + 3) % (2 * n), (2 * i + 2) % (2 * n)))
    return obj(name, v, f, None, mat(name, c))


ring('DECK_flat_y0_r0-6.90', .001, 6.9, 0, (.25, .3, .38))
ring('OWNER_RIM_top_r6.90-7.60_player_colour', 6.9, 7.6, 0, (.1, .8, .9))
ring('SIDE_envelope_r7.60_y0_to_-3.65', 7.6, 7.6, 0, (.2, .2, .22), y1=-3.65)
ring('LIGHT_BLOCK_band_r7.51_y-0.40_to_-0.90', 7.605, 7.605, -.40, (.95, .95, .95), y1=-.90)
ring('MACHINE_zone_r0-4.4_mostly_covered', .001, 4.4, .02, (.06, .06, .06))
ring('COLUMN_socket_underside_r1.09', .001, 1.09, -3.66, (.6, .5, .2))
for n, x, z in (('NE', 1, -1), ('NW', -1, -1), ('SE', 1, 1), ('SW', -1, 1)):
    o = ring('PORT_%s_r0.74' % n, .001, .735, .03, (.7, .5, .15), 32)
    src = next(r for r in rows if 'PORTIRIS_%s' % n in r['path'] and '_Platform/' in r['path']); base = next(r for r in rows if 'PLAT5_BODY_painted' in r['path'] and 'PORTIRIS' not in r['path'])
    cx = (src['min'][0] + src['max'][0]) / 2 - (base['min'][0] + base['max'][0]) / 2; cz = (src['min'][2] + src['max'][2]) / 2 - (base['min'][2] + base['max'][2]) / 2
    o.location = (cx, -cz, 0); print('PORT', n, round(cx, 2), round(cz, 2))
save('T4-platform-limits.glb')
cam = camera('c', (0, -16, 14), (0, 0, -1), 42); shoot(OUT + '/check-platform-limits.png', cam)

# 5 ---- road / bridge: a real curved road with both rim cuts, and a straight 7.68 m span, on the real trim UVs
reset()
tm = mat('ROAD_TRIM', (.35, .4, .5)); nt = tm.node_tree; b = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
t = nt.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(CLONE + '/assets/kit3/tex/BK_trim_basecolor_512_rim.png'); nt.links.new(t.outputs['Color'], b.inputs['Base Color'])
inside = lambda q: all(-24 < p[0] < -6 and 11 < p[2] < 22 for p in q)
road = soup_obj('ROAD_curved_from_Y06', bridge, tm, inside)
HW, DP, V = 2.244, 1.25, 1 / 5.9
vd = lambda y: 1 - (.01 + (y + HW) * V); vw = lambda z: 1 - (.78 + -z * V)
v, f, uv = [], [], []


def quad(p, q):
    n = len(v); v.extend(p); f.append((n, n + 1, n + 2, n + 3)); uv.extend(q)


L = 7.68; prof = [(-HW, -.02), (-HW + .02, 0), (HW - .02, 0), (HW, -.02)]
for (a, za), (c, zc) in zip(prof, prof[1:]): quad([(0, a, za), (L, a, za), (L, c, zc), (0, c, zc)], [(0, vd(a)), (2, vd(a)), (2, vd(c)), (0, vd(c))])
quad([(0, -HW, -DP), (L, -HW, -DP), (L, -HW, -.02), (0, -HW, -.02)], [(0, vw(-DP)), (2, vw(-DP)), (2, vw(-.02)), (0, vw(-.02))])
quad([(L, HW, -DP), (0, HW, -DP), (0, HW, -.02), (L, HW, -.02)], [(2, vw(-DP)), (0, vw(-DP)), (0, vw(-.02)), (2, vw(-.02))])
sp = obj('SPAN_straight_7.68m', v, f, uv, tm); sp.location = (-6, -9, 0)
for s in (-1, 1):
    y = s * 1.52; o = obj('LANE_LINE_code_drawn_%s' % ('L' if s < 0 else 'R'), [(0, y - .07, .06), (L, y - .07, .06), (L, y + .07, .06), (0, y + .07, .06)], [(0, 1, 2, 3)], None, mat('lane_line_code', (1, 1, 1))); o.location = sp.location
print('SPAN trim V deck', vd(-HW), vd(HW), 'side', vw(-.02), vw(-DP))
save('T5-road-and-span.glb')
cam = camera('c', (-8, -30, 15), (-8, -13.5, 0), 42); bpy.context.scene.display.shading.color_type = 'TEXTURE'
s = bpy.context.scene; s.display.shading.color_type = 'TEXTURE'
s.camera = cam; s.render.engine = 'BLENDER_WORKBENCH'; s.render.resolution_x = 1624; s.render.resolution_y = 750; s.display.shading.light = 'STUDIO'; s.render.filepath = OUT + '/check-road-and-span.png'; bpy.ops.render.render(write_still=True)

# 6 ---- rock kit: one box per piece, origin on the bed, the three lake levels marked
reset()
PIECES = [('R1_wall_curtain', 30, 9, 42), ('R2_tall_cluster', 14, 10, 34), ('R3_mid_cluster', 12, 10, 22), ('R4_single_pillar', 5, 5, 26), ('R5_shore_step', 16, 9, 14), ('R6_low_broken', 10, 8, 5)]
x = 0
for n, w, dp, h in PIECES:
    v = [(sx * w / 2, sy * dp / 2, z) for z in (0, h) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    o = obj('ENVELOPE_%s_%dx%dx%dm' % (n, w, dp, h), v, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], None, mat('rock_env', (.3, .36, .45)))
    x += w / 2 + 2; o.location = (x, 0, 0); x += w / 2
for n, z in (('full', 12.9), ('low', 4.9), ('dry', 0.05)):
    obj('LEVEL_lake_%s_z%.1f' % (n, z), [(-4, -8, z), (x + 4, -8, z), (x + 4, -5.2, z), (-4, -5.2, z)], [(0, 1, 2, 3)], None, mat('level_' + n, (.55, .6, .1)))
obj('UNIT_for_scale_1.9m', [(-3, -6, 0), (-2, -6, 0), (-2, -6, 1.9), (-3, -6, 1.9)], [(0, 1, 2, 3)], None, mat('unit', (.1, .7, .8)))
save('T6-rock-kit-envelopes.glb')
cam = camera('c', (x / 2, -78, 40), (x / 2, 0, 15), 42); shoot(OUT + '/check-rock-envelopes.png', cam)
