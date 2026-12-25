"""GOO ROCKETS: Astra's Rocket_T1..T3 / Rocket_missile -> game copies (assets/rocket_battery). Her files are only read.
  python make.py check <models dir>            names, pivots, tilt, tubes, floors, triangles against ASTRA-PROMPT-rocket-battery-07
  python make.py prep  <models dir> <assets>   materials named for the game's seat / goo / screen slots (plain metal), screen UVs 0..1
  python make.py dummy <dir>                   stand-in files with the same names, to test the game code without her models"""
import sys, os, json, struct, numpy as np
H = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(H, "..", "repaint"), os.path.join(H, "..", "low_structures")]
import glb, importlib.util
_s = importlib.util.spec_from_file_location("low_make", os.path.join(H, "..", "low_structures", "make.py")); low = importlib.util.module_from_spec(_s); _s.loader.exec_module(low)
TUBES = dict(Rocket_T1=1, Rocket_T2=2, Rocket_T3=4); LIMIT = dict(Rocket_T1=4900, Rocket_T2=5500, Rocket_T3=6800, Rocket_missile=300)
METAL = dict(name="ROCKET_BODY", pbrMetallicRoughness=dict(baseColorFactor=[.045, .048, .055, 1], metallicFactor=.35, roughnessFactor=.45))
BLOCK = dict(name="ROCKET_BLOCK", pbrMetallicRoughness=dict(baseColorFactor=[.40, .13, .045, 1], metallicFactor=.35, roughnessFactor=.45))
LIVE = {n: dict(name=n, pbrMetallicRoughness=low.PBR[n], **(dict(alphaMode="BLEND") if "Glass" in n else dict(emissiveFactor=[.8, .008, .326]) if "Goo" in n or "Neon" in n else {})) for n in ("VAT_Glass_low", "VAT_Goo_low", "VAT_Neon_low", "Face_num_low")}
MATS = [METAL, BLOCK] + list(LIVE.values()); SLOT = dict(rack=1, vat_glass=2, vat_goo=3, vat_neon=4, screen_face=5)

def write(p, j, bn):
    while len(bn) % 4: bn.append(0)
    j['buffers'] = [dict(byteLength=len(bn))]; t = json.dumps(j).encode(); t += b' ' * (-len(t) % 4)
    open(p, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(t) + len(bn)) + struct.pack('<I', len(t)) + b'JSON' + t + struct.pack('<I', len(bn)) + b'BIN\0' + bytes(bn))

def add(j, bn, a, typ, target, **kw):
    while len(bn) % 4: bn.append(0)
    b = a.tobytes(); j['bufferViews'].append(dict(buffer=0, byteOffset=len(bn), byteLength=len(b), target=target)); bn += b
    j['accessors'].append(dict(bufferView=len(j['bufferViews']) - 1, componentType=5125 if a.dtype == np.uint32 else 5126, count=a.size if typ == "SCALAR" else len(a), type=typ, **kw)); return len(j['accessors']) - 1

def world(j):
    out = {}
    def go(i, m, up):
        nd = j['nodes'][i]; m = m @ glb._mat(nd); out[nd.get('name', str(i))] = (m, up, nd)
        for c in nd.get('children', []): go(c, m, nd.get('name'))
    for r in j['scenes'][j.get('scene', 0)]['nodes']: go(r, np.eye(4), None)
    return out

