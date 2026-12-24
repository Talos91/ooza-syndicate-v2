"""LOW STRUCTURES (2026-12-24): Astra's low VatT4 / Laser / Juicer -> game copies. Her files are only read.
  python make.py prep  <models dir> <work>                 <work>/root/assets/kit3/{VatT4,Laser,Juicer}.glb: materials named, screen UVs 0..1, body on a palette
  (then tools/repaint/build.py, compose.py, sheets.py, write_glb.py run on <work>/root as for VatT1: see README.md here)
  python make.py check <models dir> <game root>            same triangles as hers? screen UVs 0..1 and upright?"""
import sys, os, json, struct, shutil, numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "repaint")); import glb
MODELS = ["VatT4", "Laser", "Juicer"]
MAT = dict(body="LOW_BODY_painted", rotor="LOW_BODY_painted", vat_glass="VAT_Glass_low", vat_goo="VAT_Goo_low", vat_neon="VAT_Neon_low", screen_face="Face_num_low")
PBR = dict(LOW_BODY_painted=dict(baseColorTexture=dict(index=0), metallicFactor=0, roughnessFactor=.6), VAT_Glass_low=dict(baseColorFactor=[.6, .75, .8, .08], metallicFactor=0, roughnessFactor=.1),
           VAT_Goo_low=dict(baseColorFactor=[1, .01, .407, 1], metallicFactor=0, roughnessFactor=.35), VAT_Neon_low=dict(baseColorFactor=[1, .01, .407, 1], metallicFactor=0), Face_num_low=dict(baseColorFactor=[0, 0, 0, 1], metallicFactor=0))

def read(p):
    b = open(p, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); k = struct.unpack('<I', b[20 + n:24 + n])[0]; return j, bytearray(b[28 + n:28 + n + k])

def screen_uv(P):
    """u along x, v down the glass (0 = its top edge), 0..1 over the whole face"""
    d = np.array([0, np.ptp(P[:, 1]), P[P[:, 1].argmax(), 2] - P[P[:, 1].argmin(), 2]]); t = P @ (d / np.linalg.norm(d)); x = P[:, 0]
    return np.stack([(x - x.min()) / np.ptp(x), (t.max() - t) / np.ptp(t)], 1)

def prep(src, work):
    out = f"{work}/root/assets/kit3"; os.makedirs(out, exist_ok=True)
    from PIL import Image; Image.new("RGB", (4, 4), (200, 150, 70)).save(out + "/palette.png")      # the stand-in paint makes small gold-coloured shells brass
    for M in MODELS:
        j, bn = read(f"{src}/low-{M}.glb"); names = list(dict.fromkeys(MAT.values()))
        j['materials'] = [dict(name=n, pbrMetallicRoughness=PBR[n], **(dict(alphaMode="BLEND") if 'Glass' in n else dict(emissiveFactor=[.8, .008, .326]) if 'Goo' in n or 'Neon' in n else {})) for n in names]
        j['images'] = [dict(uri="palette.png")]; j['textures'] = [dict(source=0)]
        for nd in j['nodes']:
            if 'mesh' not in nd: continue
            for p in j['meshes'][nd['mesh']]['primitives']:
                P = glb._acc(j, bytes(bn), p['attributes']['POSITION']).astype(float); uv = screen_uv(P) if nd['name'] == 'screen_face' else np.full((len(P), 2), .5)
                while len(bn) % 4: bn.append(0)
                a = uv.astype('<f4').tobytes(); j['bufferViews'].append(dict(buffer=0, byteOffset=len(bn), byteLength=len(a), target=34962)); bn += a
                j['accessors'].append(dict(bufferView=len(j['bufferViews']) - 1, componentType=5126, count=len(uv), type="VEC2")); p['attributes']['TEXCOORD_0'] = len(j['accessors']) - 1; p['material'] = names.index(MAT[nd['name']])
        while len(bn) % 4: bn.append(0)
        j['buffers'] = [dict(byteLength=len(bn))]; t = json.dumps(j).encode(); t += b' ' * (-len(t) % 4)
        open(f"{out}/{M}.glb", 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(t) + len(bn)) + struct.pack('<I', len(t)) + b'JSON' + t + struct.pack('<I', len(bn)) + b'BIN\0' + bytes(bn)); print("PREP", M)

def tris(p):
    j, bn = read(p); out = {}
    def go(i, m):
        nd = j['nodes'][i]; m = m @ glb._mat(nd)
        for q in j['meshes'][nd['mesh']]['primitives'] if 'mesh' in nd else []:
            P = glb._acc(j, bytes(bn), q['attributes']['POSITION']).astype(float) @ m[:3, :3].T + m[:3, 3]; I = glb._acc(j, bytes(bn), q['indices']).ravel() if 'indices' in q else np.arange(len(P)); out.setdefault(nd['name'], []).append(P[I].reshape(-1, 3, 3))
        for c in nd.get('children', []): go(c, m)
    for r in j['scenes'][j.get('scene', 0)]['nodes']: go(r, np.eye(4))
    return {k: np.concatenate(v) for k, v in out.items()}

def check(src, game):
    for M in MODELS:
        a, b = tris(f"{src}/low-{M}.glb"), tris(f"{game}/assets/low_structures/{M}.glb")
        for k in a:
            s = lambda T: np.array(sorted(map(tuple, T.mean(1).round(3)))); same = len(a[k]) == len(b[k]) and np.abs(s(a[k]) - s(b[k])).max() < .003
            print("CHECK", M, k, len(a[k]), "->", len(b[k]), "OK" if same else "DIFFERENT")
        g = next(g for g in glb.load(f"{game}/assets/low_structures/{M}.glb") if g['node'] == 'screen_face'); top = g['pos'][:, 1].argmax(); left = g['pos'][:, 0].argmin()
        print("CHECK", M, "screen uv", g['uv'].min(0).round(3), g['uv'].max(0).round(3), "top v %.2f left u %.2f" % (g['uv'][top, 1], g['uv'][left, 0]))

if __name__ == "__main__": dict(prep=prep, check=check)[sys.argv[1]](*sys.argv[2:])
