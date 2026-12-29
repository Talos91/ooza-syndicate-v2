"""SOUND PASS, the set in the game (Daniele 2026-12-28, listen-6: "Softer"): the small blob, softer, over the opened-up goo.

    python tools/sound/game_set.py <OGG web folder of the soundtrack> <demo_sounds folder>

Writes assets/audio/sfx/ooze/*.wav (PCM 16 bit, 32 kHz; the voices mono, plain goo stereo). Same recipes and balance as the approved
page (voices.py): the clip level is baked in here, the match level is Rules.SOUND_VOL.
"""
import os
import sys
import wave

import numpy as np
from scipy.signal import resample_poly

import round3 as r3
import styles
import voices as v
from round3 import S16, SR, kick, lay, squelch, slide, wet

RATE = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx", "ooze")
MORE = {     # lines the page did not have yet: (time, vowel, semitones, loudness, breath)
    "very_last_stand": [[(0, "o", 6, 0, 0), (.03, "o", 7, 1, 0), (.16, "o", 5, .8, 0), (.22, "m", 4, .6, 0), (.27, "o", 8, 1, 0), (.40, "o", 6, .8, 0), (.46, "m", 5, .6, 0), (.51, "o", 9, 1, 0), (.64, "o", 7, .8, 0),
                         (.70, "m", 6, .6, 0), (.75, "o", 11, 1, 0), (1.05, "o", 8, .8, 0), (1.25, "u", 5, 0, 0)]],
    "defeat": [[(0, "a", 5, 0, .3), (.06, "a", 6, 1, 0), (.35, "o", 3, .9, 0), (.8, "o", -2, .7, 0), (1.1, "u", -6, 0, 0), (1.2, "u", -4, 0, 0), (1.24, "a", -3, .6, 0), (1.42, "u", -9, 0, 0)]],
    "lift_mine": [[(0, "m", 4, .3, 0), (.04, "a", 5, 1, 0), (.18, "i", 6, .7, 0), (.24, "m", 5, .4, 0), (.29, "a", 8, 1, 0), (.55, "i", 11, .9, 0), (.95, "i", 13, .4, 0), (1.1, "i", 13, 0, 0)]],
    "ui_error": [[(0, "m", 3, 0, 0), (.03, "m", 4, 1, 0), (.11, "m", 3, .9, 0), (.14, "m", 2, 0, 0), (.18, "m", 0, 0, 0), (.21, "m", 0, 1, 0), (.34, "m", -2, 0, 0)]],
}


def extra(track):
    """Goo for the moments the page did not have, from the same parts."""
    bub = r3.Bubbles()

    def n(k, d=0.2):
        x = 0.75 * track.note(k, d + 0.12)
        b = bub.note(k, 0.1)
        x[:len(b)] += 0.35 * b
        return x
    seq = lambda ks, step, d, g=0.7, at=0.0: [(n(k, d), at + step * i, g) for i, k in enumerate(ks)]
    h, s = S16 / 2, {}
    s["very_last_stand"] = lay(1.2, *seq(("C5", "Eb5", "C5", "Eb5", "G5"), S16, 0.12, 0.6), (wet("slime/slime_15", 0.8), 0, 0.6))
    s["defeat"] = lay(1.6, (wet("slime/slime_09", 0.7), 0, 0.8), *seq(("Eb5", "D5", "C5", "G4"), S16 * 2, 0.3, 0.6), (wet("slime/slime_13", 0.6), 6 * S16, 0.7))
    s["lift_mine"] = lay(1.3, (wet("slime/splash_10", 0.8), 0, 0.7), *seq(("C5", "Eb5", "G5", "C6"), S16, 0.15, 0.5, 0.1))
    s["bridge"] = lay(1.0, (wet("slime/slime_12", 0.8), 0, 0.7), *seq(("G4", "C5"), 3 * S16, 0.2, 0.5, 0.1), (wet("slime/slime_16", 1.0), 3 * S16 + 0.1, 0.6))
    s["turned"] = lay(1.1, (wet("slime/slime_13", 1.0), 0, 0.6), *seq(("C5", "Eb5", "G5"), S16, 0.12, 0.6, 0.05), (kick(260, 90, 0.16), 3 * S16, 0.7), (wet("slime/slime_16", 1.2), 3 * S16, 0.7))
    s["turned_back"] = lay(1.1, (wet("slime/slime_13", 0.8), 0, 0.6), *seq(("G5", "Eb5", "C5"), S16, 0.12, 0.6, 0.05), (wet("slime/splash_10", 1.1), 3 * S16, 0.6))
    # the menu: bubbles, short
    s["ui_tap"] = lay(0.12, (bub.note("G5", 0.07), 0, 0.8))
    s["ui_page"] = lay(0.25, (bub.note("C5", 0.07), 0, 0.7), (bub.note("Eb5", 0.09), 0.07, 0.8))
    s["ui_select"] = lay(0.3, (bub.note("Eb5", 0.07), 0, 0.7), (bub.note("G5", 0.12), 0.07, 0.8), (wet("slime/bubble_02", 1.5), 0.05, 0.3))
    s["ui_confirm"] = lay(0.45, *seq(("G5", "C6"), h, 0.14, 0.7), (wet("slime/bubble_02", 1.3), 0.06, 0.4))
    s["ui_back"] = lay(0.25, (bub.note("Eb5", 0.07), 0, 0.8), (bub.note("C5", 0.1), 0.07, 0.7))
    s["ui_play"] = lay(0.7, *seq(("C5", "G5", "C6"), h, 0.14, 0.6), (wet("slime/splash_10", 1.0), 3 * h, 0.6))
    return s