def check(src):
    bad = 0
    def say(ok, *a):
        nonlocal bad; bad += not ok; print("OK  " if ok else "BAD ", *a)
    for M in LIMIT:
        p = f"{src}/{M}.glb"
        if not os.path.exists(p): say(False, M, "missing"); continue
        j, bn = low.read(p); W = world(j); T = low.tris(p); n = sum(len(t) for t in T.values())
        say(n <= LIMIT[M], M, n, "triangles, limit", LIMIT[M])
        need = ["missile_body", "missile_glass", "missile_goo"] if M == "Rocket_missile" else ["body", "turret_yaw", "rack", "vat_glass", "vat_goo", "vat_neon", "screen_face"] + [f"{k}_{i}" for k in ("tube", "floor") for i in range(1, TUBES[M] + 1)]
        miss = [k for k in need if k not in W]; say(not miss, M, "parts", "all there" if not miss else f"missing {miss}")
        if M == "Rocket_missile" or miss:
            if M == "Rocket_missile":
                P = np.concatenate([t.reshape(-1, 3) for t in T.values()]); print("     size", np.ptp(P, 0).round(2), "nose y %.2f tail y %.2f" % (P[:, 1].max(), P[:, 1].min()))
            continue
        say(W['rack'][1] == 'turret_yaw' and all(W[f"tube_{i}"][1] == 'rack' for i in range(1, TUBES[M] + 1)), M, "turret_yaw > rack > tubes")
        y = W['turret_yaw'][0]; say(abs(y[0, 3]) < .02 and abs(y[2, 3] - .35) < .02, M, "turning axis at", y[:3, 3].round(2))
        for i in range(1, TUBES[M] + 1):
            t, f = W[f"tube_{i}"][0], W[f"floor_{i}"][0]; a = t[:3, 1] / np.linalg.norm(t[:3, 1]); d = t[:3, 3] - f[:3, 3]; along = d @ a
            say(abs(np.degrees(np.arcsin(a[1])) - 75) < .5 and a[2] > 0 and np.linalg.norm(d - a * along) < .03 and along > .5, M, f"tube_{i} tilt %.1f, floor %.2f m down, %.3f m off its axis" % (np.degrees(np.arcsin(a[1])), along, np.linalg.norm(d - a * along)))
        say(all('skin' not in v[2] for v in W.values()), M, "no skins"); P = np.concatenate([t.reshape(-1, 3) for t in T.values()]); print("     size", np.ptp(P, 0).round(2), "lowest", P[:, 1].min().round(2))
    print("CHECK", "ALL OK" if not bad else f"{bad} BAD"); return bad

def prep(src, dst):
    os.makedirs(dst, exist_ok=True)
    for M in LIMIT:
        j, bn = low.read(f"{src}/{M}.glb"); j['materials'] = MATS; j.pop('images', 0); j.pop('textures', 0); j.pop('samplers', 0)
        for k in ('accessors', 'bufferViews'): j.setdefault(k, [])
        for nd in j['nodes']:
            if 'mesh' not in nd: continue
            for p in j['meshes'][nd['mesh']]['primitives']:
                p['material'] = SLOT.get(nd['name'], 0)
                if nd['name'] == 'screen_face':
                    P = glb._acc(j, bytes(bn), p['attributes']['POSITION']).astype(float); p['attributes']['TEXCOORD_0'] = add(j, bn, low.screen_uv(P).astype('<f4'), "VEC2", 34962)
                if nd['name'] == 'rack':                                  # the open tubes are dark inside
                    P = glb._acc(j, bytes(bn), p['attributes']['POSITION']).astype(float); C = np.ones((len(P), 4), '<f4'); n = glb._acc(j, bytes(bn), p['attributes']['NORMAL']).astype(float)
                    for c in nd.get('children', []):
                        if j['nodes'][c].get('name', '').startswith('tube_'):
                            t = glb._mat(j['nodes'][c]); a = t[:3, 1] / np.linalg.norm(t[:3, 1]); d = P - t[:3, 3]; al = d @ a; r = d - al[:, None] * a; q = np.linalg.norm(r, axis=1)
                            C[(q < .83) & (al < -.02) & (((n * r).sum(1) < -.3 * q) | (n @ a > .9))] = (.06, .06, .07, 1)
                    p['attributes']['COLOR_0'] = add(j, bn, C, "VEC4", 34962); print("     dark tube corners", int((C[:, 0] < 1).sum()), "of", len(P))
        write(f"{dst}/{M}.glb", j, bn); print("PREP", M)

