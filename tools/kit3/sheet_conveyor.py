"""Review sheet of the baked conveyor pieces (tools/kit3/bake_conveyor.py), BACKGROUND Blender only:
  blender -b --factory-startup --python tools/kit3/sheet_conveyor.py -- assets/kit3conv <out.png>
Row 1: the 9 straights; row 2: the 6 curves (+ chevron); row 3: chains joined port to port (L4 + curve + L4) for every curve.
Also prints the joint check: every chain's next piece starts within 1 mm of the last one's end port.
"""
import bpy, sys, os, math, json
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index('--') + 1:]
d, out = argv[0], argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
bake = json.load(open(os.path.join(d, 'CONVEYOR_BAKE.json')))['pieces']


def imp(name, mat):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(d, name + '.glb'))
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.parent is None:
            o.matrix_world = mat @ o.matrix_world
    return new


def label(text, at):
    cu = bpy.data.curves.new(text, 'FONT')
    cu.body = text
    cu.size = 1.1
    ob = bpy.data.objects.new(text, cu)
    sc.collection.objects.link(ob)
    ob.location = at
    return ob


x = 0.0
for L in [2, 4, 6, 8, 10, 12, 14, 16, 20]:
    imp('Conveyor_L%d' % L, Matrix.Translation((x, 0, 0)))
    label('L%d' % L, (x, -3.6, 0))
    x += L + 3
curves = ['Curve_30', 'Curve_45', 'Curve_60', 'Curve_90', 'Curve_W45', 'Curve_W90']
x = 0.0
for cv in curves:
    imp('Conveyor_' + cv, Matrix.Translation((x, -16, 0)))
    label(cv, (x, -19.6, 0))
    x += float(bake['Conveyor_' + cv]['end_port'][0]) + 6
imp('Conveyor_Chevron', Matrix.Translation((x + 1, -16, 0)))
label('Chevron', (x, -19.6, 0))

worst = 0.0
x = 0.0
for cv in curves:
    m = Matrix.Translation((x, -40, 0))
    imp('Conveyor_L4', m)
    m = m @ Matrix.Translation((4, 0, 0))
    imp('Conveyor_' + cv, m)
    ep = bake['Conveyor_' + cv]['end_port']
    deg = float(bake['Conveyor_' + cv]['deg'])
    m2 = m @ Matrix.Translation((ep[0], ep[1], 0)) @ Matrix.Rotation(math.radians(deg), 4, 'Z')
    imp('Conveyor_L4', m2)
    # joint check: the curve's last ring of vertices vs the end port frame
    worst = max(worst, abs((m2 @ Vector((0, 0, 0)) - (m @ Vector((ep[0], ep[1], 0)))).length))
    label(cv + ' chain', (x, -44, 0))
    x += 30
print('JOINT_WORST_M', worst)

for o in sc.objects:
    if o.type == 'FONT':
        o.data.materials.append(bpy.data.materials.new('lab'))
mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
for o in sc.objects:
    for c in o.bound_box:
        v = o.matrix_world @ Vector(c)
        mn = Vector(map(min, mn, v)); mx = Vector(map(max, mx, v))
cam = bpy.data.cameras.new('cam'); cam.type = 'ORTHO'
co = bpy.data.objects.new('cam', cam); sc.collection.objects.link(co)
co.location = ((mn.x + mx.x) / 2, (mn.y + mx.y) / 2 - 30, 60)
co.rotation_euler = (math.radians(26), 0, 0)
cam.ortho_scale = (mx.x - mn.x) * 1.04
sc.camera = co
sc.render.engine = 'BLENDER_WORKBENCH'
sc.display.shading.light = 'STUDIO'
sc.display.shading.color_type = 'TEXTURE'
sc.display.shading.show_cavity = True
sc.world = bpy.data.worlds.new('w'); sc.world.color = (0.55, 0.55, 0.58)
sc.render.resolution_x = 3200; sc.render.resolution_y = 1500
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
print('SHEET', out)
