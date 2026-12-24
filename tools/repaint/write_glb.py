"""python write_glb.py <game root> <work dir> <out dir> <model...>: the kit3 GLB again with ONE painted surface per node on the new layout.
Same nodes, triangles, positions and normals; every other surface is copied; no pictures inside (Repaint binds the paint)."""
import sys, os, json, struct, numpy as np
sys.path.insert(0, os.path.dirname(__file__)); import glb
R, W, O = sys.argv[1:4]; os.makedirs(O, exist_ok=True)
for M in sys.argv[4:]:
    src = f"{R}/assets/kit3/{M}.glb"; b = open(src, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n])
    prims = glb.load(src); uv = np.load(f"{W}/{M}_uv.npz")['uv']; bin_ = bytearray(); acc, bv = [], []
    def put(a, typ, target, mm=False):
        while len(bin_) % 4: bin_.append(0)
        bv.append(dict(buffer=0, byteOffset=len(bin_), byteLength=a.nbytes, target=target)); bin_.extend(a.tobytes())
        d = dict(bufferView=len(bv) - 1, componentType={'f4': 5126, 'u2': 5123, 'u4': 5125}[a.dtype.str[1:]], count=len(a) if typ != 'SCALAR' else a.size, type=typ)
        if mm: d['min'], d['max'] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
        acc.append(d); return len(acc) - 1
    def prim(P, N, U, I, mat):
        at = dict(POSITION=put(P.astype('<f4'), 'VEC3', 34962, True), NORMAL=put(N.astype('<f4'), 'VEC3', 34962))
        if U is not None: at['TEXCOORD_0'] = put(U.astype('<f4'), 'VEC2', 34962)
        return dict(attributes=at, indices=put(I.ravel().astype('<u2' if len(P) < 65536 else '<u4'), 'SCALAR', 34963), material=mat)
    mats, mid = [dict(name="RP_BODY_" + M, doubleSided=False)], {}
    def mat(name):
        if name not in mid:
            m = dict(next(x for x in j['materials'] if x['name'] == name)); m.pop('emissiveTexture', None); m.pop('normalTexture', None)
            m['pbrMetallicRoughness'] = {k: v for k, v in m.get('pbrMetallicRoughness', {}).items() if 'Texture' not in k}; mats.append(m); mid[name] = len(mats) - 1
        return mid[name]
    k, bynode, tri = 0, {}, 0
    for g in prims:
        e = bynode.setdefault(g['node'], dict(paint=[], rest=[]))
        if glb.painted(g): e['paint'].append((g['lpos'][g['idx']], g['lnrm'][g['idx']], uv[k:k + len(g['idx'])])); k += len(g['idx'])
        else: e['rest'].append(prim(g['lpos'], g['lnrm'], g['uv'], g['idx'], mat(g['mat'])))
    meshes = []
    for nd in j['nodes']:
        nd.pop('extras', None)
        if 'mesh' not in nd: continue
        e = bynode[nd['name']]; ps = []
        if e['paint']:
            P, N, U = (np.concatenate([p[i] for p in e['paint']]).reshape(-1, 3 if i < 2 else 2) for i in range(3)); tri += len(P) // 3
            q, first, inv = np.unique(np.concatenate([P.round(5), N.round(3), U.round(6)], 1), axis=0, return_index=True, return_inverse=True); ps.append(prim(P[first], N[first], U[first], inv.reshape(-1, 3), 0))
        meshes.append(dict(name=nd['name'], primitives=ps + e['rest'])); nd['mesh'] = len(meshes) - 1
    out = dict(asset=dict(version="2.0", generator="repaint/write_glb.py"), scene=0, scenes=[dict(nodes=j['scenes'][j.get('scene', 0)]['nodes'])], nodes=j['nodes'], meshes=meshes, materials=mats, accessors=acc, bufferViews=bv,
               buffers=[dict(byteLength=len(bin_))], extensionsUsed=['KHR_materials_emissive_strength', 'KHR_materials_specular'])
    t = json.dumps(out).encode(); t += b' ' * (-len(t) % 4); bin_ += b'\0' * (-len(bin_) % 4)
    open(f"{O}/{M}.glb", 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(t) + len(bin_)) + struct.pack('<I', len(t)) + b'JSON' + t + struct.pack('<I', len(bin_)) + b'BIN\0' + bytes(bin_))
    new = glb.load(f"{O}/{M}.glb"); A = np.concatenate([g['pos'][g['idx']] for g in prims]); B = np.concatenate([g['pos'][g['idx']] for g in new])
    same = np.abs(np.sort(A.round(3).reshape(len(A), -1), 0) - np.sort(B.round(3).reshape(len(B), -1), 0)).max() if len(A) == len(B) else -1
    print(M, "triangles", len(A), "->", len(B), "largest position difference", same, "surfaces", len(prims), "->", len(new), "bytes", os.path.getsize(src), "->", os.path.getsize(f"{O}/{M}.glb"))
