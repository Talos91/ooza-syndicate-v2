"""SOUND PASS round 4 (Daniele 2026-12-28: "won t we want maybe a couple of them being cute voices of the goo"): the goo speaks.

    python tools/sound/voices.py <OGG web folder> <demo_sounds> <out.html> <log.jsonl> <from s> <title> [...]

A little mouth by script (no recorded person, no speech engine): a buzzing tone whose overtones follow the shape of the mouth from
vowel to vowel, plus breath and a wet gurgle. Three characters; every moment has two or three takes that alternate.
"""
import html
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

import mix
import round3 as r3
import styles
from round3 import S16, SR, T, filt, lay, put

V = {"a": (850, 1300, 2700), "A": (720, 1750, 2600), "e": (480, 2050, 2800), "i": (300, 2500, 3200), "o": (500, 880, 2500), "u": (330, 750, 2300), "m": (260, 1000, 2100)}
OPEN = {"a": 1.0, "A": 1.0, "e": 0.85, "i": 0.7, "o": 0.9, "u": 0.7, "m": 0.35}


def say(points, base=500.0, size=1.45, d=None, gurgle=0.3, shake=0.0, breath=0.05, seed=1, tilt=0.6, soft=0.006, tune=False):
    """points: [(time s, vowel, semitones over base, loudness 0..1, breath 0..1)], glided between. size: small mouth = high number."""
    rng = np.random.default_rng(seed)
    d = d or points[-1][0] + 0.02
    n = len(T(d))
    t = T(d)
    pt = np.array([p[0] for p in points])
    ease = lambda ys: np.interp(t, pt, ys)
    semi = ease([p[2] for p in points])
    slow = np.interp(t, np.arange(0, d + 0.05, 0.05), rng.uniform(-1, 1, len(np.arange(0, d + 0.05, 0.05))))
    semi = semi + 0.22 * slow + 0.25 * np.sin(2 * np.pi * 5.8 * t) * np.clip(t / 0.25, 0, 1) + shake * np.sin(2 * np.pi * 9 * t)
    if tune:                                                      # sing: step to the notes of C minor (base must be a C), a short slide between
        scale = np.array([o * 12 + k for o in range(-2, 3) for k in (0, 2, 3, 5, 7, 8, 10)])
        raw = ease([p[2] for p in points])
        snap = scale[np.abs(raw[:, None] - scale).argmin(1)].astype(float)
        k = int(0.03 * SR)
        snap = np.convolve(np.pad(snap, (k, k), "edge"), np.hanning(k) / np.hanning(k).sum(), "same")[k:-k]
        semi = snap + 0.18 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.2, 0, 1)
    f = base * 2 ** (semi / 12)
    ph = 2 * np.pi * np.cumsum(f) / SR
    g = 1 + 0.12 * gurgle * np.sin(2 * np.pi * np.cumsum(17 + 6 * slow) / SR)        # the mouth is wet: its shape wobbles
    F = [ease([V[p[1]][k] for p in points]) * size * (g if k < 2 else 1) for k in range(3)]
    bw = [85 * size, 110 * size, 190 * size]
    gain = (1.0, 0.75, 0.4)
    curve = lambda fr: sum(a / np.sqrt(1 + ((fr - c) / b) ** 2) ** 1.5 for a, c, b in zip(gain, F, bw)) + 0.012
    x = np.zeros(n)
    for h in range(1, int(11000 / f.min()) + 1):
        fr = h * f
        x += np.sin(ph * h + 0.3 * h) * h ** -tilt * curve(fr) * (fr < 11000)
    amp = ease([p[3] * OPEN[p[1]] for p in points]) * (1 - 0.35 * gurgle * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(21 + 7 * slow) / SR)))
    x = x / (np.abs(x).max() + 1e-9) * amp
    nz = rng.standard_normal(n)                                                       # breath through the same mouth
    air = filt(nz, 700 * size, 5200 * size) * ease([p[4] for p in points]) * 0.10 + filt(nz, 1500) * breath * 0.05 * amp
    x = np.tanh(1.5 * (x + air))
    k = int(soft * SR)
    x[:k] *= np.linspace(0, 1, k)
    k = int(max(0.018, 1.5 * soft) * SR)
    x[-k:] *= np.linspace(1, 0, k)
    return x


