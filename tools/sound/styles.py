"""SOUND PASS round 2 (Daniele 2026-12-28: "64 sounds in 1 minute ... would be a cacophony", "the sounds seems too meh"):
few sounds, three styles to choose from, and the lean match rules.

    python tools/sound/styles.py <demo_sounds folder> <out.html> <soundtrack.ogg> <log.jsonl> <from s> <title> [<log> <from s> <title> ...]

<demo_sounds>: the CC0 packs of the sound demo (git archive origin/sound-demo demo_sounds; credits in its CREDITS.txt).
"""
import html
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

import imageio_ffmpeg
import numpy as np
from scipy.signal import fftconvolve

import make_sounds as ms
import mix
import page
from make_sounds import N, SR, T, bell, env, filt, glide, noise, osc, put, sweep_noise, swell

DEMO = ""
_raw = {}


# ------------------------------------------------------------------ bricks
def smp(name, speed=1.0, lo=None, hi=None, rev=False, cut=None):
    """A recorded sound of the packs: speed < 1 = lower and longer."""
    if name not in _raw:
        p = os.path.join(DEMO, name)
        p += ".ogg" if os.path.exists(p + ".ogg") else ".wav"
        _raw[name] = np.frombuffer(subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-i", p, "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                                                  capture_output=True, check=True).stdout, np.float32).astype(float)
    x = _raw[name]
    x = np.interp(np.arange(int(len(x) / speed)) * speed, np.arange(len(x)), x)
    if cut:
        x = x[:int(cut * SR)].copy()
        k = min(len(x), int(0.08 * SR))
        x[-k:] *= np.linspace(1, 0, k)
    if rev:
        x = x[::-1]
    x = filt(x, lo, hi)
    return x / (np.abs(x).max() + 1e-9)


def room(x, size=0.5, wet=0.25, dark=2800, seed=3):
    """A short dark room round the sound (the old ones were bone dry)."""
    r = np.random.default_rng(seed)
    n = int(size * SR)
    ir = filt(r.standard_normal(n), 200, dark) * np.exp(-np.arange(n) / (n / 5.5))
    ir[:int(0.012 * SR)] = 0
    ir /= np.sqrt((ir ** 2).sum())
    out = np.concatenate([x, np.zeros(n)])
    tail = fftconvolve(x, ir)[:len(out)]
    out[:len(tail)] += wet * tail
    return out


def drive(x, g=2.0):
    x = x / (np.abs(x).max() + 1e-9)
    return np.tanh(g * x) / np.tanh(g)


def boom(f0, f1, d, g=2.5):
    """A fat low drop; the drive gives it the overtones a phone can play."""
    return drive(osc(glide(f0, f1, d, 0.45), d) * env(len(T(d)), 0.003, 0.08, 2.2), g)


def saw(f, d, cut0, cut1, det=0.006, n=12):
    """Three detuned saws through a filter that opens or closes."""
    t = T(d)
    f = np.full(len(t), float(f)) if np.isscalar(f) else f
    c = np.geomspace(cut0, cut1, len(t))
    out = np.zeros(len(t))
    for k in (-1, 0, 1):
        ph = 2 * np.pi * np.cumsum(f * (1 + k * det)) / SR + k
        for h in range(1, n + 1):
            out += np.sin(h * ph) / h / (1 + (h * f / c) ** 4)
    return out / 3


def stab(notes, d, cut0=2600, cut1=500, curve=2.5):
    return sum(saw(N[k], d, cut0, cut1) for k in notes) / len(notes) * env(len(T(d)), 0.004, 0.08, curve)


def bubble(f, d=0.14, up=1.9):
    """One goo bubble: a rising blip."""
    return osc(glide(f, f * up, d, 1.6), d, ((1, 1), (2, 0.15))) * env(len(T(d)), 0.006, 0.04, 1.6)


def mixd(d, *parts):
    out = np.zeros(len(T(d)))
    for src, at, g in parts:
        put(out, src, at, g)
    return out


