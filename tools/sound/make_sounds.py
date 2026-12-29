"""SOUND PASS (2026-12-28): makes the new sounds of the game in assets/audio/sfx/ooze/ by script.

    python tools/sound/make_sounds.py            # writes the .wav files (mono, 32 kHz, 16 bit)

Every sound is synthesised here, some with a layer from the CC0 packs beside them (slime / impact; assets/audio/sfx/CREDITS.txt).
House rules: soft attack (no click), nothing harsh above ~6 kHz, the body between 250 Hz and 4 kHz so a phone speaker plays it,
tones in C minor (the soundtrack's key) so a cue never clashes with the music. Same seed = same files.
"""
import os
import sys
import wave

import numpy as np
from scipy.signal import butter, resample_poly, sosfilt

SR = 32000
HERE = os.path.dirname(os.path.abspath(__file__))
SFX = os.path.normpath(os.path.join(HERE, "..", "..", "assets", "audio", "sfx"))
OUT = os.path.join(SFX, "ooze")
rng = np.random.default_rng(1228)

N = {"C3": 130.81, "Eb3": 155.56, "F3": 174.61, "G3": 196.0, "Bb3": 233.08, "C4": 261.63, "Eb4": 311.13, "F4": 349.23, "G4": 392.0,
     "Bb4": 466.16, "C5": 523.25, "Eb5": 622.25, "F5": 698.46, "G5": 783.99, "Bb5": 932.33, "C6": 1046.5, "Eb6": 1244.5}


# ------------------------------------------------------------------ bricks
def T(d):
    return np.arange(int(d * SR)) / SR


