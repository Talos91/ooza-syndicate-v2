"""KIT3 MATERIAL PASS (0.30.6 mat-0306): the one place the painted kit's game materials are fixed, after make_kit3.py,
bridgekit_import.py and bake_conveyor.py have written the game copies. Derivatives only: it rewrites the JSON chunk of the GLBs
in assets/kit3 and assets/kit3conv (the game copies), never the designer's exports in Models/2.0. Idempotent (each GLB records
asset.extras.ooze_mat_pass; a GLB already at this version is skipped). Run it after any of those generators.

1. UV SET (texture loss, Step A of mat-0306): the vats T1-T4 and the Drill paint their body on TEXCOORD_1 (texCoord 1).
   Godot's StandardMaterial3D samples every texture with UV (= TEXCOORD_0) and ignores texCoord, so in game those bodies
   showed the wrong part of their atlas (VatT1 body: mean RGB 33/29/20, gold 10 % of samples, instead of 111/94/61 and 39 %).
   Fix: a primitive whose material takes every texture from texCoord 1 gets TEXCOORD_0 <-> TEXCOORD_1 swapped, and its
   material's texCoord set to 0.
2. METAL (Daniele 2026-12-02 "Yes, start it": less metallic, gold kept): the r8 paint is black + gold METAL (metallicFactor 1
   times a metallic map up to 255). The phone renderer has no sky to reflect, so metal shows ~no diffuse = black bodies, pale gold.
   Every material with metallicFactor > METAL_K gets METAL_K (the map still shapes it: gold trim stays more metallic than the
   black paint). Neon / goo / glass are already 0 and stay as they are. Roughness is left as painted (ROUGH_K multiplies it).
3. PADS (Daniele 2026-12-02 on the 0.30.6 shots: "vat T2 empty platforms yellow, must be greyish, consistent with T1"):
   the designer painted the tops of VatT2's four empty pads gold (86 % gold samples on its own UV set) where VatT1's are
   dark steel; T1 and T2 share the pad geometry. Fix: VatT2's pad-top triangles (flat, facing up, 0.8-1.35 m over its
   base, off the centre line) get VatT1's texels for the same triangles (base colour and metal-rough map, barycentric
   transfer), written to DERIVATIVE PNGs (<name>_pads.png next to the game copies) that VatT2.glb then points to. The
   original game copies and the designer's exports stay as they are. Own marker asset.extras.ooze_pad_pass.
usage: python tools/kit3/mat_pass.py [glb dirs ... = assets/kit3 assets/kit3conv]
"""
import glob, json, os, struct, sys

PASS = "mat-0306 v1"
METAL_K = 0.3          # metallicFactor cap (the designer exported 1.0); 0 = all paint, 1 = the old look
ROUGH_K = 1.0          # roughnessFactor multiplier on textured materials (1 = as painted)
TEX_KEYS = ("baseColorTexture", "metallicRoughnessTexture")


def read_glb(fp):
    b = open(fp, "rb").read()
    assert b[:4] == b"glTF", fp
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[20 + n:]          # rest = the BIN chunk header + bytes, kept as they are


def write_glb(fp, j, rest):
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    with open(fp, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + len(rest)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js); f.write(rest)


def tex_refs(m):
    p = m.get("pbrMetallicRoughness", {})
    refs = [p[k] for k in TEX_KEYS if k in p]
    refs += [m[k] for k in ("normalTexture", "emissiveTexture", "occlusionTexture") if k in m]
    return refs


PADS = {"VatT2.glb": "VatT1.glb"}   # target -> donor (same pad geometry)
PAD_PASS = "pads-0306 v1"


def _acc(j, b, i):
    import numpy as np
    a = j["accessors"][i]; bv = j["bufferViews"][a["bufferView"]]
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a["componentType"]]
    return np.frombuffer(b, dt, count=a["count"] * n, offset=8 + bv.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], n)