# ------------------------------------------------------------------ three styles, the same eleven moments
def goo():
    """GOO: wet, fat and a bit silly - blobs, gulps, bubbles."""
    s = {}
    s["attack"] = mixd(0.75, (boom(190, 80, 0.3), 0, 0.9), (smp("slime/slime_16", 0.75), 0, 0.9), (boom(170, 70, 0.3), 0.22, 1.0), (smp("slime/slime_10", 0.8), 0.2, 0.9))
    s["lost"] = mixd(1.3, (osc(glide(420, 90, 0.8, 0.8), 0.8, ((1, 1), (2, 0.4), (3, 0.2)), 0.04) * env(len(T(0.8)), 0.01, 0.1, 1.0), 0, 0.6),
                     (smp("slime/slime_09", 0.6), 0.1, 0.8), *[(bubble(330 - 45 * i, 0.12, 0.6), 0.55 + 0.11 * i, 0.5) for i in range(4)], (boom(130, 55, 0.4), 0.6, 0.8))
    s["capture"] = mixd(1.1, (boom(210, 65, 0.45), 0, 1.1), (smp("slime/splash_09", 0.7), 0, 0.9), (smp("slime/slime_03", 0.75, None, 5000), 0.1, 0.6),
                        *[(bubble(f, 0.13), 0.3 + 0.075 * i, 0.5) for i, f in enumerate((262, 330, 392, 523, 660))], (smp("slime/bubble_01", 0.9), 0.55, 0.6))
    s["skill"] = mixd(0.9, (smp("slime/bubble_02", 0.7, rev=True), 0, 0.6), (boom(260, 90, 0.3), 0.33, 1.0), (smp("slime/splash_10", 0.75), 0.33, 0.9), (bubble(500, 0.2, 2.2), 0.4, 0.5))
    s["ready"] = mixd(0.6, *[(bubble(f, 0.15, 1.5), 0.1 * i, 0.8) for i, f in enumerate((392, 523, 784))], (smp("slime/bubble_02", 1.3), 0.2, 0.4))
    s["leaving"] = mixd(1.6, *[(mixd(0.3, (bubble(300, 0.16, 1.4), 0, 1.0), (boom(150, 100, 0.12), 0, 0.6)), 0.36 * i, 0.7 + 0.1 * i) for i in range(4)],
                        (smp("slime/slime_15", 0.5), 1.05, 0.6))
    s["rotor"] = mixd(2.3, (osc(glide(75, 130, 1.0), 1.0, ((1, 1), (2, 0.7), (3, 0.5), (4, 0.3)), 0.05) * swell(len(T(1.0)), 0.9), 0, 0.5),
                      (smp("slime/slime_13", 0.35), 0.75, 0.8), (smp("slime/slime_09", 0.45), 1.0, 0.7), (boom(170, 60, 0.4), 1.85, 1.0), (smp("slime/slime_16", 0.7), 1.85, 0.8))
    s["hexagon"] = mixd(1.6, *[(bubble(700 - 42 * i, 0.07, 0.7), 0.05 * i, 0.5) for i in range(11)], *[(bubble(260 + 48 * i, 0.08, 1.6), 0.75 + 0.05 * i, 0.5) for i in range(11)],
                        (boom(200, 80, 0.25), 1.32, 0.8), (smp("slime/splash_10", 0.8), 1.32, 0.5))
    s["gooket"] = mixd(1.0, *[(mixd(0.4, (boom(330, 90, 0.16), 0, 0.9), (smp("slime/slime_16", 1.3 + 0.12 * i), 0, 0.8)), 0.13 * i, 0.9) for i in range(3)], (smp("slime/splash_09", 0.8), 0.5, 0.4))
    s["laser"] = mixd(1.2, (saw(glide(700, 180, 1.0, 0.7), 1.0, 2600, 500, 0.012) * env(len(T(1.0)), 0.01, 0.25, 0.8), 0, 0.6), (smp("slime/slime_13", 0.6), 0.05, 0.6), (boom(240, 80, 0.3), 0, 0.8))
    s["win"] = mixd(2.0, *[(mixd(0.4, (bubble(f, 0.22, 1.25), 0, 1), (boom(f / 2, f / 3, 0.15), 0, 0.5)), t, 0.8) for f, t in ((262, 0), (330, 0.16), (392, 0.32), (523, 0.5), (523, 0.8), (784, 0.95))],
                    (smp("slime/splash_12", 0.7), 0.95, 0.7), (boom(150, 60, 0.5), 0.95, 0.9))
    return {k: room(drive(x, 1.6), 0.35, 0.22) for k, x in s.items()}


