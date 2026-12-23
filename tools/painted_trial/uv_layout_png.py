"""Draw a GLB mesh's UV layout (TEXCOORD_0 triangles) as a 1024 PNG with PIL (no GPU needed).
python tools/painted_trial/uv_layout_png.py <glb> <mesh-name-prefix or ''> <out.png> [material-prefix]
Also prints how much of the used UV area is shared by more than one triangle (mirrored / stacked parts share paint)."""
import json, struct, sys
from PIL import Image, ImageDraw

path, prefix, out = sys.argv[1], sys.argv[2], sys.argv[3]
mat = sys.argv[4] if len(sys.argv) > 4 else ''
b = open(path, 'rb').read()
n = struct.unpack('<I', b[12:16])[0]
j = json.loads(b[20:20 + n])
binoff = 20 + n + 8
CT = {5126: ('f', 4), 5125: ('I', 4), 5123: ('H', 2), 5121: ('B', 1)}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def acc(i):
    a = j['accessors'][i]
    bv = j['bufferViews'][a['bufferView']]
    fmt, sz = CT[a['componentType']]
    nc = NC[a['type']]
    stride = bv.get('byteStride', sz * nc)
    off = binoff + bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    return [struct.unpack_from('<' + fmt * nc, b, off + k * stride) for k in range(a['count'])]


S = 1024
im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
tris = 0
cover = Image.new('I', (S, S), 0)
for node in j['nodes']:
    if 'mesh' not in node or not node.get('name', '').startswith(prefix):
        continue
    for p in j['meshes'][node['mesh']]['primitives']:
        if 'TEXCOORD_0' not in p['attributes']:
            continue
        if mat and not j['materials'][p['material']]['name'].startswith(mat):
            continue
        uv = acc(p['attributes']['TEXCOORD_0'])
        idx = [i[0] for i in acc(p['indices'])]
        for t in range(0, len(idx), 3):
            pts = [(uv[idx[t + k]][0] * S, uv[idx[t + k]][1] * S) for k in range(3)]
            d.polygon(pts, fill=(255, 255, 255, 40), outline=(255, 255, 255, 255))
            tris += 1
            x0, y0 = [max(0, int(min(q[k] for q in pts))) for k in (0, 1)]
            x1, y1 = [min(S, int(max(q[k] for q in pts)) + 2) for k in (0, 1)]
            if x1 > x0 and y1 > y0:
                c = Image.new('1', (x1 - x0, y1 - y0), 0)
                ImageDraw.Draw(c).polygon([(q[0] - x0, q[1] - y0) for q in pts], fill=1)
                box = cover.crop((x0, y0, x1, y1))
                cover.paste(box.point(lambda v: v * 1 + 1), (x0, y0), c)
im.save(out)
px = list(cover.getdata())
used = sum(v > 0 for v in px)
print("uv layout", out, tris, "tris; used %.0f%% of the map; %.0f%% of it shared by 3+ triangles" % (100 * used / len(px), 100 * sum(v > 2 for v in px) / max(used, 1)))
