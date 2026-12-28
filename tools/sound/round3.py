"""SOUND PASS round 3: GOO opened up, GOO with the soundtrack's own notes, and the soundtrack alone ("no goo is better", "yes try a
version built from the soundtrack"). It began as an Arcade remake (Daniele 2026-12-28: "i like arcade but they sound like as if they are recorded in a closed space, don t feel
like they have the same tone of the background music"). 44.1 kHz stereo, dry and open.

    python tools/sound/round3.py <OGG web folder of the soundtrack> <out.html> <log.jsonl> <from s> <title> [...]

Measured on the six Suno tracks: C minor, tuning 440 Hz +2 cents, wide, energy up to 16 kHz. So: no room, no closing low-pass; a
squelchy resonant synth (the soundtrack's own style words), steps on its 122.3 BPM grid, an echo on that grid far left / right.
The notes: BUBBLES (made here) or TRACK (single notes cut out of the soundtrack, replayed at the pitch needed).
"""
import base64
import html
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import imageio_ffmpeg
import numpy as np
from scipy.ndimage import median_filter
from scipy.signal import butter, sosfilt

import mix
import styles

SR = 44100
S16 = 60 / 122.3 / 4            # s: a sixteenth of the soundtrack
FF = imageio_ffmpeg.get_ffmpeg_exe()
NOTE = {k: 440 * 2 ** ((m - 69) / 12) for k, m in {"C2": 36, "G2": 43, "C3": 48, "Eb3": 51, "F3": 53, "G3": 55, "Ab3": 56, "Bb3": 58, "B3": 59, "C4": 60, "D4": 62, "Eb4": 63,
                                                  "F4": 65, "G4": 67, "Ab4": 68, "Bb4": 70, "B4": 71, "C5": 72, "D5": 74, "Eb5": 75, "G5": 79, "C6": 84, "Eb6": 87, "G6": 91}.items()}


def T(d):
    return np.arange(int(d * SR)) / SR


def filt(x, lo=None, hi=None, order=2):
    for f, t in ((lo, "high"), (hi, "low")):
        if f:
            x = sosfilt(butter(order, f, t, fs=SR, output="sos"), x, axis=0)
    return x


def shape(n, a=0.002, r=0.03, curve=2.0):
    e = (1 - np.linspace(0, 1, n)) ** curve
    k = max(2, int(a * SR))
    e[:k] *= np.linspace(0, 1, k)
    k = min(n, int(r * SR))
    e[-k:] *= np.linspace(1, 0, k)
    return e


def slide(a, b, d, c=1.0):
    return a * (b / a) ** (np.linspace(0, 1, len(T(d))) ** c)


def st(x):
    return np.stack([x, x], 1) if x.ndim == 1 else x


def squelch(f, d, c0, c1, q=3.0, curve=2.0, wide=0.006, ck=0.5):
    """A saw pair (one left, one right) through a resonant filter that runs from c0 to c1 Hz: open, bright, bouncy."""
    n = len(T(d))
    f = np.full(n, float(f)) if np.isscalar(f) else f[:n]
    c = slide(c0, c1, d, ck)
    out = np.zeros((n, 2))
    for ch, det in ((0, 1 - wide), (1, 1 + wide)):
        ph = 2 * np.pi * np.cumsum(f * det) / SR
        for h in range(1, min(60, int(15000 / f.max())) + 1):
            r = h * f / c
            out[:, ch] += np.sin(h * ph) / h / np.sqrt((1 - r * r) ** 2 + (r / q) ** 2 + 1e-4) * (r < 8)
    return out / 2 * shape(n, 0.002, 0.03, curve)[:, None]


def kick(f0=230, f1=48, d=0.24, g=2.2):
    x = np.tanh(g * np.sin(2 * np.pi * np.cumsum(slide(f0, f1, d, 0.4)) / SR) * shape(len(T(d)), 0.001, 0.04, 2.0))
    c = np.random.default_rng(5).standard_normal(int(0.012 * SR)) * np.linspace(1, 0, int(0.012 * SR)) ** 2
    x[:len(c)] += 0.35 * filt(c, 1500)
    return st(x)