def machine():
    """MACHINE: heavy bronze, engines, clamps, energy."""
    s = {}
    hit = lambda sp=0.8: mixd(0.9, (smp("scifi/impactMetal_003", sp), 0, 1.0), (smp("impact/impactPlate_heavy_000", sp, None, 3500), 0, 0.6), (boom(150, 55, 0.35), 0, 0.9))
    s["attack"] = mixd(1.0, (hit(0.95), 0, 0.8), (hit(0.8), 0.24, 1.0), (saw(N["Eb3"], 0.5, 1400, 300) * env(len(T(0.5)), 0.01, 0.1, 1.2), 0.24, 0.5))
    s["lost"] = mixd(1.7, (saw(glide(260, 55, 1.3, 0.8), 1.3, 1800, 250, 0.01) * env(len(T(1.3)), 0.01, 0.3, 0.8), 0, 0.8), (hit(0.65), 0.05, 0.9), (smp("scifi/impactMetal_004", 0.6), 0.9, 0.8))
    s["capture"] = mixd(1.5, (hit(0.75), 0.18, 1.2), (smp("scifi/doorOpen_000", 0.7, None, 4000, True), 0, 0.3), (smp("scifi/lowFrequency_explosion_001", 1.0), 0.18, 0.7),
                        (saw(glide(110, 220, 0.6, 0.5), 0.6, 400, 2600) * swell(len(T(0.6)), 0.75), 0.35, 0.5), (stab(("C4", "G4", "C5"), 0.6, 3000, 700), 0.75, 0.5))
    s["skill"] = mixd(1.0, (smp("scifi/forceField_000", 1.5), 0, 0.7), (saw(glide(150, 600, 0.3, 1.4), 0.3, 500, 3200) * swell(len(T(0.3)), 0.95), 0, 0.5), (boom(230, 60, 0.4), 0.3, 1.1), (smp("scifi/impactMetal_004", 1.1), 0.3, 0.6))
    s["ready"] = mixd(0.8, (smp("impact/impactPlate_light_002", 1.0, None, 4500), 0, 0.4), (stab(("G3", "G4"), 0.3, 2400, 800), 0.02, 0.6), (stab(("C4", "C5"), 0.55, 3000, 700), 0.17, 0.8))
    s["leaving"] = mixd(2.0, *[(saw(N["C4"] if i % 2 else N["Eb4"], 0.24, 1900, 900) * env(len(T(0.24)), 0.008, 0.05, 0.7), 0.3 * i, 0.55) for i in range(5)],
                        (smp("scifi/engineCircular_002", 0.7, 90, 1800, cut=1.9) * swell(len(T(1.9)), 0.85), 0, 0.7), (smp("impact/impactPlate_heavy_002", 0.7), 1.5, 0.7))
    s["rotor"] = mixd(2.5, (smp("scifi/engineCircular_000", 0.55, 80, 1600, cut=2.1) * swell(len(T(2.1)), 0.6), 0, 0.9),
                      *[(smp("impact/impactPlate_heavy_002", 1.15, None, 2600), t, 0.28) for t in (0.95, 1.1, 1.23, 1.35, 1.48, 1.63)], (hit(0.7), 1.95, 1.2), (hit(0.95), 2.08, 0.5))
    s["hexagon"] = mixd(1.9, *[(smp("impact/impactGlass_light_000", 1.1 - 0.05 * i, None, 4500), 0.055 * i, 0.5 - 0.03 * i) for i in range(10)], (smp("scifi/forceField_002", 1.0), 0.45, 0.6),
                        *[(smp("impact/impactPlate_light_002", 0.8 + 0.05 * i, None, 4000), 0.8 + 0.055 * i, 0.3 + 0.03 * i) for i in range(9)], (hit(0.95), 1.32, 0.9))
    s["gooket"] = mixd(1.2, *[(mixd(0.6, (smp("scifi/laserSmall_004", 1.0 + 0.1 * i), 0, 0.8), (boom(260, 70, 0.2), 0, 0.9), (sweep_noise(0.45, 1400, 400, 0.6) * env(len(T(0.45)), 0.01, 0.1, 1.5), 0, 0.12)), 0.14 * i, 0.9)
                         for i in range(3)])
    s["laser"] = mixd(1.4, (saw(110, 1.2, 3400, 700, 0.015) * env(len(T(1.2)), 0.02, 0.3, 0.6), 0.05, 0.8), (smp("scifi/laserRetro_002", 0.6, None, 5000), 0, 0.5), (smp("scifi/forceField_004", 1.0), 0, 0.6), (boom(220, 60, 0.35), 0.02, 0.8))
    s["win"] = mixd(2.4, (stab(("C3", "G3", "C4"), 0.35), 0, 0.8), (stab(("C3", "G3", "Eb4"), 0.35), 0.25, 0.8), (stab(("C3", "G3", "C4", "G4", "C5"), 1.6, 3600, 500, 1.6), 0.5, 1.1), (hit(0.7), 0.5, 1.0))
    return {k: room(drive(x, 1.8), 0.7, 0.3, 2400) for k, x in s.items()}