def main(folder, demo):
    styles.DEMO = demo
    track = r3.Track(folder)
    goo = {k: r3.finish(x) for k, x in {**r3.goo_moments(track), **extra(track)}.items()}
    say = lambda line, seed: v.clean(v.softer(line, seed))

    def voiced(k, line, seed):
        at = {"capture": 0.10, "win": 0.12, "ui_play": 0.05}.get(k, 0.03)
        g, x = v.thin(goo[k], v.UNDER_LOW, v.UNDER_LEN), say(line, seed)
        y = lay(max(len(g) / SR, at + len(x) / SR) + 0.01, (g, 0, v.UNDER), (x, at, 0.95))
        return (np.tanh(y) * 10 ** (-4 / 20)).mean(1)
    out = {k: 0.8 * v.thin(x, v.GOO_LOW) for k, x in goo.items()}
    out = {k: x.mean(1) if k.startswith("ui_") else x for k, x in out.items() if k not in ("very_last_stand", "defeat", "lift_mine", "win")}
    lines = {k: [l for _, l in v.LINES[k]] for k in ("attack", "lost", "capture", "ready", "win")}
    for k, takes in {**lines, "last_stand": [v.LINES["leaving"][0][1]], "ui_play": [v.LINES["skill"][0][1]], **MORE}.items():
        goo.setdefault("last_stand", goo["leaving"])
        goo.setdefault("ui_error", goo["ui_back"])
        for i, line in enumerate(takes):
            out[k if k.startswith("ui_") or len(takes) == 1 else f"{k}_say{i + 1}"] = voiced(k, line, 3 + 7 * i)
    os.makedirs(OUT, exist_ok=True)
    total = 0
    for k, x in sorted(out.items()):
        y = resample_poly(x, 320, 441, axis=0)
        e = np.nonzero(np.abs(y).reshape(len(y), -1).max(1) > 0.0015)[0][-1] + 1
        y = y[:e].copy()
        f = min(e, int(0.015 * RATE))
        y[-f:] *= np.linspace(1, 0, f).reshape((-1,) + (1,) * (y.ndim - 1))
        y = y * min(1.0, 0.95 / np.abs(y).max())
        with wave.open(os.path.join(OUT, k + ".wav"), "wb") as w:
            w.setnchannels(y.ndim)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((y * 32767).round().astype("<i2").tobytes())
        size = os.path.getsize(os.path.join(OUT, k + ".wav"))
        total += size
        print(f"{k:18s} {'mono' if y.ndim == 1 else 'stereo':6s} {e / RATE:.2f} s  peak {20 * np.log10(np.abs(y).max()):5.1f}  loud {20 * np.log10(v.r3.loud(np.pad(resample_poly(y.reshape(e, -1), 441, 320, axis=0), ((0, 4410), (0, 0))))):5.1f}  {size // 1024} KB")
    print(len(out), "files", round(total / 1e6, 2), "MB")


if __name__ == "__main__":
    main(*sys.argv[1:])