def _body(j, b):
    """(material, triangle positions, triangle UV0s) of the painted body primitive."""
    for me in j["meshes"]:
        for pr in me["primitives"]:
            m = j["materials"][pr["material"]]
            if "BODY" in m["name"] and "baseColorTexture" in m.get("pbrMetallicRoughness", {}):
                idx = _acc(j, b, pr["indices"]).reshape(-1, 3)
                return m, _acc(j, b, pr["attributes"]["POSITION"])[idx], _acc(j, b, pr["attributes"]["TEXCOORD_0"])[idx]
    raise ValueError("no painted body")


def _pad_tris(P):
    import numpy as np
    n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    c = P.mean(1); ylo = P[:, :, 1].min()
    return (n[:, 1] > 0.95) & (c[:, 1] > ylo + 0.8) & (c[:, 1] < ylo + 1.35) & (np.abs(c[:, 0]) > 1.0)


def pad_pass(fp, donor_fp):
    import numpy as np
    from PIL import Image
    j, rest = read_glb(fp)
    ex = j.setdefault("asset", {}).setdefault("extras", {})
    if ex.get("ooze_pad_pass") == PAD_PASS:
        return None
    jd, restd = read_glb(donor_fp)
    m, P, UV = _body(j, rest)
    md, Pd, UVd = _body(jd, restd)
    sel = np.nonzero(_pad_tris(P))[0]
    c = P.mean(1) - [0, P[:, :, 1].min(), 0]        # measured from each body's base (the bodies sit at their own heights)
    cd = Pd.mean(1) - [0, Pd[:, :, 1].min(), 0]
    Pr = P - [0, P[:, :, 1].min(), 0]
    Pdr = Pd - [0, Pd[:, :, 1].min(), 0]
    dsel = np.nonzero(_pad_tris(Pd))[0]
    pairs = []
    for t in sel:                                   # the donor's triangle at the same place; else (T2 splits a few pad tops
        k = int(np.argmin(np.linalg.norm(cd - c[t], axis=1)))   # differently) the donor's nearest pad-top triangle,
        pairs.append((t, k if np.linalg.norm(cd[k] - c[t]) < 0.01 else -1))   # read per pixel by its plan position
    texdir = os.path.dirname(fp)
    done = []
    for key in TEX_KEYS:
        ti = m["pbrMetallicRoughness"][key]["index"]; tid = md["pbrMetallicRoughness"][key]["index"]
        img = j["images"][j["textures"][ti]["source"]]; imgd = jd["images"][jd["textures"][tid]["source"]]
        src = img["uri"]
        base = src[:-len("_pads.png")] + ".png" if src.endswith("_pads.png") else src
        a = np.asarray(Image.open(os.path.join(texdir, base)).convert("RGBA")).copy()
        dimg = Image.open(os.path.join(os.path.dirname(donor_fp), imgd["uri"])).convert("RGBA")
        H, W = a.shape[:2]
        dimg = dimg.resize((W, H), Image.BILINEAR) if dimg.size != (W, H) else dimg
        da = np.asarray(dimg)
        for t, k in pairs:
            q = UV[t] * [W, H]                        # target triangle in pixels
            x0, y0 = np.floor(q.min(0) - 1).astype(int); x1, y1 = np.ceil(q.max(0) + 1).astype(int)
            xs, ys = np.meshgrid(np.arange(max(x0, 0), min(x1, W)), np.arange(max(y0, 0), min(y1, H)))
            px = np.stack([xs.ravel() + 0.5, ys.ravel() + 0.5], 1)
            T = np.array([q[1] - q[0], q[2] - q[0]]).T
            if abs(np.linalg.det(T)) < 1e-9:
                continue
            l12 = np.linalg.solve(T, (px - q[0]).T).T
            w = np.column_stack([1 - l12.sum(1), l12])
            inside = (w > -0.08).all(1)               # a pixel of overlap so the seams do not show the old gold
            w = w[inside]; pxi = px[inside].astype(int)
            if k >= 0:
                uvd = w @ UVd[k]
            else:
                p3 = w @ Pr[t]                        # each pixel's point on the pad, then the donor pad triangle under it
                kk = dsel[np.argmin(np.linalg.norm(cd[dsel][None, :, [0, 2]] - p3[:, None, [0, 2]], axis=2), axis=1)]
                A = Pdr[kk][:, :, [0, 2]]
                M = np.stack([A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]], 2)
                l = np.linalg.solve(M + np.eye(2) * 1e-9, (p3[:, [0, 2]] - A[:, 0])[:, :, None])[:, :, 0]
                wd = np.clip(np.column_stack([1 - l.sum(1), l]), 0, None)
                wd /= np.maximum(wd.sum(1), 1e-9)[:, None]
                uvd = np.einsum("ij,ijk->ik", wd, UVd[kk])
            sx = np.clip((uvd[:, 0] * W).astype(int), 0, W - 1); sy = np.clip((uvd[:, 1] * H).astype(int), 0, H - 1)
            a[pxi[:, 1], pxi[:, 0]] = da[sy, sx]
        out = base[:-4] + "_pads.png"
        Image.fromarray(a).save(os.path.join(texdir, out))
        img["uri"] = out
        done.append(out)
    ex["ooze_pad_pass"] = PAD_PASS
    write_glb(fp, j, rest)
    return sum(1 for _, k in pairs if k >= 0), len(sel), done