def arcade():
    """ARCADE: punchy synth in the key of the music - short riffs you learn at once."""
    s = {}
    kick = boom(200, 50, 0.28, 3)
    riff = lambda notes, step, d, c0=3400, c1=700: mixd(step * len(notes) + d, *[(stab(k if isinstance(k, tuple) else (k,), d, c0, c1), step * i, 0.8) for i, k in enumerate(notes)])
    s["attack"] = mixd(0.8, (kick, 0, 0.9), (kick, 0.17, 1.0), (riff(("Eb4", "C4"), 0.17, 0.25), 0, 0.9))
    s["lost"] = mixd(1.5, (riff(("G4", "Eb4", "C4", ("C3", "G3")), 0.14, 0.45, 2800, 350), 0, 0.9), (boom(170, 45, 0.5, 3), 0.42, 1.0), (saw(glide(196, 65, 0.7), 0.7, 1500, 250) * env(len(T(0.7)), 0.01, 0.2, 1), 0.42, 0.4))
    s["capture"] = mixd(1.4, (kick, 0, 1.2), (filt(noise(0.15), 900, 5000) * env(len(T(0.15)), 0.002, 0.05, 3), 0, 0.25), (riff(("C4", "Eb4", "G4", ("C4", "G4", "C5")), 0.075, 0.5), 0.06, 0.9), (smp("digital/phaserUp6", 0.8), 0.05, 0.3))
    s["skill"] = mixd(0.9, (saw(glide(130, 1046, 0.24, 1.3), 0.24, 700, 4000) * swell(len(T(0.24)), 0.95), 0, 0.6), (kick, 0.24, 1.1), (stab(("C4", "G4", "Bb4"), 0.5, 4000, 600), 0.24, 0.9))
    s["ready"] = mixd(0.7, (riff(("G4", "C5", "G5"), 0.08, 0.32, 3800, 1200), 0, 0.8), (bell(N["C6"], 0.4), 0.16, 0.25))
    s["leaving"] = mixd(1.5, *[(mixd(0.3, (stab(("C4", "Eb4") if i % 2 else ("C4", "G4"), 0.16, 3000, 1200), 0, 0.8), (boom(160, 90, 0.1), 0, 0.5)), t, 0.7 + 0.06 * i) for i, t in enumerate((0, 0.27, 0.5, 0.69, 0.84, 0.96))])
    s["rotor"] = mixd(2.3, (saw(np.concatenate([glide(55, 110, 1.1), glide(110, 58, 0.9)]), 2.0, 500, 1900, 0.012) * swell(len(T(2.0)), 0.6), 0, 0.9), *[(boom(300, 200, 0.05), t, 0.35) for t in (0.9, 1.04, 1.16, 1.27, 1.39, 1.53)], (kick, 1.9, 1.2), (stab(("C3", "G3"), 0.35), 1.9, 0.7))
    up = ("C4", "Eb4", "G4", "Bb4", "C5", "Eb5", "G5")
    s["hexagon"] = mixd(1.6, (riff(up[::-1], 0.06, 0.1, 3600, 1500), 0, 0.6), (riff(up, 0.06, 0.1, 3600, 1500), 0.7, 0.6), (kick, 1.16, 1.0), (stab(("C4", "G4"), 0.35), 1.16, 0.7))
    s["gooket"] = mixd(1.0, *[(mixd(0.4, (saw(glide(900, 110, 0.2, 0.5), 0.2, 4000, 500) * env(len(T(0.2)), 0.003, 0.05, 1.5), 0, 0.7), (boom(250, 70, 0.18), 0, 0.9)), 0.13 * i, 0.9) for i in range(3)])
    s["laser"] = mixd(1.2, (saw(glide(1200, 130, 0.12), 0.12, 4500, 2500), 0, 0.5), (saw(131, 1.0, 3800, 500, 0.02) * (0.75 + 0.25 * np.sin(2 * np.pi * 16 * T(1.0))) * env(len(T(1.0)), 0.01, 0.2, 0.7), 0.08, 0.8), (kick, 0, 0.9))
    s["win"] = mixd(2.4, (riff((("C4", "G4"), ("Eb4", "Bb4"), ("F4", "C5"), ("G4", "Eb5")), 0.14, 0.2, 4000, 900), 0, 0.8), (stab(("C3", "C4", "G4", "C5", "Eb5"), 1.6, 4200, 500, 1.6), 0.6, 1.2), (kick, 0, 0.8), (kick, 0.6, 1.1))
    return {k: room(drive(x, 1.5), 0.45, 0.2, 3500) for k, x in s.items()}


