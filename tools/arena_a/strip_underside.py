"""The old jet nozzles / legs under the platforms go (Daniele 2026-12-28). New files, the originals stay:
  assets/arena_a/platform.glb      -> platform-v2.glb           four nozzles + the middle cone (every plain platform, relays too)
  assets/kit/Platform_Rotation.glb -> Platform_Rotation_v2.glb  legs, hub and cross braces (the turning relay)
Everything that stays keeps every vertex, normal and UV. Each file is then looked at from straight below on a 5 cm grid: where the
old one was closed, the new one must be closed by a face that looks down.
    python tools/arena_a/strip_underside.py            (from Game/2.0)
"""
import json, struct
import numpy as np
CT = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def strip(src, dst, node, weld_m, drop):
    b = open(src, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j, bn = json.loads(b[20:20 + n]), b[28 + n:]

    def acc(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        assert "byteStride" not in v and "sparse" not in a
        return np.frombuffer(bn, CT[a["componentType"]], a["count"] * NC[a["type"]], v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, NC[a["type"]])

    new = {i: acc(i) for i in range(len(j["accessors"]))}
    prims = j["meshes"][next(x for x in j["nodes"] if x["name"] == node)["mesh"]]["primitives"]
    tris = [new[p["attributes"]["POSITION"]][new[p["indices"]].ravel().astype(int)].reshape(-1, 3, 3) for p in prims]
    T = np.concatenate(tris)
    weld = {}
    ids = np.array([[weld.setdefault(tuple(np.round(v / weld_m).astype(int)), len(weld)) for v in t] for t in T])
    up = list(range(len(weld)))

    def root(a):
        while up[a] != a:
            up[a] = up[up[a]]
            a = up[a]
        return a

    for t in ids:
        for q in t[1:]:
            up[root(q)] = root(t[0])
    part = np.array([root(t[0]) for t in ids])
    keep = np.ones(len(T), bool)
    for p in set(part):
        q = T[part == p].reshape(-1, 3)
        r = np.hypot(q[:, 0], q[:, 2])
        if drop(q[:, 1].min(), q[:, 1].max(), r.min(), r.max()):
            keep[part == p] = False
    check(T, T[keep], src)
    at = 0
    for p, tr in zip(prims, tris):
        k = keep[at:at + len(tr)]
        at += len(tr)
        ix = new[p["indices"]].reshape(-1, 3)[k]
        used = np.unique(ix)
        to = np.full(len(new[p["attributes"]["POSITION"]]), -1)
        to[used] = np.arange(len(used))
        for a in p["attributes"].values():
            new[a] = new[a][used]
        new[p["indices"]] = to[ix.astype(int)].reshape(-1, 1).astype(new[p["indices"]].dtype)
    out, views = b"", []
    for i, a in enumerate(j["accessors"]):
        d = new[i].tobytes()
        v = {"buffer": 0, "byteOffset": len(out), "byteLength": len(d)}
        if "target" in j["bufferViews"][a["bufferView"]]:
            v["target"] = j["bufferViews"][a["bufferView"]]["target"]
        views.append(v)
        a.update(bufferView=i, count=len(new[i]))
        a.pop("byteOffset", None)
        if "min" in a:
            a["min"], a["max"] = [float(x) for x in new[i].min(0)], [float(x) for x in new[i].max(0)]
        out += d + b"\0" * (-len(d) % 4)
    assert not j.get("images"), "pictures inside: copy their views too"
    j["bufferViews"], j["buffers"] = views, [{"byteLength": len(out)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    open(dst, "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(js) + len(out)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(out), b"BIN\0") + out)
    print("%s: %d -> %d tris, lowest point %.2f -> %.2f m, %d -> %d B" % (dst, len(T), keep.sum(), T[:, :, 1].min(), T[keep][:, :, 1].min(), len(b), 28 + len(js) + len(out)))


def below(T, g):
    """The first face met from straight below at each grid point: its height, and whether it looks down."""
    y, down = np.full(g.shape[:2], np.inf), np.zeros(g.shape[:2], bool)
    nn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    for t, m in zip(T, nn):
        if abs(m[1]) < 1e-9:
            continue
        a, b, c = t[:, [0, 2]]
        lo, hi = t[:, [0, 2]].min(0), t[:, [0, 2]].max(0)
        i0, i1 = np.searchsorted(g[:, 0, 0], [lo[0], hi[0]])
        k0, k1 = np.searchsorted(g[0, :, 1], [lo[1], hi[1]])
        if i0 == i1 or k0 == k1:
            continue
        p = g[i0:i1, k0:k1]
        d = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        u = ((p[..., 0] - a[0]) * (c[1] - a[1]) - (p[..., 1] - a[1]) * (c[0] - a[0])) / d
        v = ((b[0] - a[0]) * (p[..., 1] - a[1]) - (b[1] - a[1]) * (p[..., 0] - a[0])) / d
        h = t[0, 1] + u * (t[1, 1] - t[0, 1]) + v * (t[2, 1] - t[0, 1])
        hit = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (h < y[i0:i1, k0:k1])
        y[i0:i1, k0:k1][hit] = h[hit]
        down[i0:i1, k0:k1][hit] = m[1] < 0
    return y, down


def check(old, new, name):
    s = np.arange(-7.6, 7.6, 0.05) + 0.0123
    g = np.stack(np.meshgrid(s, s, indexing="ij"), -1)
    (y0, d0), (y1, d1) = below(old, g), below(new, g)
    closed = np.isfinite(y0)
    print("%s from below: %d points covered before, %d after; first face looks up at %d before, %d after" % (name, closed.sum(), np.isfinite(y1).sum(), (closed & ~d0).sum(), (np.isfinite(y1) & ~d1).sum()))
    lost = closed & (~np.isfinite(y1) | (d0 & ~d1))
    r = np.hypot(g[..., 0], g[..., 1])
    print("   new openings: %d%s" % (lost.sum(), " at radius %.2f..%.2f" % (r[lost].min(), r[lost].max()) if lost.any() else ""))


strip("assets/arena_a/platform.glb", "assets/arena_a/platform-v2.glb", "Platform_BODY", 0.001, lambda lo, hi, r0, r1: lo < -2.0)
# the legs' and the hub's top lids lie inside the ring over them: they go too
strip("assets/kit/Platform_Rotation.glb", "assets/kit/Platform_Rotation_v2.glb", "Platform_Rotation", 0.01,
        lambda lo, hi, r0, r1: lo < -1.53 or (lo > -1.42 and hi < -1.38 and 4.5 < r0 and r1 < 5.3) or (lo > -1.47 and hi < -1.43 and r1 < 1.52))
