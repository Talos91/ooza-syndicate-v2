"""ARENA A batch 2 flat guides: python make_guides_b2.py <clone> <out folder> <sources folder>
G6 bark strip; G7-G10 = the UV layout of each shipped relay paint (one colour per part) over today's picture, 1024 px."""
import sys, json, struct, os, shutil, numpy as np
from PIL import Image, ImageDraw, ImageFont
C, T, S = sys.argv[1:4]; os.makedirs(S, exist_ok=True)
def F(s): return ImageFont.truetype('C:/Windows/Fonts/arial.ttf', s)
i = Image.new('RGB', (1024, 512), (44, 36, 33)); d = ImageDraw.Draw(i); m = 1024 / 12
for k in range(13): d.line((k * m, 0, k * m, 511), (84, 70, 62))
for k in range(7): d.line((0, k * m, 1023, k * m), (84, 70, 62))
d.rectangle((0, 0, 1023, 511), outline=(230, 220, 90), width=4)
for y, t in ((20, 'ROOT BARK: 1024 x 512 px = 12 m along the root x 6 m around it'), (56, 'loops on all 4 edges; left-right = along the root'), (92, 'thin roots use part of the height, so no single line may run the full length')): d.text((20, y), t, (240, 236, 220), F(25))
d.rectangle((60, 440, 60 + .3 * m, 440 + .3 * m), fill=(255, 120, 90)); d.text((100, 438), '0.3 m: nothing important may be thinner', (255, 160, 130), F(24)); i.save(T + '/G6-root-bark-guide-1024x512.png')
def load(f):
    d = open(f, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; return json.loads(d[20:20 + n]), d[28 + n:]
def acc(j, b, k):
    A = j['accessors'][k]; v = j['bufferViews'][A['bufferView']]; t = {5126: 'f4', 5123: 'u2', 5125: 'u4', 5121: 'u1'}[A['componentType']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[A['type']]; w = np.dtype(t).itemsize; st = v.get('byteStride', w * c); o = v.get('byteOffset', 0) + A.get('byteOffset', 0)
    r = np.stack([np.frombuffer(b, t, c, o + st * q) for q in range(A['count'])]).astype(float); return r / {5123: 65535., 5121: 255.}[A['componentType']] if A.get('normalized') else r
COL = [(90, 200, 230), (240, 180, 70), (150, 230, 120), (240, 120, 160), (170, 150, 250), (250, 240, 120), (120, 160, 240), (240, 140, 90), (130, 240, 220)]
for g, tex, files in ((7, 'rbpost', ('RelayRetract', 'RelaySwitch', 'RelayRotor')), (8, 'rbram', ('RelayRetract',)), (9, 'rbhex', ('RelaySwitch',)), (10, 'rbrot', ('RelayRotor',))):
    base = Image.open(C + '/assets/kit3/tex/%s_body_basecolor.png' % tex).convert('RGB'); im = Image.blend(base.resize((1024, 1024), Image.Resampling.LANCZOS), Image.new('RGB', (1024, 1024)), .35); o = Image.new('RGB', (1500, 1024), (22, 24, 28)); d = ImageDraw.Draw(im); L = ImageDraw.Draw(o); cov = Image.new('L', (1024, 1024)); cd = ImageDraw.Draw(cov); row = 0; out = []
    for f in files:
        j, b = load(C + '/assets/kit3/%s.glb' % f)
        for nd in j['nodes']:
            if 'mesh' not in nd: continue
            for p in j['meshes'][nd['mesh']]['primitives']:
                if tex not in j['materials'][p['material']]['name'].lower(): continue
                x = p['attributes']; tc = j['materials'][p['material']]['pbrMetallicRoughness'].get('baseColorTexture', {}).get('texCoord', 0); U = acc(j, b, x['TEXCOORD_%d' % tc]); I = acc(j, b, p['indices']).astype(int).reshape(-1, 3); c = COL[row % len(COL)]
                for q in U[I]: q = [tuple(v) for v in q * 1024]; d.polygon(q, outline=c); cd.polygon(q, fill=255)
                L.rectangle((1040, 120 + row * 40, 1064, 144 + row * 40), fill=c); L.text((1074, 122 + row * 40), '%s: %s (%d tris)' % (f, nd['name'], len(I)), (235, 235, 220), F(17)); row += 1; out.append((round(U.min(), 3), round(U.max(), 3)))
    o.paste(im, (0, 0)); L.text((1040, 20), 'G%d  %s' % (g, tex.upper()), (255, 210, 70), F(30)); L.text((1040, 62), "left: today's paint with the UV layout. LOCKED.", (235, 235, 220), F(20)); L.text((1040, 88), 'used area %.0f %% of the picture' % (np.asarray(cov).mean() / 2.55), (235, 235, 220), F(18))
    o.save(T + '/G%d-%s-paint-layout.png' % (g, tex)); print('G%d' % g, tex, 'parts', row, 'uv range', min(a for a, _ in out), max(a for _, a in out), 'cover %.1f' % (np.asarray(cov).mean() / 2.55))
    for a, n in (('%s_body_basecolor' % tex, 'colour'), ('SMALL_%s_body_metallic-SMALL_%s_body_roughness' % (tex.upper(), tex.upper()), 'metal-rough'), ('%s_body_normal' % tex, 'normal')): shutil.copyfile(C + '/assets/kit3/tex/%s.png' % a, S + '/%s-today-%s.png' % (tex, n))
