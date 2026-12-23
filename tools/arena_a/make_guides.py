"""ARENA A flat guides (PIL): python make_guides.py <clone> <production folder>"""
import sys, math, shutil, os
from PIL import Image, ImageDraw, ImageFont
C, P = sys.argv[1:3]; T = P + '/templates/'
def F(s): return ImageFont.truetype('C:/Windows/Fonts/arial.ttf', s)
def new(w, h, c=(24, 26, 30)): i = Image.new('RGB', (w, h), c); return i, ImageDraw.Draw(i)

# G1 goo tile: 1024 authored = 24 m of lake (512 shipped)
i, d = new(1024, 1024, (40, 44, 20)); m = 1024 / 24
for k in range(25):
    c = (110, 118, 60) if k % 4 == 0 else (62, 68, 34)
    d.line((k * m, 0, k * m, 1023), c); d.line((0, k * m, 1023, k * m), c)
d.rectangle((0, 0, 1023, 1023), outline=(230, 220, 90), width=4)
d.text((24, 20), 'GOO TILE: 1024 px = 24 m (grid 1 m, bold 4 m). Loops on all 4 edges.', (240, 240, 220), F(26))
d.ellipse((512 - 7.6 * m, 512 - 7.6 * m, 512 + 7.6 * m, 512 + 7.6 * m), outline=(90, 200, 230), width=3); d.text((512 - 150, 500), 'one platform, 15.2 m', (90, 200, 230), F(28))
d.rectangle((60, 900, 60 + .3 * m, 900 + .3 * m), fill=(255, 120, 90)); d.text((90, 890), '0.3 m = 3 px on a phone: nothing important may be thinner', (255, 160, 130), F(26)); i.save(T + 'G1-goo-tile-guide-1024.png')

# G2 sprites 4 x 2 cells of 256
i, d = new(1024, 512); names = ['bubble 1 forming', 'bubble 2 full', 'bubble 3 popping', 'bubble pair', 'ring small', 'ring wide', 'glint small', 'glint streak']
for k, n in enumerate(names):
    x, y = k % 4 * 256, k // 4 * 256; d.rectangle((x, y, x + 255, y + 255), outline=(120, 120, 60), width=2); d.rectangle((x + 16, y + 16, x + 239, y + 239), outline=(70, 90, 110))
    d.line((x + 118, y + 128, x + 138, y + 128), (230, 220, 90)); d.line((x + 128, y + 118, x + 128, y + 138), (230, 220, 90)); d.text((x + 24, y + 22), n, (230, 230, 210), F(22))
i.save(T + 'G2-goo-sprite-sheet-guide-1024x512.png')

# G3 rock tile: 1024 = 12 m; rock 0-70 %, root 70-100 %
i, d = new(1024, 1024, (38, 46, 58)); m = 1024 / 12
for k in range(13): d.line((k * m, 0, k * m, 1023), (70, 82, 98))
for k in range(13): d.line((0, k * m, 1023, k * m), (70, 82, 98))
d.rectangle((0, 717, 1023, 1023), fill=(30, 24, 22)); d.rectangle((0, 512, 1023, 716), fill=(52, 62, 76)); d.rectangle((0, 0, 1023, 1023), outline=(230, 220, 90), width=4)
for y, t in ((20, 'ROCK SIDE FACES: y 0-511 (6 m), loops left-right and up-down'), (530, 'ROCK TOP FACES: y 512-716 (2.4 m), loops left-right'), (736, 'ROOT BARK: y 717-1023, loops left-right along the root (batch 2: leave flat mid-grey)')): d.text((20, y), t, (235, 235, 220), F(26))
i.save(T + 'G3-rock-tile-guide-1024.png')

# G4 platform: 2048 x 1024
i, d = new(2048, 1024); r = 480
d.rectangle((0, 0, 1023, 1023), outline=(230, 220, 90), width=3); s = r / 7.6
def c(rad, **k): d.ellipse((512 - rad * s, 512 - rad * s, 512 + rad * s, 512 + rad * s), **k)
c(7.6, fill=(40, 120, 135)); c(6.9, fill=(58, 68, 86)); c(4.4, outline=(20, 20, 20), width=4)
for sx in (-1, 1):
    for sy in (-1, 1):
        x, y = 512 + sx * 3.44 * s, 512 + sy * 3.44 * s; d.ellipse((x - .74 * s, y - .74 * s, x + .74 * s, y + .74 * s), fill=(25, 25, 25), outline=(200, 160, 60), width=4)