def hat(d=0.06, g=1.0, seed=1):
    """A bright open tick, different left and right: the air of the soundtrack's drums."""
    n = len(T(d))
    return g * filt(np.random.default_rng(seed).standard_normal((n, 2)), 5500, 15000) * shape(n, 0.001, 0.01, 4)[:, None]


def put(out, x, at, g=1.0):
    i = int(at * SR)
    m = min(len(x), len(out) - i)
    if m > 0:
        out[i:i + m] += g * st(x)[:m]


def lay(d, *parts):
    out = np.zeros((len(T(d)), 2))
    for x, at, g in parts:
        put(out, x, at, g)
    return out


def echo(x, g=0.22, steps=(2, 3, 4)):
    """Two or three light repeats on the music's grid, left / right / left: space without a room."""
    out = np.concatenate([x, np.zeros((int(steps[-1] * S16 * SR) + 2000, 2))])
    y = filt(x, 500)
    for k, s in enumerate(steps):
        put(out, y * (np.array([1, 0.25]) if k % 2 == 0 else np.array([0.25, 1])), s * S16, g * 0.55 ** k)
    return out


# ------------------------------------------------------------------ the two instruments
class Track:
    """Single notes cut from the soundtrack: the attacks where one pitch stands most alone, drums taken out."""
    def __init__(self, folder):
        self.notes = []
        for name, start in (("Suno Menu A", 5), ("Suno Menu B", 5), ("Suno Battle Calm", 5), ("Suno Battle Fight", 20)):
            self._cut(os.path.join(folder, name + ".ogg"), start, name)
        self.notes.sort(key=lambda q: -q[0])
        self.notes = self.notes[:14]
        print("track notes:", [(q[3], round(12 * np.log2(q[1] / 440) + 69), round(float(q[0]), 2)) for q in self.notes])

    def _cut(self, path, start, name):
        x = np.frombuffer(subprocess.run([FF, "-v", "error", "-ss", str(start), "-t", "45", "-i", path, "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
                                         capture_output=True, check=True).stdout, np.float32).reshape(-1, 2).astype(float)
        W, H = 4096, 1024
        w = np.hanning(W)
        pos = range(0, len(x) - W, H)
        Z = [np.array([np.fft.rfft(x[i:i + W, c] * w) for i in pos]) for c in (0, 1)]
        A = np.abs(Z[0]) + np.abs(Z[1])
        keep = median_filter(A, (15, 1)) ** 2
        keep = keep / (keep + median_filter(A, (1, 25)) ** 2 + 1e-9)          # the held notes, not the drums
        y = np.zeros_like(x)
        for c in (0, 1):
            for j, i in enumerate(pos):
                y[i:i + W, c] += np.fft.irfft(Z[c][j] * keep[j]) * w * 2 / 3 / 2 * 1.0
        y = filt(y, 180)
        E = (A * keep)[:, 20:].sum(1)
        rise = E[2:] / (E[:-2] + E.mean() * 0.2)
        fr = np.fft.rfftfreq(16384, 1 / SR)
        for j in np.argsort(-rise)[:60]:
            i = (j + 1) * H
            seg = y[i:i + 16384]
            if len(seg) < 16384:
                continue
            P = np.abs(np.fft.rfft(seg.mean(1) * np.hanning(16384))) ** 2
            tot = P[fr > 180].sum() + 1e-9
            best = (0, 0)
            for m in range(58, 82):
                f = 440 * 2 ** ((m - 69) / 12)
                s = sum(P[np.abs(fr - h * f) < 6 + 0.01 * h * f].sum() * (1.0 if h < 3 else 0.8) for h in range(1, 9))
                if P[np.abs(fr - f) < 8].sum() > 0.12 * s and s / tot > best[0]:
                    best = (s / tot, f)
            if best[0] > 0.5:
                self.notes.append((best[0], best[1], y[i:i + int(0.55 * SR)] / (np.abs(y[i:i + int(0.35 * SR)]).max() + 1e-9), name))

    def note(self, k, d=0.2, bright=1.0):
        f = NOTE[k]
        q = min(self.notes, key=lambda q: abs(np.log2(f / q[1])) - 0.25 * q[0])
        r = f / q[1]
        n = min(len(T(d + 0.08)), int(len(q[2]) / r) - 1)
        t = np.arange(n) * r
        x = np.stack([np.interp(t, np.arange(len(q[2])), q[2][:, c]) for c in (0, 1)], 1)
        out = np.zeros((len(T(d + 0.08)), 2))
        out[:n] = x * shape(n, 0.003, 0.05, 1.2)[:, None]
        return out


# ------------------------------------------------------------------ the eleven moments
def moments(ins):
    n, s = ins.note, {}
    run = lambda ks, step, d, g=0.8: [(sum(n(k, d) for k in (c if isinstance(c, tuple) else (c,))) / (1 if isinstance(c, str) else len(c) ** 0.6), step * i, g) for i, c in enumerate(ks)]
    bass = lambda a, b, d, c0=2600, c1=300, q=5: squelch(slide(a, b, d, 0.6), d, c0, c1, q, 1.4)
    h = S16 / 2
    s["attack"] = echo(lay(0.55, *run((("Eb5", "C5"), ("C5", "G4")), S16, 0.17), (kick(), 0, 0.8), (kick(), S16, 0.9), (hat(), S16, 0.3)), 0.12, (2, 3))
    s["lost"] = echo(lay(1.05, *run(("G4", "Eb4", "D4", ("C4", "G3")), S16, 0.26), (bass(196, 49, 0.6), 3 * S16, 0.7), (kick(200, 40, 0.35), 3 * S16, 0.9)), 0.18)
    s["capture"] = echo(lay(0.85, (kick(), 0, 1.0), (hat(0.09), 0, 0.5), *run(("C5", "Eb5", "G5"), h, 0.12, 0.7), (sum(n(k, 0.4) for k in ("C5", "G5", "C6")) / 2, 3 * h, 0.9), (bass(65, 131, 0.3), 0, 0.5)), 0.2)
    s["skill"] = echo(lay(0.8, (squelch(slide(131, 1046, 2 * S16, 1.2), 2 * S16, 600, 9000, 4, 0.2), 0, 0.45), (kick(), 2 * S16, 0.9), (hat(0.12), 2 * S16, 0.5), *[(n(k, 0.35), 2 * S16, 0.45) for k in ("C5", "Eb5", "G5")]), 0.18)
    s["ready"] = echo(lay(0.5, *run(("G5", "C6"), S16, 0.22, 0.8), (hat(), S16, 0.25)), 0.2, (2, 3))
    s["leaving"] = lay(1.35, *[(n(k, 0.15), t * S16, 0.6 + 0.06 * i) for i, (t, k) in enumerate(zip((0, 2, 4, 6, 7, 8, 9), ("C5", "C5", "D5", "Eb5", "Eb5", "Eb5", "G5")))], *[(kick(170, 80, 0.1), t * S16, 0.45) for t in (0, 2, 4, 6, 8)])
    s["rotor"] = echo(lay(2.2, (squelch(np.concatenate([slide(49, 98, 1.0), slide(98, 49, 0.9)]), 1.9, 260, 2600, 6, 0.25, 0.01, 0.9), 0, 0.7), *[(hat(0.04, 1, i), 0.9 + i * S16, 0.35) for i in range(8)],
                          (kick(240, 45, 0.3), 1.92, 1.0), (n("C4", 0.25), 1.92, 0.5), (n("G4", 0.25), 1.92, 0.4)), 0.12, (2, 3))
    up = ("C5", "D5", "Eb5", "G5", "C6", "Eb6", "G6")
    s["hexagon"] = echo(lay(1.6, *run(up[::-1], h, 0.09, 0.55), *[(n(k, 0.09), 6 * S16 + i * h, 0.55) for i, k in enumerate(up)], (kick(), 10 * S16, 0.8), (n("C5", 0.3), 10 * S16, 0.6)), 0.14, (2, 3))
    pew = squelch(slide(1400, 130, 0.17, 0.45), 0.17, 9000, 700, 3, 1.2, 0.012)
    s["gooket"] = lay(0.75, *[(lay(0.3, (pew, 0, 0.6), (kick(260, 60, 0.14), 0, 0.7), (hat(), 0, 0.25)), i * S16, 0.9) for i in range(3)])
    s["laser"] = lay(1.1, (squelch(np.full(len(T(1.0)), 130.8), 1.0, 9000, 900, 5, 0.7, 0.014, 0.7) * (0.7 + 0.3 * np.sign(np.sin(np.pi * T(1.0) / h)))[:, None], 0.02, 0.8), (kick(), 0, 0.8), (hat(0.15), 0, 0.5))
    s["win"] = echo(lay(2.2, *[(sum(n(k, 0.2) for k in c) / 1.6, t * S16, 0.8) for t, c in ((0, ("C5", "G4")), (2, ("Eb5", "Bb4")), (3, ("D5", "B4")), (4, ("G5", "D5")))],
                        (sum(n(k, 0.5) for k in ("C5", "Eb5", "G5", "C6")) / 2, 6 * S16, 1.1), (bass(65, 65, 0.9, 3000, 200), 6 * S16, 0.5), (kick(), 0, 0.8), (kick(), 3 * S16, 0.7), (kick(), 6 * S16, 1.0), (hat(0.3), 6 * S16, 0.5)), 0.2)
    return s


# ------------------------------------------------------------------ GOO, open: the recorded slime of the CC0 packs, dry and wide
def wet(name, speed=1.0, hi=None):
    """A recorded goo sound, left and right a hair apart (wide, no room), its lows left to the thump."""
    k = "goo:" + name
    if k not in styles._raw:
        p = os.path.join(styles.DEMO, name)
        p += ".ogg" if os.path.exists(p + ".ogg") else ".wav"
        styles._raw[k] = np.frombuffer(subprocess.run([FF, "-v", "error", "-i", p, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
    x = styles._raw[k]
    n = int(len(x) / speed / 1.02)
    y = np.stack([np.interp(np.arange(n) * speed * v, np.arange(len(x)), x) for v in (0.985, 1.015)], 1)
    y = filt(y, 140, hi)
    return y / (np.abs(y).max() + 1e-9)


class Bubbles:
    """The goo's own voice for a note: a bubble that pops up to its pitch."""
    def note(self, k, d=0.2, bright=1.0):
        f = NOTE[k]
        n = len(T(d))
        t = np.minimum(np.linspace(0, d / 0.07, n), 1)
        g = f * (0.55 + 0.45 * t ** 0.6)
        ph = 2 * np.pi * np.cumsum(g) / SR
        x = np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.18 * np.sin(3 * ph) + 0.08 * np.sin(5 * ph)
        return st(x * shape(n, 0.004, 0.04, 1.8))


def goo_moments(ins):
    """The same eleven moments in goo; `ins` sings the notes (bubbles, or the soundtrack's own notes with a bubble on each)."""
    bub = Bubbles()
    tr = not isinstance(ins, Bubbles)
    n = (lambda k, d=0.2: 0.75 * ins.note(k, d + 0.12) + 0.35 * np.concatenate([bub.note(k, 0.1), np.zeros((len(T(d + 0.2)) - len(T(0.1)), 2))])) if tr else (lambda k, d=0.2: 0.8 * bub.note(k, d))
    h, s = S16 / 2, {}
    seq = lambda ks, step, d, g=0.7, at=0.0: [(n(k, d), at + step * i, g) for i, k in enumerate(ks)]
    big = kick(190, 52, 0.34, 1.8)
    s["attack"] = lay(0.75, (big, 0, 0.8), (wet("slime/slime_16", 0.9), 0, 0.8), (big, S16 * 1.5, 0.9), (wet("slime/slime_10", 1.0), S16 * 1.5, 0.8), *seq(("Eb5", "C5"), S16 * 1.5, 0.16, 0.5))
    s["lost"] = lay(1.4, (wet("slime/slime_09", 0.75), 0, 0.8), *seq(("G4", "Eb4", "D4", "C4"), S16, 0.2, 0.65), (wet("slime/slime_13", 0.7), 3 * S16, 0.7), (big, 3 * S16, 0.9))
    s["capture"] = lay(1.15, (big, 0, 1.0), (wet("slime/splash_09", 0.85), 0, 0.8), (wet("slime/slime_03", 0.95), 0.06, 0.55), *seq(("C5", "Eb5", "G5"), h, 0.13, 0.55, S16), (n("C6", 0.3), S16 + 3 * h, 0.6), (n("G5", 0.3), S16 + 3 * h, 0.45), (wet("slime/bubble_01", 1.1), 0.5, 0.4))
    s["skill"] = lay(0.95, (wet("slime/bubble_02", 0.9)[::-1], 0, 0.5), (big, 0.36, 0.9), (wet("slime/splash_10", 0.9), 0.36, 0.8), *[(n(k, 0.3), 0.36, 0.4) for k in ("C5", "G5")], (wet("slime/slime_11", 1.1), 0.4, 0.4))
    s["ready"] = lay(0.75, *seq(("G5", "C6"), S16, 0.22, 0.75), (wet("slime/bubble_02", 1.4), S16, 0.35))
    s["leaving"] = lay(1.6, *[(n(k, 0.13), t * S16, 0.6 + 0.05 * i) for i, (t, k) in enumerate(zip((0, 3, 5, 7, 8, 9), ("C5", "C5", "D5", "Eb5", "Eb5", "G5")))], *[(kick(170, 80, 0.12, 1.5), t * S16, 0.5) for t in (0, 3, 5, 7, 9)], (wet("slime/slime_15", 0.8), 9 * S16, 0.6))
    turn = np.concatenate([slide(98, 196, 1.0), slide(196, 98, 0.8)])
    s["rotor"] = lay(2.4, (squelch(turn, 1.8, 400, 1700, 3, 0.2, 0.01, 0.8) * np.sin(np.linspace(0, np.pi, len(turn)))[:, None], 0, 0.55), (wet("slime/slime_13", 0.45), 0.7, 0.7), (wet("slime/slime_09", 0.55), 1.0, 0.55),
                     (big, 1.85, 1.0), (wet("slime/slime_16", 0.85), 1.85, 0.8), (n("C4", 0.25), 1.85, 0.4), (n("G4", 0.25), 1.85, 0.35))
    up = ("C5", "D5", "Eb5", "G5", "C6", "Eb6", "G6")
    s["hexagon"] = lay(1.6, *seq(up[::-1], h, 0.08, 0.5), *seq(up, h, 0.08, 0.5, 6 * S16), (wet("slime/slime_12", 1.0), 0, 0.4), (big, 10 * S16, 0.8), (wet("slime/splash_10", 1.0), 10 * S16, 0.6))
    s["gooket"] = lay(0.95, *[(lay(0.4, (kick(330, 70, 0.17), 0, 0.8), (wet("slime/slime_16", 1.4 + 0.15 * i), 0, 0.7)), i * S16, 0.9) for i in range(3)], (wet("slime/splash_09", 1.0), 3 * S16, 0.45))
    s["laser"] = lay(1.15, (squelch(slide(392, 131, 1.0, 0.6), 1.0, 5000, 700, 5, 0.9, 0.014, 0.6), 0, 0.6), (wet("slime/slime_13", 0.8), 0.03, 0.6), (big, 0, 0.7))
    s["win"] = lay(2.0, *[(n(k, 0.2), t * S16, 0.65) for t, k in ((0, "C5"), (0, "G4"), (2, "Eb5"), (2, "Bb4"), (3, "D5"), (3, "B4"), (4, "G5"), (4, "D5"))], *[(n(k, 0.4), 6 * S16, 0.6) for k in ("C5", "Eb5", "G5", "C6")],
                   (big, 0, 0.7), (big, 6 * S16, 1.0), (wet("slime/splash_12", 0.9), 6 * S16, 0.7), (wet("slime/bubble_01", 1.2), 8 * S16, 0.4))
    return s


def loud(x):
    y = filt(x.mean(1), 300, 9000)
    k = int(0.1 * SR)
    c = np.cumsum(np.concatenate([[0], y ** 2]))
    return float(np.sqrt((c[k:] - c[:-k]).max() / k))


def finish(x):
    x = filt(x, 35)
    x = np.tanh(1.2 * x / (np.abs(x).max() + 1e-9))
    x = x + 1.5 * filt(x, 3500, 15000)          # the highs up to where the soundtrack has them (measured: bands() below)
    x = x * (10 ** (-15 / 20) / loud(x))
    lim = 10 ** (-1 / 20)
    x = lim * np.tanh(x / lim)
    x = x[:np.nonzero(np.abs(x).max(1) > 0.002)[0][-1] + 1].copy()
    k = min(len(x), int(0.02 * SR))
    x[-k:] *= np.linspace(1, 0, k)[:, None]
    return x


def bands(x):
    P = np.abs(np.fft.rfft(x.mean(1) if x.ndim > 1 else x)) ** 2
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    b = [500, 1000, 2000, 4000, 8000, 16000]
    e = np.array([10 * np.log10(P[(fr >= p) & (fr < q)].sum() + 1e-9) for p, q in zip(b, b[1:])])
    return (e - e.max()).round().astype(int).tolist()


def b64(x):
    y = subprocess.run([FF, "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-b:a", "160k", "-f", "mp3", "-"], input=x.astype("<f4").tobytes(), capture_output=True, check=True).stdout
    return "data:audio/mpeg;base64," + base64.b64encode(y).decode()


def main(folder, demo, out, *matches):
    styles.DEMO = demo
    track = Track(folder)
    with ThreadPoolExecutor(4) as pool:
        got = {k: pool.submit(f) for k, f in {"goo": lambda: goo_moments(Bubbles()), "both": lambda: goo_moments(track), "track": lambda: moments(track)}.items()}
        sets = {k: {m: finish(x) for m, x in v.result().items()} for k, v in got.items()}
    raw = subprocess.run([FF, "-v", "error", "-ss", "30", "-t", "62", "-i", os.path.join(folder, "Suno Battle Fight.ogg"), "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    music = np.frombuffer(raw, np.float32).reshape(-1, 2).astype(float)
    print("bands 500..16k  music", bands(music), {k: bands(np.concatenate([x for x in v.values()])) for k, v in sets.items()})
    for k, v in sets.items():
        print(k, {m: (round(len(x) / SR, 2), round(float(20 * np.log10(np.abs(x).max())), 1)) for m, x in v.items()})
    alarm = np.repeat(mix.load("digital/lowThreeTone"), 1)
    alarm = st(np.interp(np.arange(int(len(alarm) * SR / mix.SR)) * mix.SR / SR, np.arange(len(alarm)), alarm))
    cols = (("goo", "GOO", "Opened up: no room echo"), ("both", "GOO + MUSIC", "Goo, with notes from your soundtrack"), ("track", "MUSIC", "Built from your soundtrack"))
    jobs, secs = {}, []
    for i in range(0, len(matches), 3):
        t0, title = float(matches[i + 1]), matches[i + 2]
        here = [p for p in styles.lean(mix.read(matches[i])) if t0 <= p[0] < t0 + 60]
        btn = ""
        for key, name, _ in cols:
            n = 60 * SR
            g, fx = np.ones(n), np.zeros((n, 2))
            for t, k, rank in here:
                x = alarm if k == "last_stand" else sets[key][k]
                put(fx, x, t - t0, 10 ** ((styles.LEAN[k][0] - 5) / 20))
                if rank >= 5:
                    p, q = int((t - t0) * SR), int((t - t0 + max(0.5, len(x) / SR)) * SR)
                    dip = np.interp(np.arange(n), [p, p + 0.1 * SR, q, q + 0.8 * SR], [1, 0.56, 0.56, 1])
                    g = np.minimum(g, dip)
            y = music[:n] * 10 ** (-16.5 / 20) * g[:, None] + fx
            assert np.abs(y).max() < 0.99, (key, np.abs(y).max())
            jobs[f"{key}{i}"] = y
            btn += f'<button data-a="{key}{i}"><b>▶</b>{name}</button>'
        print(title, len(here))
        secs.append(f"<h3>{html.escape(title)}</h3><p>{len(here)} sounds in the minute.</p><div class=g>{btn}</div>")
    for key, _, _ in cols:
        for k, _ in styles.WORDS:
            jobs[f"{key}-{k}"] = sets[key][k] * 0.6
    with ThreadPoolExecutor(8) as pool:
        data = dict(zip(jobs, pool.map(b64, jobs.values())))
    head = "".join(f"<th>{n}<br><small>{html.escape(d)}</small></th>" for _, n, d in cols)
    rows = "".join(f"<tr><td>{html.escape(w)}</td>" + "".join(f'<td><button aria-label="{html.escape(w)}, {n}" data-a="{key}-{k}"><b>▶</b></button></td>' for key, n, _ in cols) + "</tr>" for k, w in styles.WORDS)
    audio = "".join(f'<audio id="{k}" preload="auto" src="{v}"></audio>' for k, v in data.items())
    open(out, "w", encoding="utf-8").write(f"""<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Ooze sounds: Goo and music</title>
<style>body{{background:#14110f;color:#efe6d8;font:17px/1.45 system-ui,sans-serif;margin:0 auto;max-width:820px;padding:20px}}h1{{margin:0 0 4px;font-size:27px}}h2{{font-size:21px;margin:26px 0 6px}}h3{{margin:18px 0 2px;color:#e0a765}}
p{{margin:2px 0 10px;color:#c9bda9}}.g{{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}}button{{font:inherit;color:inherit;background:#2b241e;border:1px solid #5b4630;border-radius:10px;padding:10px 4px;min-height:48px;width:100%;cursor:pointer}}
button b{{color:#e0a765;margin:0 6px}}button.on{{background:#5b3f1f;border-color:#e0a765}}table{{border-collapse:collapse;width:100%}}td,th{{padding:5px;border-bottom:1px solid #3a2e22;width:22%}}td:first-child{{width:34%}}small{{font-weight:400;color:#c9bda9}}</style>
<h1>Goo, out of the closed room</h1><p>Start with the match: it shows whether the sounds belong to the music.</p>
<h2>In a real match, with music, 60 seconds</h2>{''.join(secs)}<h2>Sound by sound</h2><table><tr><th></th>{head}</tr>{rows}</table>{audio}
<script>const all=[...document.querySelectorAll('audio')];document.querySelectorAll('button').forEach(b=>{{const a=document.getElementById(b.dataset.a);
b.onclick=()=>{{const was=!a.paused;all.forEach(x=>{{x.pause();x.currentTime=0}});if(!was)a.play()}};a.onplay=()=>b.classList.add('on');a.onpause=a.onended=()=>b.classList.remove('on')}})</script></html>""")
    print(out, round(os.path.getsize(out) / 1e6, 1), "MB")


if __name__ == "__main__":
    main(*sys.argv[1:])