def env(n, a=0.008, r=0.08, curve=2.0):
    """Attack a s, then a decay to zero over the whole length (curve: higher = quicker), the last r s eased to silence."""
    t = np.linspace(0, 1, n)
    e = (1 - t) ** curve
    k = max(1, int(a * SR))
    e[:k] *= np.sin(np.linspace(0, np.pi / 2, k)) ** 2
    k = min(n, max(1, int(r * SR)))
    e[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    return e


def swell(n, peak=0.7, r=0.1):
    """Rises to its top at `peak` (0..1) of the length, then falls."""
    k = int(n * peak)
    return np.concatenate([np.sin(np.linspace(0, np.pi / 2, k)) ** 2, np.cos(np.linspace(0, np.pi / 2, n - k)) ** 2])


def osc(f, d, harm=((1, 1.0),), vib=0.0):
    """A tone; f a number or an array over the length (a glide)."""
    t = T(d)
    f = np.full(len(t), float(f)) if np.isscalar(f) else f
    f = f * (1 + vib * np.sin(2 * np.pi * 5.5 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return sum(a * np.sin(h * ph) for h, a in harm)


def glide(f0, f1, d, curve=1.0):
    x = np.linspace(0, 1, len(T(d))) ** curve
    return f0 * (f1 / f0) ** x


def noise(d):
    return rng.standard_normal(len(T(d)))


def filt(x, lo=None, hi=None, order=2):
    if lo:
        x = sosfilt(butter(order, lo, "high", fs=SR, output="sos"), x)
    if hi:
        x = sosfilt(butter(order, hi, "low", fs=SR, output="sos"), x)
    return x


def sweep_noise(d, f0, f1, width=0.5, curve=1.0):
    """Noise through a band that moves from f0 to f1 Hz (a whoosh): blocks crossfaded, so no zipper."""
    n = len(T(d))
    src = noise(d)
    hop, out = 256, np.zeros(n + 1024)
    win = np.hanning(1024)
    freqs = np.fft.rfftfreq(1024, 1 / SR)
    fc = glide(f0, f1, d, curve)
    for i in range(0, n - 1024, hop):
        c = fc[min(i + 512, n - 1)]
        g = np.exp(-0.5 * (np.log2(np.maximum(freqs, 20) / c) / width) ** 2)
        out[i:i + 1024] += np.fft.irfft(np.fft.rfft(src[i:i + 1024] * win) * g) * win
    return out[:n] / (np.std(out[:n]) + 1e-9)


def bell(f, d, bright=0.25):
    """A soft mallet: a tone with two quick overtones, no metal edge."""
    x = osc(f, d) * env(len(T(d)), 0.004, 0.1, 3)
    x += bright * osc(f * 2, d) * env(len(T(d)), 0.003, 0.1, 6)
    return x + bright * 0.4 * osc(f * 3.01, d) * env(len(T(d)), 0.002, 0.1, 12)


def thump(f0, f1, d, body=0.35):
    """A low hit with enough second / third harmonic for a phone speaker."""
    x = osc(glide(f0, f1, d, 0.5), d, ((1, 1.0), (2, body), (3, body * 0.6), (4, body * 0.3)))
    return np.tanh(1.3 * x) * env(len(x), 0.004, 0.06, 3)


def clank(d, base=420.0, soft=2600):
    """Metal closing: a few stretched partials, dull."""
    x = sum(a * osc(base * h, d) * env(len(T(d)), 0.002, 0.05, c) for h, a, c in
            ((1, 1.0, 5), (1.48, 0.6, 7), (2.11, 0.45, 9), (2.93, 0.3, 12)))
    return filt(x, None, soft)


def goo(name, speed=1.0, hi=4200):
    """A layer from the CC0 slime / impact packs, softened."""
    w = wave.open(os.path.join(SFX, name + ".wav"))
    x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768
    if w.getnchannels() == 2:
        x = x.reshape(-1, 2).mean(1)
    x = resample_poly(x, SR // 100, int(w.getframerate() * speed) // 100)
    x = filt(x, 120, hi)
    k = min(len(x), int(0.05 * SR))
    x[-k:] *= np.linspace(1, 0, k)
    return x / (np.abs(x).max() + 1e-9)


def ticks(d, times, f=1500.0, tone=0.6, spread=0.12):
    """Small glassy clicks at the given times."""
    out = np.zeros(len(T(d)))
    for i, t in enumerate(times):
        k = 0.05
        f1 = f * (1 + spread * rng.uniform(-1, 1))
        c = (tone * osc(f1, k) + (1 - tone) * filt(noise(k), 900, 5000)) * env(len(T(k)), 0.0015, 0.02, 4)
        put(out, c * rng.uniform(0.6, 1.0), t)
    return out


def put(dst, src, at=0.0, g=1.0):
    i = int(at * SR)
    n = min(len(src), len(dst) - i)
    if n > 0:
        dst[i:i + n] += g * src[:n]
    return dst


def mix(d, *parts):
    out = np.zeros(len(T(d)))
    for src, at, g in parts:
        put(out, src, at, g)
    return out


# ------------------------------------------------------------------ the sounds
def sounds():
    s = {}
    # --- A: danger or a decision for me
    s["attack"] = mix(0.55, (thump(300, 190, 0.2), 0, 0.9), (thump(300, 190, 0.22), 0.17, 1.0), (bell(N["G4"], 0.3, 0.1), 0.0, 0.25),
                      (bell(N["Eb4"], 0.35, 0.1), 0.17, 0.3))                                     # knock-knock, goes down
    s["lost"] = mix(0.95, (bell(N["Eb4"], 0.4), 0, 0.7), (bell(N["C4"], 0.6), 0.2, 0.9), (goo("slime/slime_08", 0.8, 2600), 0.12, 0.5),
                    (thump(190, 110, 0.4), 0.2, 0.6))                                             # two notes down, goo runs out
    s["depart_warn"] = mix(1.05, *[(bell(N["C5"], 0.28, 0.15), 0.3 * i, 0.75) for i in range(3)],
                           (sweep_noise(1.0, 260, 700, 0.5) * swell(len(T(1.0)), 0.8), 0, 0.10))  # three calm pulses, engines warm up
    s["depart_soon"] = mix(0.95, *[(bell(N["Eb5"], 0.2, 0.15), t, 0.8) for t in (0, 0.2, 0.38, 0.54, 0.68)],
                           (sweep_noise(0.95, 350, 1100, 0.5) * swell(len(T(0.95)), 0.85), 0, 0.14))   # faster, higher
    s["relay_danger"] = mix(0.5, (bell(N["G5"], 0.2, 0.2), 0, 0.8), (bell(N["C5"], 0.2, 0.2), 0.12, 0.8), (bell(N["G5"], 0.24, 0.2), 0.24, 0.8))
    s["skill_ready"] = mix(0.6, (bell(N["G4"], 0.3), 0, 0.6), (bell(N["C5"], 0.5), 0.1, 0.8))
    s["ultimate_ready"] = mix(1.0, (bell(N["C4"], 0.6), 0, 0.6), (bell(N["G4"], 0.6), 0.11, 0.65), (bell(N["C5"], 0.75), 0.22, 0.8),
                              (bell(N["Eb5"], 0.7), 0.22, 0.35))
    s["defeat"] = mix(1.7, (bell(N["G4"], 0.7), 0, 0.7), (bell(N["Eb4"], 0.7), 0.28, 0.7), (bell(N["C4"], 1.1), 0.56, 0.9),
                      (bell(N["G3"], 1.1, 0.5), 0.56, 0.5), (goo("slime/slime_08", 0.6, 1800), 0.55, 0.3))
    # --- B: my own action
    d = 0.75
    s["capture"] = mix(d, (thump(230, 120, 0.3), 0.0, 1.0), (goo("slime/slime_03", 1.15, 3200), 0.05, 0.45),
                       (osc(glide(N["C4"], N["C5"], 0.3, 0.7), 0.3, ((1, 1), (2, 0.2))) * swell(len(T(0.3)), 0.6), 0.12, 0.3),
                       (bell(N["G4"], 0.4), 0.32, 0.45), (bell(N["C5"], 0.4), 0.34, 0.4))         # heavy thump, new goo shoots up
    s["skill_cast"] = mix(0.5, (sweep_noise(0.32, 500, 2200, 0.45) * swell(len(T(0.32)), 0.55), 0, 0.22),
                          (bell(N["C5"], 0.35), 0.13, 0.7), (bell(N["G5"], 0.35, 0.1), 0.13, 0.25))
    s["turn_gooket"] = mix(0.95, (sweep_noise(0.5, 300, 1300, 0.45) * swell(len(T(0.5)), 0.7), 0, 0.2),
                           (ticks(0.5, np.linspace(0.05, 0.42, 7), 900, 0.4), 0, 0.35),
                           (clank(0.3, 330), 0.45, 0.45), (thump(260, 170, 0.25), 0.45, 0.9), (bell(N["C5"], 0.4, 0.15), 0.52, 0.35))
    s["turn_back"] = mix(0.7, (sweep_noise(0.45, 1200, 320, 0.45) * swell(len(T(0.45)), 0.3), 0, 0.2), (goo("slime/slime_05", 0.9, 2600), 0.25, 0.5),
                         (thump(220, 150, 0.2), 0.3, 0.6))
    # --- C: big moments elsewhere, the relays
    s["rival_capture"] = mix(0.5, (thump(200, 130, 0.25), 0, 0.8), (goo("slime/slime_03", 0.9, 1800), 0.04, 0.4))
    s["rival_skill"] = mix(0.55, (sweep_noise(0.4, 1500, 450, 0.45) * swell(len(T(0.4)), 0.35), 0, 0.22), (bell(N["Eb4"], 0.4), 0.12, 0.5),
                           (bell(N["Bb3"], 0.4), 0.12, 0.4))
    hexes = lambda k, a, b: np.sort(rng.uniform(a, b, k))
    s["hex_break"] = mix(1.05, (ticks(1.0, hexes(16, 0.0, 0.8) ** 0.9, 1700, 0.5, 0.25), 0, 0.6),
                         (sweep_noise(0.9, 1900, 500, 0.5) * swell(len(T(0.9)), 0.2), 0, 0.13), (thump(240, 130, 0.2), 0, 0.4))
    s["hex_build"] = mix(1.15, *[(bell(f, 0.16, 0.1), 0.09 * i, 0.32) for i, f in enumerate(
        (N["C4"], N["Eb4"], N["G4"], N["C4"] * 2, N["Eb5"], N["G5"]))], (ticks(0.8, hexes(12, 0.05, 0.75), 1300, 0.6, 0.2), 0, 0.35),
        (clank(0.25, 500), 0.68, 0.3), (thump(250, 170, 0.22), 0.68, 0.7))
    t = T(1.0)
    s["rotor_rumble"] = (filt(noise(1.0), 180, 700) * 0.9 + osc(150, 1.0, ((1, 0.5), (2, 0.6), (3, 0.4)))) \
        * (0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(np.linspace(7, 15, len(t))) / SR)) * np.linspace(0.25, 1, len(t)) ** 1.3 * env(len(t), 0.05, 0.12, 0.01)
    t = T(1.4)
    turn = osc(np.concatenate([glide(150, 235, 0.7), glide(235, 165, 0.7)]), 1.4, ((1, 0.6), (2, 0.6), (3, 0.3), (5, 0.1)))
    s["rotor_turn"] = (turn * 0.6 + 0.5 * filt(noise(1.4), 250, 1100)) * swell(len(t), 0.45) \
        + 0.35 * ticks(1.4, np.cumsum(np.concatenate([np.linspace(0.16, 0.08, 7), np.linspace(0.08, 0.17, 6)])) - 0.1, 700, 0.5, 0.05)
    s["rotor_clamp"] = mix(0.42, (clank(0.35, 360), 0, 0.6), (thump(250, 140, 0.3), 0.0, 1.0), (clank(0.25, 430), 0.09, 0.35))
    s["depart_lift"] = mix(1.5, (thump(210, 110, 0.35), 0, 0.8), (clank(0.25, 380), 0.0, 0.3),
                           (sweep_noise(1.45, 260, 1500, 0.6, 1.4) * swell(len(T(1.45)), 0.4), 0, 0.34),
                           (goo("slime/splash_14", 0.8, 2600), 0.08, 0.35),
                           (osc(glide(130, 420, 1.4, 1.3), 1.4, ((1, 0.5), (2, 0.5), (3, 0.2))) * swell(len(T(1.4)), 0.35), 0, 0.28))
    # --- D: background
    s["hover_go"] = mix(0.9, (sweep_noise(0.85, 330, 800, 0.4) * swell(len(T(0.85)), 0.5), 0, 0.25),
                        (osc(glide(180, 300, 0.85), 0.85, ((1, 0.5), (2, 0.5), (3, 0.15)), 0.01) * swell(len(T(0.85)), 0.45), 0, 0.3))
    s["hover_dock"] = mix(0.7, (osc(glide(300, 180, 0.5), 0.5, ((1, 0.5), (2, 0.5), (3, 0.15)), 0.01) * swell(len(T(0.5)), 0.3), 0, 0.3),
                          (thump(220, 160, 0.18), 0.42, 0.6))
    s["rocket_go"] = mix(0.6, (sweep_noise(0.5, 500, 1700, 0.5, 0.6) * env(len(T(0.5)), 0.02, 0.2, 1.6), 0, 0.3), (goo("slime/slime_05", 1.4, 3000), 0, 0.5),
                         (thump(240, 180, 0.12), 0, 0.5))
    s["rocket_go2"] = mix(0.6, (sweep_noise(0.5, 420, 1450, 0.5, 0.6) * env(len(T(0.5)), 0.02, 0.2, 1.6), 0, 0.3), (goo("slime/slime_14", 1.3, 3000), 0, 0.5),
                          (thump(220, 165, 0.12), 0, 0.5))
    s["rocket_hit"] = mix(0.5, (thump(210, 110, 0.25), 0, 0.9), (goo("slime/splash_15", 1.0, 2600), 0.02, 0.6))
    s["rocket_hit2"] = mix(0.5, (thump(190, 105, 0.25), 0, 0.9), (goo("slime/splash_14", 1.1, 2600), 0.02, 0.6))
    s["laser_charge"] = osc(glide(220, 520, 0.8, 1.5), 0.8, ((1, 0.7), (2, 0.35), (3, 0.1))) * swell(len(T(0.8)), 0.88)
    s["laser_ready"] = mix(0.25, (bell(N["Bb4"], 0.22, 0.1), 0, 0.7))
    t = T(1.1)
    s["laser_fire"] = filt((osc(330, 1.1, ((1, 0.7), (2, 0.4), (3, 0.25))) + osc(333.5, 1.1, ((1, 0.7), (2, 0.4)))) *
                           (0.85 + 0.15 * np.sin(2 * np.pi * 24 * t)), 200, 2600) * env(len(t), 0.03, 0.3, 0.9) \
        + mix(1.1, (sweep_noise(0.25, 2200, 700, 0.5) * env(len(T(0.25)), 0.006, 0.1, 2), 0, 0.12))
    s["bridge_fall"] = mix(0.8, (ticks(0.7, hexes(9, 0, 0.5), 620, 0.5, 0.3), 0, 0.6), (thump(200, 105, 0.35), 0.03, 0.8),
                           (sweep_noise(0.7, 900, 280, 0.5) * env(len(T(0.7)), 0.01, 0.2, 1.5), 0, 0.12))
    # --- the menu
    s["ui_tap"] = mix(0.12, (bell(N["C5"], 0.11, 0.15), 0, 0.6), (thump(330, 260, 0.05), 0, 0.5))
    s["ui_page"] = mix(0.28, (sweep_noise(0.24, 700, 1700, 0.4) * swell(len(T(0.24)), 0.4), 0, 0.16), (bell(N["G4"], 0.18, 0.1), 0.06, 0.4))
    s["ui_play"] = mix(0.55, (sweep_noise(0.3, 400, 1500, 0.45) * swell(len(T(0.3)), 0.6), 0, 0.14), (bell(N["C4"], 0.3), 0.02, 0.45),
                       (bell(N["G4"], 0.3), 0.1, 0.5), (bell(N["C5"], 0.36), 0.18, 0.6))
    s["ui_confirm"] = mix(0.4, (bell(N["G4"], 0.25), 0, 0.5), (bell(N["C5"], 0.32), 0.08, 0.65))
    s["ui_back"] = mix(0.3, (bell(N["C5"], 0.2, 0.1), 0, 0.45), (bell(N["G4"], 0.24, 0.1), 0.07, 0.5))
    s["ui_error"] = mix(0.3, (thump(260, 235, 0.12), 0, 0.8), (thump(245, 215, 0.15), 0.12, 0.8))
    return s


def loud(x):
    """The loudest 100 ms as a phone speaker plays it (a 300 Hz high-pass), RMS."""
    y = filt(x, 300, 9000)
    k = int(0.1 * SR)
    if len(y) <= k:
        return float(np.sqrt(np.mean(y ** 2)))
    c = np.cumsum(np.concatenate([[0], y ** 2]))
    return float(np.sqrt(((c[k:] - c[:-k]) / k).max()))


def main():
    os.makedirs(OUT, exist_ok=True)
    total = 0
    for name, x in sounds().items():
        x = filt(x, 90, 7500)
        # every file is levelled to the same loudness on a phone speaker (-17 dB), its peak kept under -1.5 dB: the game's
        # table (Rules.SOUND_VOL) alone decides what is louder than what
        x = x * (10 ** (-17 / 20) / (loud(x) + 1e-9))
        lim = 10 ** (-1.5 / 20)
        if np.abs(x).max() > lim * 0.8:
            x = lim * np.tanh(x / lim)
        k = int(0.004 * SR)
        x[:k] *= np.linspace(0, 1, k)
        x[-2 * k:] *= np.linspace(1, 0, 2 * k)
        pcm = (x * 32767).astype("<i2")
        p = os.path.join(OUT, name + ".wav")
        with wave.open(p, "wb") as w:
            w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        total += os.path.getsize(p)
        print(f"{name:16s} {len(x) / SR:5.2f} s  peak {20 * np.log10(np.abs(x).max() + 1e-9):6.1f} dB  phone {20 * np.log10(loud(x) + 1e-9):6.1f} dB")
    print(f"{len(os.listdir(OUT))} files, {total / 1024:.0f} KB")


if __name__ == "__main__":
    sys.exit(main())