def pass_glb(fp):
    j, rest = read_glb(fp)
    ex = j.setdefault("asset", {}).setdefault("extras", {})
    if ex.get("ooze_mat_pass") == PASS:
        return None
    mats = j.get("materials", [])
    uv1 = {i for i, m in enumerate(mats) if tex_refs(m) and all(r.get("texCoord", 0) == 1 for r in tex_refs(m))}
    swapped = 0
    for me in j.get("meshes", []):
        for pr in me["primitives"]:
            a = pr["attributes"]
            if pr.get("material") in uv1 and "TEXCOORD_1" in a:
                a["TEXCOORD_0"], a["TEXCOORD_1"] = a["TEXCOORD_1"], a.get("TEXCOORD_0", a["TEXCOORD_1"])
                swapped += 1
    for i in uv1:
        for r in tex_refs(mats[i]):
            r["texCoord"] = 0
    metal = 0
    for m in mats:
        p = m.setdefault("pbrMetallicRoughness", {})
        if p.get("metallicFactor", 1.0) > METAL_K:
            p["metallicFactor"] = METAL_K
            metal += 1
        if ROUGH_K != 1.0 and "metallicRoughnessTexture" in p:
            p["roughnessFactor"] = min(1.0, p.get("roughnessFactor", 1.0) * ROUGH_K)
    ex["ooze_mat_pass"] = PASS
    write_glb(fp, j, rest)
    return swapped, len(uv1), metal


if __name__ == "__main__":
    here = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    dirs = sys.argv[1:] or [os.path.join(here, "assets", "kit3"), os.path.join(here, "assets", "kit3conv")]
    for d in dirs:
        for fp in sorted(glob.glob(os.path.join(d, "*.glb"))):
            r = pass_glb(fp)
            print("%-28s %s" % (os.path.basename(fp), "already" if r is None else
                                "uv-swapped prims %d (mats %d), metal capped %d" % r))
        for tgt, donor in PADS.items():                # after the UV swap: both GLBs read their paint on TEXCOORD_0
            if os.path.exists(os.path.join(d, tgt)) and os.path.exists(os.path.join(d, donor)):
                r = pad_pass(os.path.join(d, tgt), os.path.join(d, donor))
                print("%-28s %s" % (tgt, "pads already" if r is None else "pads %d/%d triangles from %s -> %s" % (r[0], r[1], donor, r[2])))
