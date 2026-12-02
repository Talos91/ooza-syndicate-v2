"""Point the baked conveyor GLBs (tools/kit3/bake_conveyor.py) at the shared kit3 textures instead of storing images.

usage: python tools/kit3/conveyor_uris.py [dir = assets/kit3conv] [tex rel = ../kit3/tex]
Every image is matched BY NAME to an existing assets/kit3/tex/<name>.png (the r1 belt's three maps, already in the game
since 0.30.4); a missing match is an error. The binary chunk is repacked without the image bytes.
"""
import json, os, struct, sys, glob

d = sys.argv[1] if len(sys.argv) > 1 else 'assets/kit3conv'
rel = sys.argv[2] if len(sys.argv) > 2 else '../kit3/tex'


def read_glb(path):
    b = open(path, 'rb').read()
    assert b[:4] == b'glTF'
    jl = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + jl])
    o = 20 + jl
    bl = struct.unpack('<I', b[o:o + 4])[0]
    return j, b[o + 8:o + 8 + bl]


def write_glb(path, j, bin_):
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * (-len(js) % 4)
    bin_ += b'\0' * (-len(bin_) % 4)
    total = 12 + 8 + len(js) + 8 + len(bin_)
    with open(path, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, total))
        f.write(struct.pack('<II', len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack('<II', len(bin_), 0x004E4942)); f.write(bin_)


tex_dir = os.path.normpath(os.path.join(d, rel))
for p in sorted(glob.glob(os.path.join(d, '*.glb'))):
    j, bin_ = read_glb(p)
    bvs = j['bufferViews']
    img_views = set()
    for im in j.get('images', []):
        name = im.get('name')
        assert name and os.path.exists(os.path.join(tex_dir, name + '.png')), (p, name)
        if 'bufferView' in im:
            img_views.add(im.pop('bufferView'))
        im.pop('mimeType', None)
        im['uri'] = '%s/%s.png' % (rel, name)
    remap, nb = {}, bytearray()
    for i, bv in enumerate(bvs):
        if i in img_views:
            continue
        nb += b'\0' * (-len(nb) % 4)
        o = bv.get('byteOffset', 0)
        chunk = bin_[o:o + bv['byteLength']]
        bv['byteOffset'] = len(nb)
        nb += chunk
        remap[i] = len(remap)
    j['bufferViews'] = [bv for i, bv in enumerate(bvs) if i not in img_views]
    for acc in j.get('accessors', []):
        if 'bufferView' in acc:
            acc['bufferView'] = remap[acc['bufferView']]
    j['buffers'][0]['byteLength'] = len(nb)
    write_glb(p, j, bytes(nb))
    print('%-28s %7d B  images %s' % (os.path.basename(p), os.path.getsize(p), [im['uri'] for im in j.get('images', [])]))
# 0.30.6 mat-0306: the material pass (metal cap) on the conveyor pieces just written
import subprocess
subprocess.check_call([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mat_pass.py'), d])
