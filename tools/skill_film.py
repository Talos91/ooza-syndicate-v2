"""Films the skill clips of ARMIES' skill sheet and makes their files.
  python tools/skill_film.py film <skill id>... | all     film, draw the hand, encode: web/clips/<id>.mp4 + assets/ui/clips/<id>.webp (the still)
  python tools/skill_film.py make <skill id>... | all     the files again from the kept film (a new hand, another quality)
  python tools/skill_film.py test <skill id>...           a few frames of each, one sheet; nothing is written into the game
Options: --films=<folder> (default ../skill-films: the full-size frames, outside the repo)  --wt=<worktree whose game is filmed> (default this one)
  --hand=<folder with point-1-glow.png ... press-3-lights.png> (default the Overseer's hand in References)
The scenes are in tests/skill_film.gd. Filming waits its turn in the one-game queue, on the hidden desktop, without sound. Needs pip pillow imageio-ffmpeg."""
import glob, json, os, re, subprocess, sys, tempfile
from concurrent.futures import ProcessPoolExecutor
from PIL import Image, ImageChops, ImageDraw
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))).replace("\\", "/")
OPT = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a); ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]
FILMS = OPT.get("films", os.path.dirname(HERE) + "/skill-films").replace("\\", "/"); WT = OPT.get("wt", HERE).replace("\\", "/")
GODOT = "C:/Users/itisf/projects/Ooze Syndicate/Tools/Godot"; HAND = OPT.get("hand", "C:/Users/itisf/projects/Ooze Syndicate/References/Art direction 2027-01 - overseer hand/stand-in")
SCENES = re.findall(r'^\t"(\w+)": \{', open(HERE + "/tests/skill_film.gd", encoding="utf-8").read(), re.M)
LATER = ["overdrive", "relay_aegis", "pivot"]; TIP = (0.1706, 0.1365); TALL = 175      # not filmed yet; the claw tip in the hand's picture; the hand's height in the clip
W, H, FADE, FOLD = 960, 540, 12, 30                # picture, loop fade in frames, frames per second


def shoot(ids, every):
    """Inside the queue: one Godot after another."""
    for i in ids:
        out = "%s/%s%s" % (FILMS, "test-" if every > 1 else "", i); os.makedirs(out, exist_ok=True); [os.remove(f) for f in glob.glob(out + "/f-*.jpg")]
        app = tempfile.mkdtemp(prefix="skill-film-"); log = out + "/godot.log"
        env = dict(os.environ, APPDATA=app, LOCALAPPDATA=app, HD_PS=GODOT + "/hd.ps1", HD_EXE=GODOT + "/Godot_v4.6.1-stable_win64.exe", HD_CWD=WT,
                   HD_ARGS="--path . --audio-driver Dummy --log-file %s --rendering-method gl_compatibility --fixed-fps 30 --resolution 1920x1080 -s %s/tests/skill_film.gd -- --mobile --pt-height=390 "
                           "--no-telemetry --no-account skill=%s out=%s every=%d" % (log, HERE, i, out, every))
        r = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", "& $env:HD_PS -Exe $env:HD_EXE -Cwd $env:HD_CWD -Args2 $env:HD_ARGS -TimeoutSec 120"], env=env, capture_output=True, text=True)
        t = open(log, encoding="utf-8", errors="replace").read() if os.path.exists(log) else ""
        print(i, r.stdout.strip().replace("\n", " "), "|", " | ".join(l[:260] for l in t.splitlines() if re.match(r"CAST|FILMED|STUCK|SCRIPT ERROR|.*Parse Error", l)), flush=True)


def finger(im, f, hand, colour):
    """The hand and its tap ring. f = [x, y of the picture 0..1, seconds since the tap]."""
    k = f[2]; x, y = f[0] * W, f[1] * H
    if k >= -0.03:                                 # two rings run out from the tap
        big = Image.new("RGBA", (W * 2, H * 2)); d = ImageDraw.Draw(big)
        for late in (0.0, 0.12):
            a = (k - late) / 0.4
            if 0 <= a < 1: r = 2 * (12 + 34 * a); d.ellipse([2 * x - r, 2 * y - r, 2 * x + r, 2 * y + r], outline=colour + (int(255 * (1 - a)),), width=7)
        im.alpha_composite(big.resize((W, H), Image.LANCZOS))
    away = max(0.0, -k - 0.08) / 0.42; up = max(0.0, k - 0.25) / 0.2   # it comes from below, presses, lifts
    a = 1.0 - min(1.0, away) ** 2 if k < 0 else 1.0 - min(1.0, up); h = hand["press" if -0.05 < k < 0.2 else "point"]
    if a < 1: h = h.copy(); h.putalpha(h.getchannel("A").point(lambda v: int(v * a)))
    im.alpha_composite(h, (max(0, int(x - TIP[0] * h.width)), max(0, int(y - TIP[1] * h.height + away * 46))))