def lip(d=0.018, seed=2):
    """A wet lip pop (p, b)."""
    n = len(T(d))
    return filt(np.random.default_rng(seed).standard_normal(n), 400, 3500) * np.linspace(1, 0, n) ** 2 * 0.8


# what the goo says: (time, vowel, semitones, loudness, breath)
LINES = {
    "attack": [("uh-oh!", [(0, "a", 5, 0, 0), (.02, "a", 6, 1, 0), (.10, "a", 5, .9, 0), (.13, "a", 4, 0, 0), (.21, "o", 1, 0, 0), (.24, "o", 2, 1, 0), (.36, "o", 0, .9, 0), (.50, "u", -2, 0, 0)]),
               ("eep!", [(0, "i", 5, 0, 0), (.02, "i", 9, 1, 0), (.09, "i", 13, 1, 0), (.17, "i", 12, 0, 0), (.22, "i", 7, 0, 0), (.24, "i", 11, .9, 0), (.32, "i", 15, 1, 0), (.42, "i", 13, 0, 0)]),
               ("hey!", [(0, "e", 3, 0, 1), (.05, "e", 4, .3, .8), (.09, "e", 8, 1, 0), (.2, "e", 7, 1, 0), (.32, "i", 3, 0, 0)])],
    "lost": [("aww...", [(0, "a", 5, 0, .3), (.05, "a", 6, 1, 0), (.25, "o", 4, .9, 0), (.55, "o", 0, .7, 0), (.85, "u", -5, 0, 0)]),
             ("oh nooo", [(0, "o", 4, 0, 0), (.03, "o", 5, 1, 0), (.14, "u", 4, .8, 0), (.19, "m", 2, .7, 0), (.26, "m", 2, .7, 0), (.31, "o", 3, 1, 0), (.6, "o", -1, .8, 0), (.95, "u", -6, 0, 0)]),
             ("blub", [(0, "u", 6, 0, 0), (.03, "a", 5, 1, 0), (.18, "o", 1, .8, 0), (.24, "u", 0, 0, 0), (.28, "a", 2, .8, 0), (.42, "o", -3, .6, 0), (.48, "u", -4, 0, 0), (.52, "a", -2, .6, 0), (.72, "u", -9, 0, 0)])],
    "capture": [("woo-hoo!", [(0, "u", 0, 0, 0), (.03, "u", 2, .9, 0), (.17, "u", 4, 1, 0), (.21, "u", 5, .1, 1), (.27, "u", 8, .2, 1), (.31, "u", 12, 1, 0), (.46, "u", 13, 1, 0), (.62, "u", 7, 0, 0)]),
                ("yay!", [(0, "i", 3, 0, 0), (.03, "i", 4, .8, 0), (.12, "A", 9, 1, 0), (.28, "e", 11, 1, 0), (.48, "i", 7, 0, 0)]),
                ("wheee!", [(0, "u", 0, 0, 0), (.04, "u", 2, .9, .3), (.14, "i", 7, 1, .2), (.38, "i", 14, 1, 0), (.55, "i", 12, 0, 0)])],
    "skill": [("hup!", [(0, "a", 2, 0, 1), (.05, "a", 4, .4, .8), (.08, "a", 9, 1, 0), (.15, "a", 11, .9, 0), (.18, "u", 11, 0, 0)]),
              ("ha!", [(0, "a", 5, 0, 1), (.05, "a", 6, .3, 1), (.08, "a", 10, 1, .1), (.18, "a", 8, .8, .1), (.28, "a", 3, 0, .4)])],
    "ready": [("ooh!", [(0, "u", 2, 0, 0), (.04, "u", 3, .9, 0), (.18, "o", 7, 1, 0), (.32, "u", 11, 0, 0)]),
              ("mm-hm!", [(0, "m", 2, 0, 0), (.03, "m", 3, 1, 0), (.12, "m", 2, .9, 0), (.16, "m", 4, 0, .3), (.2, "m", 8, 1, 0), (.34, "m", 10, 0, 0)])],
    "leaving": [("whoa-oa-oah!", [(0, "u", 0, 0, 0), (.05, "o", 3, 1, 0), (.22, "a", 7, 1, 0), (.36, "o", 4, .8, 0), (.52, "a", 9, 1, 0), (.66, "o", 6, .8, 0), (.84, "a", 12, 1, 0), (1.1, "u", 10, 0, 0)])],
    "rotor": [("woooaaah", [(0, "u", -3, 0, 0), (.15, "u", 0, .8, 0), (.5, "o", 5, 1, 0), (.95, "a", 10, 1, 0), (1.35, "o", 3, .9, 0), (1.75, "u", -4, 0, 0)])],
    "gooket": [("pew pew pew", None)],
    "win": [("yaaay! woo-hoo!", [(0, "i", 3, 0, 0), (.04, "i", 4, .8, 0), (.14, "A", 9, 1, 0), (.42, "e", 12, 1, 0), (.58, "i", 9, 0, 0), (.68, "u", 2, 0, 0), (.72, "u", 4, 1, 0), (.86, "u", 7, 1, 0), (.9, "u", 7, .1, 1), (.97, "u", 14, 1, 0), (1.25, "u", 16, 1, 0), (1.5, "u", 9, 0, 0)])],
}