STYLES = (("goo", "GOO", "Wet, fat and a bit silly.", goo), ("machine", "MACHINE", "Heavy bronze, engines, clamps.", machine), ("arcade", "ARCADE", "Punchy synth riffs, in tune with the music.", arcade))
WORDS = (("attack", "You are attacked"), ("lost", "You lose a platform"), ("capture", "You capture"), ("skill", "You use a skill"), ("ready", "Skill ready"), ("leaving", "Your platform is about to leave"),
         ("rotor", "Rotor turns"), ("hexagon", "Hexagon switch"), ("gooket", "Gooket fires"), ("laser", "Laser fires"), ("win", "You win"))


def finish(x):
    x = filt(x, 45, 9000)
    x = x * (10 ** (-15 / 20) / (ms.loud(x) + 1e-9))
    lim = 10 ** (-1 / 20)
    x = lim * np.tanh(x / lim)
    e = np.nonzero(np.abs(x) > 0.002)[0][-1] + 1
    x = x[:e]
    k = min(len(x), int(0.03 * SR))
    x[-k:] *= np.linspace(1, 0, k)
    x[:64] *= np.linspace(0, 1, 64)
    return x


# ------------------------------------------------------------------ the lean match rules
#        level dB, gap s, rank (higher wins a clash)
LEAN = {"win": (0, 9, 9), "last_stand": (-3, 9, 8), "lost": (-2, 5, 7), "leaving": (-3, 8, 6), "attack": (-3, 10, 5), "capture": (-2, 3, 4), "skill": (-4, 2, 3), "ready": (-7, 6, 2),
        "rotor": (-7, 5, 3), "hexagon": (-7, 5, 3), "gooket": (-9, 15, 1), "laser": (-9, 15, 1)}
SOON = 0.7         # s: a more important sound may follow a lesser one after this; sooner, it replaces it
SPACE = 1.5        # s between any two sounds; of two that clash the higher rank plays, the other is dropped (never late)
WINDOW, MOST = 10.0, 4   # never more than 4 sounds in any 10 s ...
KEEP = 6           # ... except ranks from here up: lost, leaving, last stand, win


def lean(ev):
    want, node = [], {}
    for x in ev:
        e, t, mine = x["e"], x["t"], x.get("side") == "mine"
        k, danger = None, False
        if e == "fight" and x["at_me"] and x["door"] and x.get("side") == "theirs":
            k = "attack" if t - node.get(x["node"], -99) > 20 else None
            node[x["node"]] = t
        elif e == "capture":
            k = "capture" if mine else "lost" if x.get("was") == "mine" else None
        elif e == "skill" and mine:
            k = "skill"
        elif e == "ready":
            k = "ready"
        elif e == "collapse_warning" and x.get("own") == "mine":
            k = "leaving"
        elif e == "relay_warning":
            k = {"rotation": "rotor", "switch": "hexagon"}.get(x.get("kind"))
            danger = bool(x.get("under_me"))
        elif e == "last_stand":
            k = "last_stand"
        elif e == "rocket" and x.get("side") == "mine":
            k = "gooket"
        elif e == "cannon" and x.get("own") == "mine":
            k = "laser"
        elif e == "end" and mine:
            k = "win"
        if k:
            want.append((t, k, 7.5 if danger else LEAN[k][2]))
    out = []
    for t, k, rank in want:
        gap = LEAN[k][1]
        if any(p[1] == k and t - p[0] < gap for p in out):
            continue
        if out and t - out[-1][0] < SPACE:
            if rank <= out[-1][2]:
                continue
            if t - out[-1][0] < SOON:
                out.pop()                      # the same moment: only the more important one
        if rank < KEEP and sum(t - p[0] < WINDOW for p in out) >= MOST:
            continue
        out.append((t, k, rank))
    return out