d.text((330, 500), 'machine covers this circle (r 4.4 m)', (220, 220, 210), F(22)); d.text((350, 66), 'owner rim r 6.90-7.60', (255, 255, 255), F(22)); d.text((20, 984), 'DECK TOP: centre 512,512, r 480 px = 7.60 m. Up = far side of the board', (240, 240, 220), F(24))
d.rectangle((1024, 0, 2047, 511), fill=(48, 50, 56), outline=(230, 220, 90), width=3); d.text((1050, 16), 'SIDE: 1024 px = 45 degrees (5.97 m), repeats 8 times, loops left-right. Top edge = rim, bottom = underside edge', (240, 240, 220), F(19))
d.rectangle((1024 + 256, 110, 1024 + 768, 190), fill=(235, 235, 235)); d.text((1024 + 300, 136), 'LIGHT BLOCK, own mesh: keep clear', (20, 20, 20), F(24))
d.rectangle((1024, 512, 1535, 1023), fill=(36, 36, 40), outline=(230, 220, 90), width=3); d.text((1040, 530), 'UNDERSIDE (seen little)', (240, 240, 220), F(24))
d.rectangle((1536, 512, 1791, 767), fill=(30, 28, 24), outline=(230, 220, 90), width=3); d.text((1546, 530), 'PORT (x4 same)', (240, 240, 220), F(24)); d.text((1560, 800), 'free', (120, 120, 120), F(24))
i.save(T + 'G4-platform-paint-guide-2048x1024.png')

# G5 road trim over today's paint: 512 x 1024 shipped layout
b = Image.open(C + '/assets/kit3/tex/BK_trim_basecolor_512_rim.png').convert('RGB'); i = Image.new('RGB', (1024, 1024), (24, 26, 30)); i.paste(b, (0, 0)); d = ImageDraw.Draw(i)
H = 1024; vd = lambda y: (1 - (.01 + (y + 2.244) / 5.9)) * H; vw = lambda z: (1 - (.78 - z / 5.9)) * H
for y0, y1, t in ((vw(-1.25), vw(-.02), 'SIDE PLATE 1.23 m, used on both sides'), (vd(2.244), vd(1.68), 'edge kerb'), (vd(1.68), vd(1.36), 'LANE LINE (code draws it): plain, dark'), (vd(1.36), vd(-1.36), 'WALKING DECK 2.7 m: units stand here'), (vd(-1.36), vd(-1.68), 'LANE LINE (code draws it): plain, dark'), (vd(-1.68), vd(-2.244), 'edge kerb')):
    d.line((0, y0, 1023, y0), (255, 210, 70), 2); d.line((0, y1, 1023, y1), (255, 210, 70), 2); d.text((530, (y0 + y1) / 2 - 10), '%s  y %d-%d' % (t, y0, y1), (240, 240, 220), F(20))
for q in ((73, 599, 205, 649), (307, 599, 438, 649), (392, 69, 511, 156), (0, 69, 120, 156)): d.rectangle(q, outline=(90, 220, 240), width=3)
d.text((530, 610), 'blue boxes = the game lights these: flat, dark', (90, 220, 240), F(20)); d.text((530, 990), '512 px along the road = 3.84 m, loops left-right', (255, 210, 70), F(20)); i.save(T + 'G5-road-trim-guide.png')

S = P + '/sources/'
for a, n in (('PLATFORM_ATLAS_basecolor_rim', 'platform-today-colour'), ('PLATFORM_ATLAS_rimglow', 'platform-today-owner-rim-mask'), ('BK_trim_basecolor_512_rim', 'road-trim-today-colour'), ('BK_trim_mr_512_rim', 'road-trim-today-metal-rough')): shutil.copyfile(C + '/assets/kit3/tex/%s.png' % a, S + n + '.png')
for n in sorted(os.listdir(T)):
    if n.endswith('.png'): print(n, Image.open(T + n).size)