def one(line, who, seed, **how):
    base, size, slow, gurgle = who
    if line is None:                                              # pew pew pew
        d = 0.0
        out = np.zeros(int(0.75 * SR))
        for i in range(3):
            p = say([(0, "i", 12 - i, 0, .5), (.015, "i", 13 - i, 1, .3), (.07, "e", 7 - i, 1, 0), (.17 * slow, "u", -3 - i, 0, 0)], base, size, None, gurgle, seed=seed + i, **how)
            for y, at, g in ((lip(seed=i), 0, .7), (p, 0.012, .9)):
                k = int((i * S16 * 1.35 + at) * SR)
                out[k:k + len(y)] += g * y
        return out
    return say([(t * slow, v, s, a, b) for t, v, s, a, b in line], base, size, None, gurgle, shake=0.7 if len(line) > 20 else 0.0, seed=seed, **how)


def baby(line, seed=1):
    """One small blob."""
    x = one(line, (470, 1.5, 1.0, 0.45), seed)
    return np.stack([x, x], 1)


def softer(line, seed=1):
    """The same blob, rounder: duller overtones, more breath, no hard start."""
    x = filt(one(line, (440, 1.42, 1.08, 0.3), seed, tilt=1.15, soft=0.022, breath=0.5), None, 5000)
    return np.stack([x, x], 1)


def singer(line, seed=1):
    """The same blob, singing: every line steps through the notes of C minor, the soundtrack's key."""
    x = one(line, (523.25, 1.5, 1.12, 0.2), seed, tilt=0.8, soft=0.010, tune=True)
    return np.stack([x, x], 1)


def crowd(line, seed=1):
    """A handful of blobs together, never quite at the same time, spread left to right: your army reacts."""
    out = None
    for i, (b, s, at, pan) in enumerate(((523, 1.55, 0, .5), (392, 1.3, .025, .15), (622, 1.7, .045, .85), (466, 1.42, .06, .3), (330, 1.15, .035, .7))):
        x = one(line, (b, s, 1 + 0.03 * (i - 2), 0.4), seed + 11 * i)
        if out is None:
            out = np.zeros((int(len(x) * 1.12) + int(0.1 * SR), 2))
        put(out, x[:, None] * np.sqrt([1 - pan, pan]), at, 0.6)
    return out


def big(line, seed=1):
    """One big slow belly of a blob."""
    x = one(line, (175, 0.92, 1.25, 0.75), seed)
    return np.stack([x, x], 1)


CAST = (("baby", "NOW", "The one you heard", baby, 0.0), ("softer", "SOFTER", "Rounder and quieter", softer, -4.0), ("singer", "SINGING", "On the notes of the music", singer, -2.0))   # last: dB on its voice
IN_MATCH = ("attack", "lost", "capture", "ready", "win")         # the moments that get a voice in the sample matches; the rest stays goo


VOICE_GAP = 8.0      # s: the goo speaks at most this often; in between the same moment is plain goo