def the_hand(colour):
    """Both poses: the glow and the lights take the player's colour, the hand keeps its own."""
    out = {}
    for pose in ("point", "press"):
        whole = None
        for part in ("1-glow", "2-hand", "3-lights"):
            p = Image.open("%s/%s-%s.png" % (HAND, pose, part)).convert("RGBA")
            if part != "2-hand": p = ImageChops.multiply(p, Image.new("RGBA", p.size, colour + (255,)))
            whole = p if whole is None else Image.alpha_composite(whole, p)
        out[pose] = whole.resize((round(whole.width * TALL / whole.height), TALL), Image.LANCZOS)
    return out


def cut(ims, cuts):
    """Leaves the seconds from..to of each cut out (units that only walk), with a short blend."""
    for a, b in reversed([(round(x * 30), round(y * 30)) for x, y in cuts]): ims = ims[:a] + [Image.blend(ims[a + k], ims[b + k], (k + 1) / 9) for k in range(8)] + ims[b + 8:]
    return ims


def make(i, sheet_only=False):
    import imageio_ffmpeg
    src = "%s/%s%s" % (FILMS, "test-" if sheet_only else "", i); j = json.load(open(src + "/film.json")); files = sorted(glob.glob(src + "/f-*.jpg"))
    colour = tuple(int(j["colour"][c:c + 2], 16) for c in (0, 2, 4)); hand = the_hand(colour)

    def frame(f):
        n = int(f[-8:-4]); im = Image.open(f).convert("RGBA").resize((W, H), Image.LANCZOS)
        if j["finger"][n]: finger(im, j["finger"][n], hand, colour)
        return im.convert("RGB")
    if sheet_only:
        S = Image.new("RGB", (5 * 484, 3 * 274), (16, 18, 22))
        for n, f in enumerate(files[:15]): S.paste(frame(f).resize((480, 270), Image.LANCZOS), (n % 5 * 484, n // 5 * 274))
        S.save(src + "/sheet.png"); return i + " " + src + "/sheet.png"
    ims = [frame(f) for f in files]; assert len(ims) == j["frames"], "%s: %d frames of %d" % (i, len(ims), j["frames"])
    still = ims[round(j["still"] * 30)]; ims = cut(ims, j["cut"]); loop = ims[FADE:]; n = len(loop)          # the end fades into what comes before the start: no jump
    for k in range(FADE): loop[n - FADE + k] = Image.blend(loop[n - FADE + k], ims[k], (k + 1) / (FADE + 1))
    os.makedirs(HERE + "/web/clips", exist_ok=True); os.makedirs(HERE + "/assets/ui/clips", exist_ok=True); dst = "%s/web/clips/%s.mp4" % (HERE, i)
    for crf in range(25, 36):                      # under 1 MB each
        p = subprocess.Popen([imageio_ffmpeg.get_ffmpeg_exe(), "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W, H), "-r", "30", "-i", "-", "-an", "-vf",
                              "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p", "-c:v", "libx264", "-profile:v", "main", "-preset", "slow", "-crf", str(crf), "-threads", "2",
                              "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-color_range", "tv", "-movflags", "+faststart", dst], stdin=subprocess.PIPE)
        for im in loop: p.stdin.write(im.tobytes())
        p.stdin.close(); assert p.wait() == 0
        if os.path.getsize(dst) < 1_000_000: break
    still.resize((480, 270), Image.LANCZOS).save("%s/assets/ui/clips/%s.webp" % (HERE, i), quality=80, method=6)
    imp = "%s/assets/ui/clips/%s.webp.import" % (HERE, i)
    if not os.path.exists(imp): open(imp, "w", newline="\n").write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://assets/ui/clips/%s.webp"\n\n[params]\n\ncompress/mode=1\ncompress/lossy_quality=0.6\nmipmaps/generate=false\ndetect_3d/compress_to=1\n' % i)
    diff = lambda a, b: sum(ImageChops.difference(a, b).convert("L").resize((96, 54)).getdata()) / 5184
    return "%-14s %.2f s  crf %d  %7d B  seam %.2f (usual step %.2f)" % (i, n / 30, crf, os.path.getsize(dst), diff(loop[-1], loop[0]), max(diff(loop[k], loop[k + 1]) for k in range(0, 15)))


if __name__ == "__main__":
    what, ids = ARGS[0], ARGS[1:]
    if ids == ["all"]: ids = [s for s in SCENES]
    bad = [i for i in ids if i not in SCENES]; assert ids and not bad, "no scene for %s; there are: %s" % (bad, " ".join(SCENES))
    if what == "_shoot": shoot(ids, int(OPT["every"])); sys.exit()
    if what in ("film", "test"):
        for k in range(0, len(ids), 8):            # turns of a few minutes, so the other workers get theirs
            subprocess.run([sys.executable, GODOT + "/one_game.py", "skill-film", "--", sys.executable, os.path.abspath(__file__), "_shoot", *ids[k:k + 8], "--every=%d" % (12 if what == "test" else 1), "--films=" + FILMS, "--wt=" + WT])
    with ProcessPoolExecutor(4) as pool:
        for r in pool.map(make, ids, [what == "test"] * len(ids)): print(r, flush=True)
    if what != "test":
        mp4 = glob.glob(HERE + "/web/clips/*.mp4"); print("%d clips, %.2f MB together" % (len(mp4), sum(map(os.path.getsize, mp4)) / 1e6))
