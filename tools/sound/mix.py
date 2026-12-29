"""SOUND PASS: mixes a stretch of a real match (tests/sound_log.gd) offline, with the sound rules of today (sfx.gd, 0.36.0) and with
the new ones (docs: SOUND-PLAN), and measures both.

    python tools/sound/mix.py <log.jsonl> <from s> <out folder> [--find]     # --find: only prints the busiest 60 s

NEW is the table the game gets (Rules.SOUND_*): class, level, gap. Levels are over the file's own loudness (every file in ooze/ is
levelled the same; the older CC0 files get LEVEL_FIX, measured the same way, so the numbers mean the same for both).
"""
import json
import os
import subprocess
import sys
import wave

import numpy as np
from scipy.signal import resample_poly

import make_sounds as ms

SR = ms.SR
LEN = 60.0
RNG = np.random.default_rng(7)

# ------------------------------------------------------------------ today's rules (sfx.gd + rules.gd, copied)
OLD_FILES = {"send": "slime/slime_05", "fight": "slime/slime_14", "hit": "impact/impactGeneric_light_000", "capture": "digital/powerUp5",
             "node_lost": "digital/phaserDown2", "rival_capture": "digital/powerUp5", "upgrade": "digital/powerUp2", "build": "digital/highUp",
             "laser": "scifi60/sfx_07a", "machinegoon": "scifi60/sfx_09a", "skill": "digital/phaseJump2", "relay_warning": "digital/tone1",
             "relay_switch": "digital/twoTone1", "fall": "slime/splash_15", "collapse_warning": "scifi60/sfx_02a",
             "collapse": "impact/impactPlate_heavy_000", "last_stand": "digital/lowThreeTone", "very_last_stand": "digital/zapThreeToneDown",
             "eliminated": "digital/highDown", "win": "digital/powerUp1"}
OLD_GAP = {"send": 0.8, "fight": 0.9, "hit": 0.7, "capture": 0.2, "node_lost": 0.25, "rival_capture": 0.8, "upgrade": 0.3, "build": 0.3,
           "laser": 0.6, "machinegoon": 1.0, "skill": 0.3, "fall": 0.6, "collapse_warning": 0.3, "collapse": 0.3, "last_stand": 1.0,
           "very_last_stand": 1.0, "eliminated": 0.5, "win": 2.0}
OLD_VOL = {"send": -16, "fight": -14, "hit": -15, "capture": -7, "node_lost": -7, "rival_capture": -18, "upgrade": -8, "build": -9,
           "laser": -14, "machinegoon": -22, "skill": -8, "relay_warning": -12, "relay_switch": -10, "fall": -14, "collapse_warning": -9,
           "collapse": -6, "last_stand": -3, "very_last_stand": -3, "eliminated": -6, "win": -3}
OLD_BED = {"send", "fight", "hit", "machinegoon", "laser", "fall", "rival_capture"}
OLD_CUES = {"capture", "node_lost", "last_stand", "very_last_stand", "eliminated", "win", "collapse"}
OLD_MUSIC_DUCK = {"capture", "last_stand", "very_last_stand", "win"}

