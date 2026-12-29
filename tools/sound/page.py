"""SOUND PASS: builds the listening page (one HTML file, sounds inside) from a match log.
    python tools/sound/page.py <out.html> <soundtrack.ogg> <log.jsonl> <from s> <title> <what happens> [<log> <from s> <title> <what happens> ...]"""
import base64
from concurrent.futures import ThreadPoolExecutor
import html
import json
import os
import sys
import tempfile

import numpy as np

import make_sounds as ms
import mix

GAIN = 10 ** (3 / 20)       # the page plays everything 3 dB up (the game's VOLUME does the rest); same for old and new
ALONE = [  # (heading, [(sound, words)])
    ("For you: danger or a decision", [("attack", "Your platform is attacked"), ("lost", "You lose a platform"), ("depart_warn", "Your platform leaves in 10 seconds"),
     ("depart_soon", "Your platform leaves in 3 seconds"), ("relay_danger", "The bridge under your units is about to move"), ("skill_ready", "Skill ready"),
     ("ultimate_ready", "Ultimate ready"), ("defeat", "Defeat (silent today)")]),
    ("Your own actions", [("capture", "You capture a platform"), ("skill_cast", "You use a skill"), ("turn_gooket", "Your vat becomes a Gooket"), ("turn_back", "It turns back into a vat")]),
    ("Relays", [("hex_break", "Hexagon switch: old bridge breaks up"), ("hex_build", "Hexagon switch: new bridge builds up"), ("rotor_rumble", "Rotor: rumble before the turn"),
     ("rotor_turn", "Rotor: the turn"), ("rotor_clamp", "Rotor: clamps close"), ("hover_go", "Hover bridge leaves"), ("hover_dock", "Hover bridge arrives")]),
    ("The opponent and Last Stand", [("rival_capture", "The opponent captures"), ("rival_skill", "The opponent uses a skill"), ("depart_lift", "A platform lifts off")]),
    ("Battle in the background", [("rocket_go", "Gooket fires"), ("rocket_go2", "Gooket fires, second version"), ("rocket_hit", "Gooket hits"), ("rocket_hit2", "Gooket hits, second version"),
     ("laser_charge", "Laser charges"), ("laser_ready", "Laser ready"), ("laser_fire", "Laser fires"), ("bridge_fall", "A bridge breaks")]),
    ("Menu", [("ui_tap", "Tap"), ("ui_page", "Change page"), ("ui_play", "PLAY selector opens"), ("ui_confirm", "Confirm"), ("ui_back", "Back"), ("ui_error", "Order refused")]),
]


def b64(x):
    p = os.path.join(tempfile.mkdtemp(), "a.mp3")
    mix.write_mp3(x, p)
    return "data:audio/mpeg;base64," + base64.b64encode(open(p, "rb").read()).decode()


def match(i, log, t0, song):
    """One minute of a match: its clips (key, name, sound) and the measured rows."""
    t0 = float(t0)
    ev = mix.read(log)
    old, new = mix.old_plays(ev), mix.new_plays(ev)
    clips = [(f"old{i}", "Today", mix.render(old, t0) * GAIN, old), (f"new{i}", "New", mix.render(new, t0) * GAIN, new)]
    m = mix.music(song, 30.0) * 10 ** (-6 / 20) * 10 ** (-10.5 / 20)
    clips.append((f"newm{i}", "New, with music", mix.render(new, t0, m, lambda k, c: c == "A", -5.0) * GAIN, new))
    rows = []
    for key, name, x, plays in clips:
        assert np.abs(x).max() < 0.99, (key, "clips", np.abs(x).max())
        rows.append(mix.measure(x, plays, t0))
        print(key, {k: v for k, v in rows[-1].items() if k != "timeline"})
    for name, plays in (("old", old), ("new", new)):
        c = {}
        for p in plays:
            if t0 <= p[0] < t0 + mix.LEN:
                c[p[6] + " " + p[1]] = c.get(p[6] + " " + p[1], 0) + 1
        print(name, json.dumps(dict(sorted(c.items()))))
    return clips, rows


