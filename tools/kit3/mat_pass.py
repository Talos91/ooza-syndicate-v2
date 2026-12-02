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