def main(demo, out, song, *matches):
    global DEMO
    DEMO = demo
    sets = {}
    for key, _, _, make in STYLES:
        sets[key] = {k: finish(x) for k, x in make().items()}
        for k, x in sets[key].items():
            mix._cache[f"{key}/{k}"] = x
        print(key, {k: (round(len(x) / SR, 1), round(float(20 * np.log10(np.abs(x).max())), 1)) for k, x in sets[key].items()})
    jobs, secs = {}, []
    for i in range(0, len(matches), 3):
        log, t0, title = matches[i], float(matches[i + 1]), matches[i + 2]
        ev = mix.read(log)
        old, picked = mix.old_plays(ev), lean(ev)
        here = [p for p in picked if t0 <= p[0] < t0 + 60]
        n_old = sum(t0 <= p[0] < t0 + 60 for p in old)
        gaps = np.diff([p[0] for p in here])
        print(title, "today", n_old, "now", len(here), "closest", round(float(gaps.min()), 2), "most in 10 s", max(sum(0 <= p[0] - q[0] < 10 for p in here) for q in here), [(round(p[0] - t0), p[1]) for p in here])
        m = mix.music(song, 30.0) * 10 ** (-16.5 / 20)
        btn = ""
        for key, name, _, _ in STYLES:
            plays = [[t, k, "digital/lowThreeTone" if k == "last_stand" else f"{key}/{k}", LEAN[k][0] - 5, 1.0, t + 9, "A"] for t, k, _ in picked]
            x = mix.render(plays, t0, m, lambda k, c: LEAN[k][2] >= 5, -5.0)
            assert np.abs(x).max() < 0.99, (key, np.abs(x).max())
            jobs[f"{key}{i}"] = x
            btn += f'<button data-a="{key}{i}"><b>▶</b>{name}</button>'
        secs.append(f"<h3>{html.escape(title)}</h3><p>{len(here)} sounds in the minute. Today: {n_old}.</p><div class=g>{btn}</div>")
    for key, _, _, _ in STYLES:
        for k, _ in WORDS:
            jobs[f"{key}-{k}"] = sets[key][k] * 0.6
    with ThreadPoolExecutor(8) as pool:
        data = dict(zip(jobs, pool.map(page.b64, jobs.values())))
    head = "".join(f"<th><big>{n}</big><br><small>{html.escape(d)}</small></th>" for _, n, d, _ in STYLES)
    rows = "".join(f"<tr><td>{html.escape(w)}</td>" + "".join(f'<td><button aria-label="{html.escape(w)}, {n}" data-a="{key}-{k}"><b>▶</b></button></td>' for key, n, _, _ in STYLES) + "</tr>" for k, w in WORDS)
    audio = "".join(f'<audio id="{k}" preload="auto" src="{v}"></audio>' for k, v in data.items())
    open(out, "w", encoding="utf-8").write(f"""<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Ooze sounds: three styles</title>
<style>body{{background:#14110f;color:#efe6d8;font:17px/1.45 system-ui,sans-serif;margin:0 auto;max-width:820px;padding:20px}}h1{{margin:0 0 4px;font-size:27px}}h2{{font-size:21px;margin:30px 0 6px}}h3{{margin:18px 0 2px;color:#e0a765}}
p{{margin:2px 0 10px;color:#c9bda9}}.g{{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}}button{{font:inherit;color:inherit;background:#2b241e;border:1px solid #5b4630;border-radius:10px;padding:10px;min-height:48px;width:100%;cursor:pointer}}
button b{{color:#e0a765;margin:0 6px}}button.on{{background:#5b3f1f;border-color:#e0a765}}table{{border-collapse:collapse;width:100%}}td,th{{padding:5px;border-bottom:1px solid #3a2e22;width:22%}}td:first-child{{width:34%}}small{{font-weight:400;color:#c9bda9}}</style>
<h1>Ooze sounds: three styles</h1><p>Far fewer sounds, much more character. Which style is the game?</p>
<h2>Sound by sound</h2><table><tr><th></th>{head}</tr>{rows}</table>
<h2>In a real match, with music, 60 seconds</h2>{''.join(secs)}{audio}
<script>const all=[...document.querySelectorAll('audio')];document.querySelectorAll('button').forEach(b=>{{const a=document.getElementById(b.dataset.a);
b.onclick=()=>{{const was=!a.paused;all.forEach(x=>{{x.pause();x.currentTime=0}});if(!was)a.play()}};a.onplay=()=>b.classList.add('on');a.onpause=a.onended=()=>b.classList.remove('on')}})</script></html>""")
    print(out, round(os.path.getsize(out) / 1e6, 1), "MB")


if __name__ == "__main__":
    main(*sys.argv[1:])