# ------------------------------------------------------------------ the new rules: sound -> (class, level dB, gap s, files)
NEW = {
    # A danger or a decision for me
    "attack": ("A", -6, 6.0, ["ooze/attack"]), "lost": ("A", -5, 3.0, ["ooze/lost"]),
    "depart_warn": ("A", -7, 3.0, ["ooze/depart_warn"]), "depart_soon": ("A", -6, 3.0, ["ooze/depart_soon"]),
    "relay_danger": ("A", -6, 2.0, ["ooze/relay_danger"]), "skill_ready": ("A", -10, 2.0, ["ooze/skill_ready"]),
    "ultimate_ready": ("A", -8, 2.0, ["ooze/ultimate_ready"]), "last_stand": ("A", -10, 2.0, ["digital/lowThreeTone"]),
    "very_last_stand": ("A", -6, 2.0, ["digital/zapThreeToneDown"]), "win": ("A", -5, 2.0, ["digital/powerUp1"]),
    "defeat": ("A", -6, 2.0, ["ooze/defeat"]),
    # B my own action
    "capture": ("B", -7, 0.4, ["ooze/capture"]), "skill_cast": ("B", -10, 0.4, ["ooze/skill_cast"]),
    "turn_gooket": ("B", -9, 0.6, ["ooze/turn_gooket"]), "turn_back": ("B", -14, 0.6, ["ooze/turn_back"]),
    "send": ("B", -22, 1.5, ["slime/slime_05"]), "upgrade": ("B", -13, 0.5, ["digital/powerUp2"]), "build": ("B", -14, 0.5, ["digital/highUp"]),
    # C the big moments elsewhere, relays
    "rival_capture": ("C", -15, 1.5, ["ooze/rival_capture"]), "rival_skill": ("C", -14, 1.5, ["ooze/rival_skill"]),
    "rotor_rumble": ("C", -16, 2.0, ["ooze/rotor_rumble"]), "rotor_turn": ("C", -15, 2.0, ["ooze/rotor_turn"]),
    "rotor_clamp": ("C", -15, 1.0, ["ooze/rotor_clamp"]), "hex_break": ("C", -16, 1.2, ["ooze/hex_break"]),
    "hex_build": ("C", -16, 1.2, ["ooze/hex_build"]), "depart_lift": ("C", -13, 1.5, ["ooze/depart_lift"]),
    "eliminated": ("C", -9, 1.0, ["digital/highDown"]),
    # D the battle around it (the bed)
    "fight": ("D", -20, 4.0, ["slime/slime_14"]), "hit": ("D", -21, 4.0, ["impact/impactGeneric_light_000"]),
    "rocket_go": ("D", -19, 4.0, ["ooze/rocket_go", "ooze/rocket_go2"]), "rocket_hit": ("D", -18, 4.0, ["ooze/rocket_hit", "ooze/rocket_hit2"]),
    "laser_charge": ("D", -23, 6.0, ["ooze/laser_charge"]), "laser_ready": ("D", -23, 8.0, ["ooze/laser_ready"]),
    "laser_fire": ("D", -20, 5.0, ["ooze/laser_fire"]), "hover_go": ("D", -22, 2.5, ["ooze/hover_go"]), "hover_dock": ("D", -22, 2.5, ["ooze/hover_dock"]),
    "fall": ("D", -18, 4.0, ["slime/splash_15"]), "bridge_fall": ("D", -17, 3.0, ["ooze/bridge_fall"]),
}
RANK = {"A": 3, "B": 2, "C": 1, "D": 0}
VOICES = 3                  # A + B + C together
BED_VOICES = 1              # D under them
A_SPACE = 0.7               # s between two class A sounds: the next one waits (at most A_WAIT), it is not dropped
A_WAIT = 1.5
BED_HOLD = 0.35             # s the bed stays silent after a class A sound ends
CROWD = 2                   # starts within one second: beyond this a send, a rival's move or a D does not start at all
PITCH = {"A": 0.0, "B": 0.03, "C": 0.03, "D": 0.06}
TIRED_DB, TIRED_MAX, TIRED_GAPS = 2.0, 6.0, 3.0   # C / D and my sends: a sound back within 3 gaps is 2 dB softer each time, 6 at most
ATTACK_NODE_GAP = 12.0      # s: one platform calls for help once per attack
FIRST_A = ["very_last_stand", "last_stand", "win", "defeat", "lost", "relay_danger", "depart_soon", "attack", "depart_warn", "ultimate_ready", "skill_ready"]


_cache, _fix = {}, {}


