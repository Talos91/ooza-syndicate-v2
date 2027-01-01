"""Do taps land on what is SEEN, after the screen changed size (a foldable opened or closed, fullscreen, a rotation)?
A real Web export in headless Chrome as an Android phone with touch (own temp profile, muted, never on screen), run with --tap-probe
(scripts/tap_probe.gd): magenta marks on every node / key, found in the BROWSER's screenshot and tapped there through CDP touches; the game says
what it picked. PASS = every mark seen is picked, within TOL of its centre.
  python tests/web_tap_check.py <web export folder> [match|menu|all] [only this case] [--shots=<folder>] [--chain=<cases per page>] [--taps=1: with the tester's ?taps lines] [--head=<html tried in the page head>]
Needs: Chrome, pip websockets numpy pillow scipy. Exit 0 = all passed."""
import asyncio, base64, functools, http.server, io, json, os, re, shutil, subprocess, sys, tempfile, threading, time, urllib.request
import numpy as np
from PIL import Image
from scipy import ndimage as nd
A = [a for a in sys.argv[1:] if not a.startswith("--")]; OPT = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
WEB = A[0]; WHAT = A[1] if len(A) > 1 else "all"; ONLY = A[2] if len(A) > 2 else ""; SHOTS = OPT.get("shots", "")
MAP = OPT.get("map", "Y-06-strait-2"); TOL = {"match": 2.0, "menu": 9.0}   # CSS px: in a match between the mark SEEN and the spot the press is taken for; in a menu to the key's centre
CHROME = OPT.get("chrome", r"C:\Program Files\Google\Chrome\Application\chrome.exe")
UA = "Mozilla/5.0 (Linux; Android 16; SM-F966B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36"
F, I, P, T = (840, 360, 3), (1092, 984, 2), (984, 1092, 2), (360, 840, 3)   # Fold7: cover sideways, inner (both ways up), cover upright
# a step: (w, h, dpr) | "full" | "exit" | seconds to wait; the marks are tapped after every "tap"
CASES = {
    "start-folded": [F, "tap"], "folded-bar": [F, (840, 304, 3), "tap", F, "tap"], "folded-full-cutout": [F, "full", ("cut", 32, 0), "tap", ("cut", 0, 32), "tap", ("cut", 0, 0), "exit", "tap"],
    "folded-app-switch": [F, "away", "tap"], "folded-turned": [F, T, 0.6, F, "tap"], "start-open": [I, "tap"],
    "unfold": [F, "tap", I, "tap"], "unfold-upright": [F, P, "tap"], "fold": [I, "tap", F, "tap"], "there-and-back": [F, I, "tap", F, "tap", I, "tap"],
    "unfold-two-steps": [F, (840, 984, 3), 0.15, I, "tap"], "unfold-late-dpr": [F, (1092, 984, 3), 1.0, I, "tap"], "unfold-dpr-first": [F, (840, 360, 2), 0.5, I, "tap"],
    "unfold-via-upright": [F, T, 0.3, P, 0.4, I, "tap"], "unfold-slow": [F, (840, 700, 2), 1.5, P, 1.5, I, "tap"], "flutter": [F, I, 0.05, F, 0.05, I, 0.05, P, 0.05, I, "tap"],
    "full-unfold": [F, "full", "tap", I, "tap"], "full-unfold-exit": [F, "full", I, "tap", "exit", "tap"], "unfold-then-full": [F, I, "full", "tap"], "full-fold": [I, "full", "tap", F, "tap"],
    # an open Fold draws its 3D at full size and falls back to the scaled path when it is too slow for 8 s (PerfProfile._hi_check)
    "open-slow-phone": [I, ("cpu", 20), 14.0, ("cpu", 1), "tap", F, "tap", I, "tap"], "unfold-seconds-later": [F, I, "tap", 6.0, "tap"],
    "fold-pinch": [I, F, "tap", "pinch", "tap"], "unfold-pinch": [F, I, "pinch", "tap"],
    "bars": [(840, 304, 3), "tap", F, "tap", (1092, 900, 2), "tap", I, "tap"],
}
# only when named: a whole match in real time, every seat the AI's (--demo), the screen never changed: does anything move by itself?
LONG = {"whole-match": [F, ("watch", int(OPT.get("secs", 330)))]}


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
    def end_headers(self): self.send_header("Cache-Control", "no-store"); super().end_headers()