def dummy(dst):
    os.makedirs(dst, exist_ok=True)
    def lathe(prof, n=16, at=(0, 0, 0)):                       # closed profile (r, y) turned round Y, flat normals
        V = np.array([[(r * np.cos(2 * np.pi * k / n), y, r * np.sin(2 * np.pi * k / n)) for k in range(n)] for r, y in prof]); T = []
        for i in range(len(prof) - 1):
            for k in range(n):
                a, b, c, d = V[i, k], V[i, (k + 1) % n], V[i + 1, (k + 1) % n], V[i + 1, k]
                if prof[i][0] > 0: T.append((a, c, b))
                if prof[i + 1][0] > 0: T.append((a, d, c))
        return np.array(T) + np.array(at)
    def box(s, at):
        c = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]) * s + at
        return np.array([[c[i] for i in t] for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)) for t in ((q[0], q[1], q[2]), (q[0], q[2], q[3]))])
    def save(name, parts):                                    # name -> (parent, translation, x turn, triangles or None)
        j = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[], accessors=[], bufferViews=[]); bn = bytearray(); ix = {}
        for k, (up, t, rx, T) in parts.items():
            nd = dict(name=k, translation=list(map(float, t)), rotation=[float(np.sin(rx / 2)), 0, 0, float(np.cos(rx / 2))]); ix[k] = len(j['nodes']); j['nodes'].append(nd)
            if T is not None:
                N = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9; P = T.reshape(-1, 3).astype('<f4')
                j['meshes'].append(dict(name=k, primitives=[dict(attributes=dict(POSITION=add(j, bn, P, "VEC3", 34962, min=P.min(0).tolist(), max=P.max(0).tolist()), NORMAL=add(j, bn, np.repeat(N, 3, 0).astype('<f4'), "VEC3", 34962)), indices=add(j, bn, np.arange(len(P), dtype=np.uint32), "SCALAR", 34963))])); nd['mesh'] = len(j['meshes']) - 1
            if up: j['nodes'][ix[up]].setdefault('children', []).append(ix[k])
            else: j['scenes'][0]['nodes'].append(ix[k])
        write(f"{dst}/{name}.glb", j, bn)
    tilt = np.radians(15)
    for M, seats, w, dep, ax in (("Rocket_T1", [(0, 0)], (2.64, 2.64), 1.4, 4.6), ("Rocket_T2", [(-1.1, 0), (1.1, 0)], (4.84, 2.64), 1.8, 4.95), ("Rocket_T3", [(-1.1, -1.1), (1.1, -1.1), (-1.1, 1.1), (1.1, 1.1)], (4.6, 4.6), 2.0, 5.2)):
        top = .75; bed = top - dep + .08; rack = [box(np.array([w[0], .08, w[1]]), (0, bed - .04, 0))]
        for x, z in seats: rack.append(lathe([(1.08, bed), (1.08, top), (.8, top), (.8, bed), (0, bed)], 16, (x, 0, z)))
        vats = [(-2.4, -1.6), (2.4, -1.6)]; s = .628; c = np.array([0, 1.9, 3.4]); u = np.array([0, np.cos(s), -np.sin(s)]) * 1.0; X = np.array([2.15, 0, 0]); q = [c - X - u * 1.5, c + X - u * 1.5, c + X + u * 1.5, c - X + u * 1.5]
        P = dict(body=(None, (0, 0, 0), 0, np.concatenate([box(np.array([2, 1.6, 3]), (0, .8, 0)), lathe([(0, 0), (.6, 0), (.6, 3.5), (0, 3.5)], 16, (0, 0, .35))] + [lathe([(0, 0), (1.25, 0), (1.25, 1.2), (0, 1.2)], 16, (x, 0, z)) for x, z in vats])),
                 vat_glass=(None, (0, 0, 0), 0, np.concatenate([lathe([(0, 1.2), (1.2, 1.2), (1.2, 2.5), (0, 2.6)], 16, (x, 0, z)) for x, z in vats])), vat_goo=(None, (0, 0, 0), 0, np.concatenate([lathe([(0, 1.25), (1.1, 1.25), (1.1, 2.3), (0, 2.3)], 16, (x, 0, z)) for x, z in vats])),
                 vat_neon=(None, (0, 0, 0), 0, np.concatenate([lathe([(1.2, 1.18), (1.28, 1.18), (1.28, 1.26), (1.2, 1.26)], 16, (x, 0, z)) for x, z in vats])), screen_face=(None, (0, 0, 0), 0, np.array([[q[0], q[1], q[2]], [q[0], q[2], q[3]]])),
                 turret_yaw=(None, (0, 3.7, .35), 0, np.concatenate([box(np.array([w[0] + .6, .15, .9]), (0, 0, 0))] + [box(np.array([.2, ax - 3.6, .7]), (e * (w[0] / 2 + .2), (ax - 3.7) / 2, 0)) for e in (-1, 1)])), rack=("turret_yaw", (0, ax - 3.7, 0), tilt, np.concatenate(rack)))
        for i, (x, z) in enumerate(seats, 1): P[f"tube_{i}"] = ("rack", (x, top, z), 0, None); P[f"floor_{i}"] = ("rack", (x, bed, z), 0, None)
        save(M, P)
    save("Rocket_missile", dict(missile_body=(None, (0, 0, 0), 0, lathe([(0, -1.45), (.4, -1.45), (.68, -.9), (.68, -.6), (0, -.6)], 12)), missile_goo=(None, (0, 0, 0), 0, lathe([(0, -.55), (.62, -.55), (.62, .1), (.45, .4), (0, .55)], 12)), missile_glass=(None, (0, 0, 0), 0, lathe([(.7, -.6), (.7, 0)], 12))))
    print("DUMMY", dst)

if __name__ == "__main__":
    r = dict(prep=prep, check=check, dummy=dummy)[sys.argv[1]](*sys.argv[2:]); sys.exit(1 if r else 0)