def block(i, song, log, t0, title, what):
    clips, (o, n, _) = match(i, log, t0, song)
    big = "".join(f'<div class=c><h3>{name}</h3><button class=big data-a="{key}"><b>▶</b>Play 60 s</button><progress id="p-{key}" max=60 value=0></progress>'
                  f'<audio id="{key}" preload="auto" src="{b64(x)}"></audio></div>' for key, name, x, _ in clips)
    rows = "".join(f"<tr><td>{w}</td><td>{o[k]}{u}</td><td>{n[k]}{u}</td></tr>" for w, k, u in (
        ("Sounds in 60 seconds", "sounds", ""), ("Most in one second", "busiest_s", ""), ("Most at the same time", "together", ""),
        ("Loudest moment, phone speaker", "loudest_db", " dB"), ("Average level, phone speaker", "typical_db", " dB"), ("Nearly silent time", "quiet_pct", " %")))
    return (f"<h2 class=m>{html.escape(title)}</h2><p>{html.escape(what)}</p><div class=r>{big}</div><table><tr><th></th><th>Today</th><th>New</th></tr>{rows}</table>")


def main(out, song, *matches):
    blocks = "".join(block(i // 4, song, *matches[i:i + 4]) for i in range(0, len(matches), 4))
    alone_peak = {}
    names = [n for _, items in ALONE for n, _ in items]
    level = 10 ** (-3 / 20)
    with ThreadPoolExecutor(8) as pool:
        data = dict(zip(names, pool.map(b64, [mix.load("ooze/" + n) * level for n in names])))
    parts = []
    for head, items in ALONE:
        btn = ""
        for s, words in items:
            x = mix.load("ooze/" + s) * level
            alone_peak[s] = round(float(20 * np.log10(np.abs(x).max())), 1)
            btn += f'<button data-a="{s}"><b>▶</b>{html.escape(words)}</button><audio id="{s}" preload="auto" src="{data[s]}"></audio>'
        parts.append(f"<h2>{html.escape(head)}</h2><div class=g>{btn}</div>")
    print("alone: loudest peak", max(alone_peak.values()), "files", len(alone_peak))
    page = f"""<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Ooze sounds: old and new</title>
<style>body{{background:#14110f;color:#efe6d8;font:17px/1.45 system-ui,sans-serif;margin:0 auto;max-width:900px;padding:20px}}h1{{margin:0 0 4px;font-size:27px}}h2{{font-size:19px;margin:26px 0 8px;color:#e0a765}}
.m{{font-size:22px;color:#efe6d8}}h3{{margin:0 0 8px;font-size:19px}}p{{margin:4px 0 14px;color:#c9bda9}}.g{{display:grid;grid-template-columns:repeat(auto-fill,minmax(250px,1fr));gap:8px}}.r{{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:12px}}
.c{{background:#211c18;border:1px solid #4a3a29;border-radius:12px;padding:14px}}button{{font:inherit;color:inherit;background:#2b241e;border:1px solid #5b4630;border-radius:10px;padding:12px;min-height:48px;text-align:left;cursor:pointer;width:100%}}
button b{{color:#e0a765;margin-right:10px}}button.on{{background:#5b3f1f;border-color:#e0a765}}button:focus-visible{{outline:2px solid #fff}}progress{{width:100%;height:6px;margin-top:10px;accent-color:#e0a765}}
table{{border-collapse:collapse;width:100%}}td,th{{text-align:left;padding:7px 8px;border-bottom:1px solid #3a2e22}}td+td,th+th{{text-align:right}}</style>
<h1>Ooze sounds: today and new</h1><p>Two real matches, 60 seconds each. Set your normal volume, then switch between the buttons.</p>
{blocks}
<h2 style="font-size:22px;color:#efe6d8">Every new sound alone</h2><p>All at the same loudness here. In the match the background ones are much softer.</p>{''.join(parts)}
<script>const all=[...document.querySelectorAll('audio')];document.querySelectorAll('button').forEach(b=>{{const a=document.getElementById(b.dataset.a);
b.onclick=()=>{{const was=!a.paused;all.forEach(x=>{{x.pause();x.currentTime=0}});if(!was)a.play()}};a.onplay=()=>b.classList.add('on');a.onpause=a.onended=()=>b.classList.remove('on');
const p=document.getElementById('p-'+b.dataset.a);if(p)a.ontimeupdate=()=>p.value=a.currentTime}})</script></html>"""
    open(out, "w", encoding="utf-8").write(page)
    print(out, round(os.path.getsize(out) / 1e6, 1), "MB")


if __name__ == "__main__":
    main(*sys.argv[1:])
