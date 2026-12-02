"""Build the game copy of the painted structures (export r8 + relays r1) into assets/kit3/ (0.30.4, Daniele 2026-12-01 "Yes, import").

- Reads the designer GLBs (never changed): Models/2.0/export-r8/OOZE3_<piece>_r8_1k.glb and
  Models/2.0/export-relays-r1/OOZE3_<piece>_r1_1k.glb.
- Every embedded image is halved (1024 -> 512, Lanczos; the 616x400 screen digits -> 308x200), exactly as the
  2026-12-01 texture test sheet (References/Ooze Syndicate structures r8/texture-test 2026-12-01) that Daniele approved,
  and written ONCE per identical source image to assets/kit3/tex/<name>.png (the GLBs embed the same pipe / steel /
  body maps many times). The GLB then points at tex/<name>.png (external uri) and carries no image bytes.
- Output: assets/kit3/<piece>.glb (e.g. VatT1.glb, GooGatling_T2.glb, RelayRetract.glb).
usage: python tools/kit3/make_kit3.py "<Models/2.0 dir>" [out dir = assets/kit3]
"""
import hashlib, io, json, os, re, struct, sys, glob
from PIL import Image

src_root = sys.argv[1]
out = sys.argv[2] if len(sys.argv) > 2 else 'assets/kit3'
os.makedirs(os.path.join(out, 'tex'), exist_ok=True)
srcs = sorted(glob.glob(os.path.join(src_root, 'export-r8', 'OOZE3_*_r8_1k.glb'))) + \
       sorted(glob.glob(os.path.join(src_root, 'export-relays-r1', 'OOZE3_*_r1_1k.glb')))
by_hash = {}      # md5 of the source image bytes -> tex file name
names = set()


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


tex_bytes = 0
for p in srcs:
    piece = re.sub(r'^OOZE3_(.+)_r\d_1k\.glb$', r'\1', os.path.basename(p))
    j, bin_ = read_glb(p)
    bvs = j['bufferViews']
    img_views = set()
    for im in j.get('images', []):
        bv = bvs[im['bufferView']]
        data = bin_[bv.get('byteOffset', 0):bv.get('byteOffset', 0) + bv['byteLength']]
        h = hashlib.md5(data).hexdigest()
        if h not in by_hash:
            base = re.sub(r'[^A-Za-z0-9_-]+', '_', im.get('name') or h)[:72]
            n, k = base, 2
            while n in names:
                n = '%s_%d' % (base, k); k += 1
            names.add(n)
            img = Image.open(io.BytesIO(data)); img.load()
            img = img.resize((max(1, img.width // 2), max(1, img.height // 2)), Image.LANCZOS)
            fn = os.path.join(out, 'tex', n + '.png')
            img.save(fn, optimize=True)
            tex_bytes += os.path.getsize(fn)
            by_hash[h] = n
        img_views.add(im['bufferView'])
        im.pop('bufferView'); im.pop('mimeType', None)
        im['uri'] = 'tex/%s.png' % by_hash[h]
    # repack the binary chunk without the image views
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
    # Godot's materials sample UV and UV2 only; TEXCOORD_2+ become CUSTOM arrays that a mesh rebuild from surface_get_arrays
    # cannot take (test_map_batch_swap, 0.30.4): leave them out (their accessors stay, unused)
    for m in j.get('meshes', []):
        for pr in m['primitives']:
            for k in [k for k in pr['attributes'] if k.startswith('TEXCOORD_') and int(k[9:]) >= 2]:
                del pr['attributes'][k]
    for a in j.get('accessors', []):
        if 'bufferView' in a:
            a['bufferView'] = remap[a['bufferView']]
        sp = a.get('sparse')
        if sp:
            sp['indices']['bufferView'] = remap[sp['indices']['bufferView']]
            sp['values']['bufferView'] = remap[sp['values']['bufferView']]
    j['buffers'] = [{'byteLength': len(nb) + (-len(nb) % 4)}]
    dst = os.path.join(out, piece + '.glb')
    write_glb(dst, j, bytes(nb))
    print('%-22s %6.2f MB  images %d' % (piece, os.path.getsize(dst) / 1e6, len(j.get('images', []))))
print('unique textures %d, %.2f MB of PNG at 512' % (len(by_hash), tex_bytes / 1e6))
# 0.30.6 mat-0306: the material pass (UV set of the vat / drill paint, metal cap) runs on every game copy written above
import subprocess
subprocess.check_call([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mat_pass.py'), out])