def load(name):
    if name not in _cache:
        w = wave.open(os.path.join(ms.SFX, name + ".wav"))
        x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768
        if w.getnchannels() == 2:
            x = x.reshape(-1, 2).mean(1)
        if w.getframerate() != SR:
            x = resample_poly(x, SR // 100, w.getframerate() // 100)
        _cache[name] = x
    return _cache[name]


def level_fix(name):
    """dB that bring an older file to the loudness of the new ones (-17 dB on a phone speaker)."""
    if name.startswith("ooze/"):
        return 0.0
    if name not in _fix:
        _fix[name] = round(-17 - 20 * np.log10(ms.loud(load(name)) + 1e-9), 1)
    return _fix[name]


def old_plays(ev):
    """[(t, event, file, dB, pitch, stop at)] as sfx.gd plays this log today."""
    out, last, duck, voices = [], {}, -9.0, []
    for x in ev:
        e, t, side = x["e"], x["t"], x.get("side", "none")
        k = {"cannon": "laser", "rocket": "machinegoon", "rocket_hit": "machinegoon", "relay_tick": "relay_switch"}.get(e, e)
        if e == "capture":
            k = "capture" if side == "mine" else "node_lost" if x.get("was") == "mine" else "rival_capture"
        elif e == "build_done":
            k = "upgrade" if x.get("up") else "build"
        elif e == "end":
            k = "win" if side == "mine" else ""
        if k not in OLD_FILES or (k in OLD_BED and t < duck) or t - last.get(k, -99) < OLD_GAP.get(k, 0.3):
            continue
        voices = [v for v in voices if v[1] > t]
        if len(voices) >= 12 and k not in ("win", "last_stand", "very_last_stand", "eliminated", "collapse"):
            continue
        pitch = 1 + RNG.uniform(-0.06, 0.06) if k in OLD_BED else 1.0
        d = len(load(OLD_FILES[k])) / SR / pitch
        for p in out:                                           # its own repeat fades out under the new one
            if p[1] == k and p[5] > t:
                p[5] = t + 0.12
        last[k] = t
        if k in OLD_CUES:
            duck = t + 0.6
        voices.append((k, t + d))
        out.append([t, k, OLD_FILES[k], OLD_VOL[k], pitch, t + d, "D" if k in OLD_BED else "-"])
    return out


def new_wants(ev):
    """The new rules' first half: what each event asks for, [(t, sound)]."""
    w, node_attack, gone = [], {}, {}
    for x in ev:
        if x["e"] == "collapse":
            gone[x["node"]] = x["t"]
    for x in ev:
        e, t, side, mine = x["e"], x["t"], x.get("side", "none"), x.get("side") == "mine"
        k = None
        if e == "send" and mine:
            k = "send"
        elif e == "fight":
            if x["at_me"] and side == "theirs" and x["door"]:
                if t - node_attack.get(x["node"], -99) >= ATTACK_NODE_GAP:
                    w.append((t, "attack"))
                node_attack[x["node"]] = t                       # as long as it goes on it stays one attack
            k = "fight"
        elif e == "capture":
            k = "capture" if mine else "lost" if x.get("was") == "mine" else "rival_capture"
        elif e == "ready":
            k = "ultimate_ready" if x["slot"] == "ultimate" else "skill_ready"
        elif e == "skill":
            k = ("skill_cast" if mine else "rival_skill") if x.get("id") != "pivot" else None
        elif e == "turned":
            k = "turn_back" if x.get("back") else "turn_gooket"
        elif e == "build_done" and x.get("own") == "mine":
            k = "upgrade" if x.get("up") else "build"
        elif e == "relay_warning":
            if x.get("under_me"):
                w.append((t, "relay_danger"))
            k = {"rotation": "rotor_rumble"}.get(x.get("kind"))
        elif e == "relay_tick":
            k = {"rotation": "rotor_turn", "switch": "hex_break"}.get(x.get("kind"), "hover_go")
            if x.get("kind") == "switch":
                w.append((t + 0.45, "hex_build"))
        elif e == "relay_done":
            k = {"rotation": "rotor_clamp", "switch": None}.get(x.get("kind"), "hover_dock")
        elif e == "collapse_warning" and x.get("own") == "mine":
            k = "depart_warn"
            if gone.get(x["node"], 0) - t > 6:
                w.append((gone[x["node"]] - 3.0, "depart_soon"))
        elif e == "collapse":
            k = "depart_lift"
        elif e == "end":
            k = "win" if mine else "defeat"
        elif e in ("fall", "fling"):
            k = "fall"
        elif e == "deck_break":
            k = "bridge_fall"
        elif e == "cannon":
            k = "laser_fire"
        elif e in ("laser_charge", "laser_ready") and mine:
            k = e
        elif e in ("hit", "eliminated", "last_stand", "very_last_stand"):
            k = e
        elif e == "rocket":
            k = "rocket_go"
        elif e == "rocket_hit":
            k = "rocket_hit"
        if k:
            w.append((t, k))
    return sorted(w, key=lambda q: q[0])


def new_plays(ev):
    """The second half: gaps, voices, who silences whom."""
    out, last, tired, live, queue = [], {}, {}, [], []
    a_end, turn = -9.0, {}

    def play(t, k):
        nonlocal a_end
        cls, vol, gap, files = NEW[k]
        f = files[turn.get(k, 0) % len(files)]
        turn[k] = turn.get(k, 0) + 1
        back = t - last.get(k, -99) < gap * TIRED_GAPS and (cls in "CD" or k == "send")
        tired[k] = min(TIRED_MAX, tired.get(k, 0) + TIRED_DB) if back else 0.0
        pitch = 1 + RNG.uniform(-PITCH[cls], PITCH[cls]) if PITCH[cls] else 1.0
        p = [t, k, f, vol - tired[k] + level_fix(f), pitch, t + len(load(f)) / SR / pitch, cls]
        last[k] = t
        out.append(p)
        live.append(p)
        if cls == "A":
            a_end = p[5]
            for q in live:
                if q[6] == "D" and q[5] > t:
                    q[5] = t + 0.15                              # the bed goes silent under it

    def free(t, cls):
        live[:] = [q for q in live if q[5] > t]
        if cls == "D":
            return sum(q[6] == "D" for q in live) < BED_VOICES and t >= a_end + BED_HOLD
        up = [q for q in live if q[6] != "D"]
        if len(up) < VOICES:
            return True
        low = min(up, key=lambda q: (RANK[q[6]], q[0]))
        if RANK[low[6]] < RANK[cls]:
            low[5] = t + 0.12                                    # the least important, oldest one fades out for it
            live.remove(low)
            return True
        return False

    for t, k in new_wants(ev) + [(1e9, "")]:
        while queue:                                             # class A sounds waiting for their turn
            queue.sort(key=lambda q: FIRST_A.index(q[1]))
            t0, k0 = queue[0]
            when = max(t0, max([q[0] for q in out if q[6] == "A"], default=-9) + A_SPACE)
            if when > t:
                break
            queue.pop(0)
            if when - t0 <= A_WAIT and when - last.get(k0, -99) >= NEW[k0][2] and free(when, "A"):
                play(when, k0)
        if not k:
            break
        cls, _, gap, _ = NEW[k]
        if cls == "A":
            queue.append((t, k))
        elif (cls == "D" or k in ("send", "rival_capture", "rival_skill")) and sum(t - q[0] < 1.0 for q in out[-6:]) >= CROWD:
            continue
        elif t - last.get(k, -99) >= gap and free(t, cls):
            play(t, k)
    # (the queue is looked at when the next event comes; the game does it every frame)
    return sorted(out, key=lambda p: p[0])


def render(plays, t0, music=None, duck=lambda k, cls: False, duck_db=0.0):
    n = int(LEN * SR)
    out = np.zeros(n)
    g = np.ones(n)
    for t, k, f, vol, pitch, stop, cls in plays:
        i = int((t - t0) * SR)
        if i < 0 or i >= n:
            continue
        x = load(f)
        m = int(len(x) / pitch)
        x = np.interp(np.arange(m) * pitch, np.arange(len(x)), x)
        cut = int((stop - t) * SR)
        if cut < m:                                              # faded out early
            k0 = max(1, int(0.12 * SR))
            x = x[:max(cut, k0)]
            x[-k0:] *= np.linspace(1, 0, k0)
        x = x[:n - i] * 10 ** (vol / 20)
        out[i:i + len(x)] += x
        if duck(k, cls):
            a, h, r = int(0.2 * SR), int(max(0.5, stop - t) * SR), int(0.8 * SR)
            dip = np.concatenate([np.linspace(0, 1, a), np.ones(h), np.linspace(1, 0, r)])[:n - i]
            g[i:i + len(dip)] = np.minimum(g[i:i + len(dip)], 10 ** (duck_db / 20 * dip))
    return out if music is None else out + music[:n] * g


def music(path, start):
    import imageio_ffmpeg
    raw = subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-ss", str(start), "-i", path, "-t", str(LEN + 1), "-ac", "1", "-ar", str(SR),
                          "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(float)


def write_mp3(x, path, kbps=112):
    import imageio_ffmpeg
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-b:a", f"{kbps}k", path],
                   input=x.astype("<f4").tobytes(), check=True)