def away(dbg, s=3):
    """Another tab in front for s seconds, then back (the page is hidden and shown again, as when the player switches apps)."""
    get = lambda path, m="GET": urllib.request.urlopen(urllib.request.Request("http://127.0.0.1:%d/json%s" % (dbg, path), method=m), timeout=10).read()
    me = [t for t in json.loads(get("")) if t["type"] == "page"][0]["id"]; other = json.loads(get("/new?about:blank", "PUT"))["id"]
    get("/activate/" + other); time.sleep(s); get("/activate/" + me); get("/close/" + other)


def marks(im):      # pure magenta, round or square, whole
    a = np.asarray(im).astype(int); m = (a[..., 0] > 235) & (a[..., 2] > 235) & (a[..., 1] < 25); lab, cnt = nd.label(m); out = []
    for i, z in enumerate(nd.find_objects(lab)):
        h, w = z[0].stop - z[0].start, z[1].stop - z[1].start; n = (lab[z] == i + 1).sum()
        if min(w, h) >= 8 and 0.8 < w / h < 1.25 and n > 0.72 * w * h: out.append(((z[1].start + z[1].stop) / 2, (z[0].start + z[0].stop) / 2))
    return out


async def run(kind, name, steps, port, dbg):
    import websockets
    prof = tempfile.mkdtemp(prefix="ooze-tap-"); w, h, d = steps[0]; bad = []; notes = []
    p = subprocess.Popen([CHROME, "--headless=new", "--remote-debugging-port=%d" % dbg, "--user-data-dir=" + prof, "--use-angle=d3d11", "--enable-gpu", "--ignore-gpu-blocklist",
                          "--mute-audio", "--no-first-run", "--window-size=1400,1200", "about:blank"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        url = ""
        for _ in range(80):
            try: url = [t for t in json.load(urllib.request.urlopen("http://127.0.0.1:%d/json" % dbg)) if t["type"] == "page"][0]["webSocketDebuggerUrl"]; break
            except Exception: await asyncio.sleep(0.25)
        async with websockets.connect(url, max_size=300_000_000) as ws:
            mid = [0]; pending = {}; logs = []; view = [None]; probes = asyncio.Queue(); aims = []

            async def reader():
                async for raw in ws:
                    m = json.loads(raw)
                    if m.get("id") in pending: pending.pop(m["id"]).set_result(m.get("result", m)); continue
                    if m.get("method") == "Runtime.consoleAPICalled":
                        s = " ".join(str(a.get("value", "")) for a in m["params"]["args"]); logs.append(s)
                        if s.startswith("TAPVIEW "): view[0] = json.loads(s[8:])
                        elif s.startswith("TAPAIM "): aims.append(json.loads(s[7:]))
                        elif s.startswith("TAPPROBE "): probes.put_nowait(json.loads(s[9:]))
            rt = asyncio.create_task(reader())

            async def cmd(method, **params):
                mid[0] += 1; f = asyncio.get_event_loop().create_future(); pending[mid[0]] = f
                await ws.send(json.dumps({"id": mid[0], "method": method, "params": params})); return await f

            async def js(x, gesture=False): return (await cmd("Runtime.evaluate", expression=x, returnByValue=True, awaitPromise=True, userGesture=gesture)).get("result", {}).get("value")

            async def screen(s):
                land = s[0] >= s[1]
                await cmd("Emulation.setDeviceMetricsOverride", width=s[0], height=s[1], deviceScaleFactor=s[2], mobile=True, screenWidth=s[0], screenHeight=s[1],
                          screenOrientation={"type": "landscapePrimary" if land else "portraitPrimary", "angle": 90 if land else 0})

            async def look():
                r = await cmd("Page.captureScreenshot", format="png"); return Image.open(io.BytesIO(base64.b64decode(r["data"]))).convert("RGB")

            async def taps(n):
                await asyncio.sleep(1.6)
                for _ in range(8):                      # (a page still building itself: until every target is on the picture)
                    im = await look()
                    if len(marks(im)) >= len((view[0] or {}).get("at", [])) - 1: break
                    await asyncio.sleep(0.7)
                if SHOTS: os.makedirs(SHOTS, exist_ok=True); im.save(os.path.join(SHOTS, "%s-%s-%d.png" % (kind, name, n)))
                c = json.loads(await js("(()=>{const c=document.querySelector('canvas'),r=c.getBoundingClientRect(),v=visualViewport;return JSON.stringify({rect:[r.x,r.y,r.width,r.height],canvas:[c.width,c.height],inner:[innerWidth,innerHeight],dpr:devicePixelRatio,screen:[screen.width,screen.height],vv:[v.width,v.height,v.scale,v.offsetLeft,v.offsetTop],scroll:[scrollX,scrollY],full:!!document.fullscreenElement,rot:!!(document.getElementById('ooze-rotate')||{hidden:true}).hidden})})()"))
                k = im.width / c["inner"][0]; spots = [(x / k, y / k) for x, y in marks(im)]
                v = view[0]; off = []; miss = 0; own = None; dr = ""; worst = {}
                while not probes.empty(): probes.get_nowait()
                for x, y in spots:
                    await cmd("Input.dispatchTouchEvent", type="touchStart", touchPoints=[{"x": x, "y": y, "id": 1}]); q = None
                    try: q = await asyncio.wait_for(probes.get(), 3)   # (held until the game answered: a lift in the same frame hides the send it began)
                    except asyncio.TimeoutError: pass
                    await cmd("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[])
                    if q is None: miss += 1; notes.append("no answer at %.0f,%.0f" % (x, y)); continue
                    v = view[0]; got = str(q.get("node", q.get("key"))); s = c["inner"][0] / v["view"][0]
                    if "gx" in q and got in v["at"]:       # the mark on the browser's picture against the ground the match read there
                        e = ((q["gx"] * s - x) ** 2 + (q["gy"] * s - y) ** 2) ** 0.5; worst[got] = max(worst.get(got, 0), e)
                    elif got in v["at"]: e = ((q["x"] - v["at"][got][0]) ** 2 + (q["y"] - v["at"][got][1]) ** 2) ** 0.5 * s
                    else: e = 999.0
                    off.append(e)
                    if "took" in q and str(q["took"]) != got: miss += 1; notes.append("tap %.0f,%.0f css is on node %s, the match took %s (over the HUD: %s)" % (x, y, got, q["took"], q["hud"]))
                    if q.get("drag", -1) >= 0: own = (got, x, y)
                    if e > TOL[kind]: notes.append("tap %.0f,%.0f css -> game %.0f,%.0f picks '%s' (%.0f css px off)" % (x, y, q["x"], q["y"], got, e))
                if own:                                 # the send gesture: from the own node over every other one, back home, let go
                    good = 0; k2 = c["inner"][0] / v["view"][0]; here = {g: min(spots, key=lambda t: (t[0] - a[0] * k2) ** 2 + (t[1] - a[1] * k2) ** 2) for g, a in v["at"].items()}
                    here = {g: t for g, t in here.items() if abs(t[0] - v["at"][g][0] * k2) < 12 and abs(t[1] - v["at"][g][1] * k2) < 12 or g == own[0]}   # (a mark hidden under a text or the ?taps cross is not a place to drag to)
                    await asyncio.sleep(0.6); await cmd("Input.dispatchTouchEvent", type="touchStart", touchPoints=[{"x": own[1], "y": own[2], "id": 1}])
                    for g, (x, y) in here.items():
                        if g == own[0]: continue
                        aims.clear(); await cmd("Input.dispatchTouchEvent", type="touchMove", touchPoints=[{"x": x, "y": y, "id": 1}]); await asyncio.sleep(0.25)
                        if aims and str(aims[-1]["to"]) == g: good += 1
                        else: miss += 1; notes.append("drag to node %s at %.0f,%.0f css aims at %s" % (g, x, y, aims[-1:]))
                    await cmd("Input.dispatchTouchEvent", type="touchMove", touchPoints=[{"x": own[1], "y": own[2], "id": 1}]); await cmd("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[])
                    dr = "  drags %d/%d" % (good, len(here) - 1)
                elif kind == "match": dr = "  no own node taken"
                ok = bool(off) and miss == 0 and max(off) <= TOL[kind] and len(spots) >= min(4, len(v["at"]))
                print("%s %-5s %-20s #%d  marks %2d/%2d  worst %5.1f css px  inner %s dpr %s canvas %s rect %s  game window %s view %s 3D %s%s%s" % ("PASS" if ok else "FAIL", kind, name, n, len(spots), len(v["at"]),
                      max(off) if off else -1, c["inner"], c["dpr"], c["canvas"], [round(z, 1) for z in c["rect"]], v["window"], [round(z) for z in v["view"]], str(v["sub"]) + dr, "  FULL" if c["full"] else "", "" if c["vv"][2] == 1 and c["scroll"] == [0, 0] else "  vv %s scroll %s" % (c["vv"], c["scroll"])), flush=True)
                if worst:                               # the third of the nodes highest on the screen
                    hi = sorted((g for g in worst), key=lambda g: v["at"][g][1])[:max(1, len(worst) // 3)]; print("      top nodes: worst %.1f css px; presses %d" % (max(worst[g] for g in hi), len(off)), flush=True)
                if SHOTS and "taps" in OPT: await asyncio.sleep(0.4); (await look()).save(os.path.join(SHOTS, "%s-%s-%d-taps.png" % (kind, name, n)))
                if not ok: bad.append(n); [print("      " + t) for t in notes[:6]]
                notes.clear()

            async def watch(secs):                     # every view change is printed; every 2 s one press on the mark of the highest node, then the next
                t1 = time.time(); was = None; worst = 0.0; n = 0; over = 0; moved = 0
                while time.time() - t1 < secs:
                    v = view[0]; k = {x: v[x] for x in ("view", "window", "sub", "sub2d")}; at = v["at"]; t = time.time() - t1; s = (await js("innerWidth")) / v["view"][0]
                    if was is None or was[0] != k or any(abs(at[g][0] - was[1][g][0]) + abs(at[g][1] - was[1][g][1]) > 1 for g in at if g in was[1]):
                        moved += was is not None; print("      %5.0f s  %s %s  nodes moved up to %.1f css px" % (t, "start" if was is None else "CHANGED", k, 0 if was is None else max(abs(at[g][0] - was[1][g][0]) + abs(at[g][1] - was[1][g][1]) for g in at if g in was[1]) * s), flush=True)
                        was = (k, at)
                    g = sorted(at, key=lambda g: at[g][1])[n % max(1, len(at))]; x, y = at[g][0] * s, at[g][1] * s
                    while not probes.empty(): probes.get_nowait()
                    await cmd("Input.dispatchTouchEvent", type="touchStart", touchPoints=[{"x": x, "y": y, "id": 1}]); await cmd("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[])
                    try: q = await asyncio.wait_for(probes.get(), 3)
                    except asyncio.TimeoutError: q = {}
                    if "gx" in q:
                        e = ((q["gx"] * s - x) ** 2 + (q["gy"] * s - y) ** 2) ** 0.5; n += 1; over += str(q["node"]) != g
                        if abs(e - worst) > 2 and e > worst: print("      %5.0f s  press on node %s read %.1f css px away, taken as node %s" % (t, g, e, q["node"]), flush=True)
                        worst = max(worst, e)
                    await asyncio.sleep(2)
                ok = n > 0 and worst <= TOL["match"] and over == 0
                print("%s whole match, %d s: view changed by itself %d times; presses %d, another node or none %d, worst %.1f css px" % ("PASS" if ok else "FAIL", secs, moved, n, over, worst), flush=True)
                if not ok: bad.append("watch")

            for c in ("Runtime.enable", "Page.enable"): await cmd(c)
            await screen(steps[0]); await cmd("Emulation.setTouchEmulationEnabled", enabled=True, maxTouchPoints=5); await cmd("Emulation.setUserAgentOverride", userAgent=UA, platform="Android")
            await cmd("Page.addScriptToEvaluateOnNewDocument", source="try{sessionStorage.setItem('ooze20-windowed','1')}catch(e){}")
            await cmd("Page.navigate", url="http://127.0.0.1:%d/tap-%s.html%s" % (port, kind, "?taps" if "taps" in OPT else ""))
            t0 = time.time()
            while view[0] is None or not view[0]["at"]:
                await asyncio.sleep(0.3)
                if time.time() - t0 > 150: print("FAIL %s %s: the game did not start\n   %s" % (kind, name, "\n   ".join(logs[-8:]))); return 1
            while len(marks(await look())) < 4:         # (the loading picture lies over the game until the first frames are drawn)
                await asyncio.sleep(1.0)
                if time.time() - t0 > 200: print("FAIL %s %s: no marks on the first picture" % (kind, name)); return 1
            await asyncio.sleep(1.0); n = 0
            for s in steps[1:]:
                if isinstance(s, str) and s[0] == "@": name = s[1:]; n = 0
                elif s[0] == "cpu" if isinstance(s, tuple) else False: await cmd("Emulation.setCPUThrottlingRate", rate=s[1])
                elif s[0] == "cut" if isinstance(s, tuple) else False: await cmd("Emulation.setSafeAreaInsetsOverride", insets={"top": 0, "left": s[1], "bottom": 0, "right": s[2]})
                elif s == "away": await asyncio.to_thread(away, dbg); print("      away and back: page %s" % await js("document.visibilityState"), flush=True)
                elif s[0] == "watch" if isinstance(s, tuple) else False: await watch(s[1])
                elif s == "tap": n += 1; await taps(n)
                elif s == "full": await js("document.documentElement.requestFullscreen({navigationUI:'hide'}).then(()=>1,e=>String(e))", True); await asyncio.sleep(0.8)
                elif s == "exit": await js("document.exitFullscreen().then(()=>1,e=>String(e))", True); await asyncio.sleep(0.8)
                elif s == "pinch": await cmd("Input.synthesizePinchGesture", x=500, y=200, scaleFactor=1.6, gestureSourceType="touch"); await asyncio.sleep(0.5)
                elif isinstance(s, tuple): await screen(s)
                else: await asyncio.sleep(s)
            rt.cancel()
            [print("      " + l[:200]) for l in logs if "hi tier dropped" in l or "TOUCHGUARD" in l]
            err = [l for l in logs if "SCRIPT ERROR" in l]
            if err: print("      script errors: %d  %s" % (len(err), err[0][:200])); bad.append("script")
    finally:
        p.kill(); await asyncio.sleep(0.6); shutil.rmtree(prof, ignore_errors=True)
    return len(bad)


def main():
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=WEB)); threading.Thread(target=srv.serve_forever, daemon=True).start()
    html = open(os.path.join(WEB, "index.html"), encoding="utf-8").read(); bad = 0; kinds = ["match", "menu"] if WHAT == "all" else [WHAT]
    base = ["--", "--no-notice", "--no-account", "--no-telemetry", "--tap-probe"]
    for k in kinds:
        t = re.sub(r'"args":\[[^\]]*\]', lambda m: '"args":' + json.dumps(base + (["--map=res://maps4/%s.json" % MAP, "--seed=1"] + (["--demo"] if ONLY in LONG else []) if k == "match" else [])), html)
        open(os.path.join(WEB, "tap-%s.html" % k), "w", encoding="utf-8").write(t.replace("</head>", OPT.get("head", "") + "</head>").replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""'))
    i = 0
    for k in kinds:
        cases = [(ONLY, LONG[ONLY])] if ONLY in LONG else [(n, c) for n, c in CASES.items() if not ONLY or re.fullmatch(ONLY, n)]
        if "chain" in OPT:      # one page for up to N cases, one after the other (faster; and what one leaves behind meets the next)
            g = int(OPT["chain"]); cases = [(cases[j][0], cases[j][1] + [z for n, c in cases[j + 1:j + g] for z in ["@" + n, *(["exit"] if "full" in str(cases) else []), c[0], 0.6, *c[1:]]]) for j in range(0, len(cases), g)]
        for name, steps in cases:
            i += 1; bad += asyncio.run(run(k, name, steps, srv.server_address[1], 9500 + (os.getpid() + i) % 400))
    print("web_tap_check: " + ("PASS" if bad == 0 else "%d FAILED" % bad)); sys.exit(1 if bad else 0)


main()
