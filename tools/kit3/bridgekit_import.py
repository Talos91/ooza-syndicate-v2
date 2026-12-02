# BRIDGE KIT r2 -> game (0.30.5; Daniele 2026-12-01 "Yes, port it").
# Derivatives only: the designer's originals in Models/2.0/bridge-kit-r1 are never written.
#  1. the trim at 512 px (512x1024, lossless PNG): assets/kit3/tex/BK_trim_basecolor_512.png and BK_trim_mr_512.png (glTF
#     metallic-roughness: G roughness, B metallic) from the r2 landing GLB's own 1k images (the trim baked from the painted v11
#     bridge, the same painting as the r8 Bridge).
#  2. the L / T landings as assets/kit3/BK_LandingL.glb / BK_LandingT.glb: the r2 export's mesh, its embedded images swapped
#     for URIs to the shared 512 trim (one texture set for the landings and every swept piece of scripts/bridge_kit.gd).
# usage: python tools/kit3/bridgekit_import.py "<Models/2.0>"
import io, json, os, struct, sys
from PIL import Image

MODELS = sys.argv[1]
SRC = os.path.join(MODELS, "bridge-kit-r1", "export-r2")
HERE = os.path.dirname(os.path.abspath(__file__))
KIT3 = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "kit3"))
TEX = os.path.join(KIT3, "tex")
SIZE = (512, 1024)
TEX_NAMES = {"basecolor": "BK_trim_basecolor_512.png", "mr": "BK_trim_mr_512.png"}


def read_glb(fp):
    b = open(fp, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    o = 20 + n
    bn = struct.unpack("<I", b[o:o + 4])[0]
    return j, b[o + 8:o + 8 + bn]


def write_glb(fp, j, binc):
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * ((4 - len(js) % 4) % 4)
    binc += b"\0" * ((4 - len(binc) % 4) % 4)
    total = 12 + 8 + len(js) + 8 + len(binc)
    with open(fp, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(js), 0x4E4F534A)); f.write(js)
        f.write(struct.pack("<II", len(binc), 0x004E4942)); f.write(binc)


def main():
    assert os.path.isdir(KIT3), KIT3
    made = []
    for piece in ("L", "T"):
        src = os.path.join(SRC, f"OOZE3_BridgeKit_Landing{piece}_r2_1k.glb")
        j, binc = read_glb(src)
        # 1. the trim, once (both landings embed the same two images)
        for im in j["images"]:
            bv = j["bufferViews"][im["bufferView"]]
            data = binc[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
            key = "basecolor" if "basecolor" in im["name"] else "mr"
            out = os.path.join(TEX, TEX_NAMES[key])
            if not os.path.exists(out):
                img = Image.open(io.BytesIO(data)).convert("RGB")
                img.resize(SIZE, Image.LANCZOS).save(out, optimize=True)
                made.append(out)
        # 2. the landing: geometry buffer views only, images by URI
        keep = sorted({j["accessors"][i]["bufferView"] for i in range(len(j["accessors"]))})
        new_bin = b""
        remap = {}
        views = []
        for old in keep:
            bv = dict(j["bufferViews"][old])
            data = binc[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]]
            new_bin += b"\0" * ((4 - len(new_bin) % 4) % 4)
            bv["byteOffset"] = len(new_bin)
            new_bin += data
            remap[old] = len(views)
            views.append(bv)
        for a in j["accessors"]:
            a["bufferView"] = remap[a["bufferView"]]
        j["bufferViews"] = views
        j["buffers"] = [{"byteLength": len(new_bin) + (4 - len(new_bin) % 4) % 4}]
        for im in j["images"]:
            key = "basecolor" if "basecolor" in im["name"] else "mr"
            for k in ("bufferView", "mimeType"):
                im.pop(k, None)
            im["uri"] = "tex/" + TEX_NAMES[key]
            im["name"] = TEX_NAMES[key][:-4]
        dst = os.path.join(KIT3, f"BK_Landing{piece}.glb")
        write_glb(dst, j, new_bin)
        made.append(dst)
    for fp in made:
        print("WROTE", fp, os.path.getsize(fp))


main()
# 0.30.6 mat-0306: the material pass (metal cap) on the landings just written
import subprocess
subprocess.check_call([sys.executable, os.path.join(HERE, "mat_pass.py"), KIT3])