def measure(x, plays, t0):
    win = [p for p in plays if t0 <= p[0] < t0 + LEN]
    k = int(0.1 * SR)
    phone = ms.filt(x, 300, 9000)
    r = np.sqrt(np.add.reduceat(phone ** 2, np.arange(0, len(x) - k, k)) / k)
    starts = np.array([p[0] for p in win])
    per_s = [int(((starts >= t0 + i) & (starts < t0 + i + 1)).sum()) for i in range(int(LEN))]
    same = [max([0] + [sum(1 for q in win if q[0] <= p[0] < q[5]) for p in win])]
    hf = np.abs(np.fft.rfft(x)) ** 2
    fr = np.fft.rfftfreq(len(x), 1 / SR)
    return {"sounds": len(win), "per_s": round(len(win) / LEN, 2), "busiest_s": max(per_s), "together": same[0],
            "quiet_pct": round(100 * float(np.mean(r < 10 ** (-50 / 20)))), "peak_db": round(float(20 * np.log10(np.abs(x).max() + 1e-9)), 1),
            "loudest_db": round(float(20 * np.log10(r.max() + 1e-9)), 1), "typical_db": round(float(20 * np.log10(np.sqrt(np.mean(r ** 2)) + 1e-9)), 1),
            "above_4k_pct": round(100 * float(hf[fr > 4000].sum() / hf[(fr > 300)].sum()), 1), "timeline": per_s}


def read(path):
    return [json.loads(s) for s in open(path, encoding="utf-8")]


if __name__ == "__main__":
    ev = read(sys.argv[1])
    old, new = old_plays(ev), new_plays(ev)
    end = ev[-1]["t"]
    best = []
    for t0 in range(20, max(21, int(end - LEN)), 5):
        w = [p for p in new if t0 <= p[0] < t0 + LEN]
        best.append((len({p[1] for p in w}), len(w), sum(t0 <= p[0] < t0 + LEN for p in old), t0, sorted({p[1] for p in w})))
    for b in sorted(best, reverse=True)[:4]:
        print(b)