# Round 5 (Daniele: "the bass in the back of the voice is too in your face and covers the music too much ... fit without making the
# music more silent and overpowering it"): the lows belong to the music, the music is never turned down.
GOO_LOW = 260        # Hz: goo without a voice starts here (order 4: the thump is gone, its slap stays)
UNDER_LOW = 500      # Hz: goo under a voice, only its wet top ...
UNDER_LEN = 0.30     # s ... and only this long
UNDER = 0.22         # its level under the voice
VOICE_LOW = 220      # Hz: the voice
MATCH_DB = -12.5     # dB on every sound in the match (was -5)


def thin(x, lo, length=None):
    x = filt(x, lo, order=4)
    if length:
        x = x[:int(length * SR)].copy()
        k = int(0.15 * SR)
        x[-k:] *= np.linspace(1, 0, k)[:, None]
    return x


def clean(x, d=-15):
    x = filt(x, VOICE_LOW, 12000, order=4)
    x = x * (10 ** (d / 20) / r3.loud(x))
    lim = 10 ** (-1 / 20)
    x = lim * np.tanh(x / lim)
    k = int(0.02 * SR)
    x[-k:] *= np.linspace(1, 0, k)[:, None]
    return x


def main(folder, demo, out, *matches):
    styles.DEMO = demo
    with ThreadPoolExecutor(4) as pool:
        cache = os.path.join(os.path.dirname(os.path.abspath(demo)), "goo.npz")
        if not os.path.exists(cache) or os.path.getmtime(cache) < os.path.getmtime(r3.__file__):
            np.savez(cache, **{k: r3.finish(x) for k, x in r3.goo_moments(r3.Track(folder)).items()})
        vox = {(c[0], k, i): pool.submit(c[3], line, 3 + 7 * i) for c in CAST for k, takes in LINES.items() for i, (_, line) in enumerate(takes)}
        goo = dict(np.load(cache))
        vox = {k: clean(v.result()) for k, v in vox.items()}
    body = {k: 0.8 * thin(x, GOO_LOW) for k, x in goo.items()}
    under = {k: thin(x, UNDER_LOW, UNDER_LEN) for k, x in goo.items()}
    raw = subprocess.run([r3.FF, "-v", "error", "-ss", "30", "-t", "62", "-i", os.path.join(folder, "Suno Battle Fight.ogg"), "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    music = np.frombuffer(raw, np.float32).reshape(-1, 2).astype(float)

    gain = {c[0]: c[4] for c in CAST}

    def full(who, k, i, voice=True):
        """The moment: the goo sound underneath, the voice on top a touch later."""
        v = vox[(who, k, i % len(LINES[k]))] if k in LINES and voice else None
        if v is None:
            return body[k]
        at = {"capture": 0.10, "skill": 0.05, "win": 0.12, "gooket": 0.0}.get(k, 0.03)
        x = lay(max(len(under[k]) / SR, at + len(v) / SR) + 0.01, (under[k], 0, UNDER), (v, at, 0.95))
        return np.tanh(x) * 10 ** (gain[who] / 20)

    jobs, secs = {}, []
    for i in range(0, len(matches), 3):
        t0, title = float(matches[i + 1]), matches[i + 2]
        here = [p for p in styles.lean(mix.read(matches[i])) if t0 <= p[0] < t0 + 60]
        btn, n = "", 60 * SR
        for who, name, _, _, _ in CAST:
            fx, fit, bed, turn, spoke, last = np.zeros((n, 2)), [], music[:n] * 10 ** (-16.5 / 20), {}, 0, -99.0
            for t, k, _ in here:
                if k == "last_stand":                 # (the old alarm was nearly all bass)
                    x, last, spoke = full(who, "leaving", 0), t, spoke + 1
                else:
                    talk = k in IN_MATCH and t - last >= VOICE_GAP
                    x = full(who, k, turn.get(k, 0), talk)
                    if talk:
                        turn[k], last, spoke = turn.get(k, 0) + 1, t, spoke + 1
                put(fx, x, t - t0, 10 ** ((styles.LEAN[k][0] + MATCH_DB - (2 if k == "lost" else 0)) / 20))
                w = slice(int((t - t0) * SR), int((t - t0) * SR) + int(0.6 * SR))
                fit.append([10 * np.log10((filt(fx[w], lo, hi) ** 2).mean() / (filt(bed[w], lo, hi) ** 2).mean()) for lo, hi in ((None, 250), (250, 1000), (1000, 4000))])
            print(who, "sound against music while it plays, dB (lows / middle / upper):", np.median(fit, 0).round(1).tolist(), "highest", np.max(fit, 0).round(1).tolist())
            if who == "baby":
                print("   ", [(round(t - t0), k, *np.round(f).astype(int).tolist()) for (t, k, _), f in zip(here, fit)], "music alone, lows dB", [round(10 * np.log10((filt(bed[int((t - t0) * SR):int((t - t0 + .6) * SR)], None, 250) ** 2).mean())) for t, _, _ in here])
            y = bed + fx
            assert np.abs(y).max() < 0.99, (who, np.abs(y).max())
            jobs[f"{who}{i}"] = y
            btn += f'<button data-a="{who}{i}"><b>▶</b>{name}</button>'
        print(title, len(here), "with a voice", spoke)
        secs.append(f"<h3>{html.escape(title)}</h3><p>{len(here)} sounds in the minute, {spoke} of them with a voice.</p><div class=g>{btn}</div>")
    words, rows = dict(styles.WORDS), ""
    for k, takes in LINES.items():
        for i, (txt, _) in enumerate(takes):
            cells = ""
            for who, name, _, _, _ in CAST:
                jobs[f"{who}-{k}{i}"] = full(who, k, i) * 0.6
                cells += f'<td><button aria-label="{html.escape(words[k])}: {html.escape(txt)}, {name}" data-a="{who}-{k}{i}"><b>▶</b></button></td>'
            rows += f"<tr><td>{html.escape(words[k]) if i == 0 else ''}<br><small>“{html.escape(txt)}”</small></td>{cells}</tr>"
    print("clips", len(jobs), "loudest", round(max(float(np.abs(x).max()) for x in jobs.values()), 2))
    with ThreadPoolExecutor(8) as pool:
        data = dict(zip(jobs, pool.map(r3.b64, jobs.values())))
    head = "".join(f"<th>{n}<br><small>{html.escape(d)}</small></th>" for _, n, d, _, _ in CAST)
    audio = "".join(f'<audio id="{k}" preload="auto" src="{v}"></audio>' for k, v in data.items())
    open(out, "w", encoding="utf-8").write(f"""<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Ooze sounds: the goo speaks</title>
<style>body{{background:#14110f;color:#efe6d8;font:17px/1.35 system-ui,sans-serif;margin:0 auto;max-width:820px;padding:20px}}h1{{margin:0 0 4px;font-size:27px}}h2{{font-size:21px;margin:26px 0 6px}}h3{{margin:18px 0 2px;color:#e0a765}}
p{{margin:2px 0 10px;color:#c9bda9}}.g{{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}}button{{font:inherit;color:inherit;background:#2b241e;border:1px solid #5b4630;border-radius:10px;padding:10px 4px;min-height:48px;width:100%;cursor:pointer}}
button b{{color:#e0a765;margin:0 6px}}button.on{{background:#5b3f1f;border-color:#e0a765}}table{{border-collapse:collapse;width:100%}}td,th{{padding:5px;border-bottom:1px solid #3a2e22;width:22%}}td:first-child{{width:34%}}small{{font-weight:400;color:#c9bda9}}</style>
<h1>Small blob, three ways</h1><p>Same lines, same moments, same music. Only the voice changes.</p>
<h2>In a real match, with music, 60 seconds</h2>{''.join(secs)}<h2>What it says</h2><table><tr><th></th>{head}</tr>{rows}</table>{audio}
<script>const all=[...document.querySelectorAll('audio')];document.querySelectorAll('button').forEach(b=>{{const a=document.getElementById(b.dataset.a);
b.onclick=()=>{{const was=!a.paused;all.forEach(x=>{{x.pause();x.currentTime=0}});if(!was)a.play()}};a.onplay=()=>b.classList.add('on');a.onpause=a.onended=()=>b.classList.remove('on')}})</script></html>""")
    print(out, round(os.path.getsize(out) / 1e6, 1), "MB")


if __name__ == "__main__":
    main(*sys.argv[1:])
