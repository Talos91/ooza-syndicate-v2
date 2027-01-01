"""THE TOUCH POINT in a REAL online room on this PC: server/relay.py locally, the web export in two headless Chromes (host + guest). While the match runs
the screens change the way phones change them (browser bar, unfold, fold, turn, fullscreen, back from another app); after each change every node is pressed
where the BROWSER's picture shows it and a send is dragged over every other node. PASS = the press is taken for the spot seen, within 2 CSS px, right node.
  python tests/web_touch_online.py <web export folder> <shots folder>
Needs Chrome, pip websockets numpy pillow scipy. Exit 0 = all passed. The offline cases: tests/web_tap_check.py match."""
import asyncio, base64, functools, http.server, io, json, os, re, shutil, socket, subprocess, sys, tempfile, threading, time, urllib.request
import numpy as np, websockets
from PIL import Image
from scipy import ndimage as nd
WEB, OUT = sys.argv[1], sys.argv[2]; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.makedirs(OUT, exist_ok=True)
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"; W, H = 844, 390; FOLDED = (840, 360, 3); bad = 0; TOL = 2.0
# name -> steps: (w, h, dpr) | "full" | "exit" | "away" (another app for 3 s)
CASES = [("as started, folded", []), ("browser bar in", [(840, 304, 3)]), ("browser bar out", [(840, 360, 3)]), ("fullscreen", ["full"]), ("cut-out left", [("cut", 32, 0)]), ("cut-out right", [("cut", 0, 32)]),
         ("back from another app", ["away"]), ("out of fullscreen", ["exit", ("cut", 0, 0)]), ("turned and back", [(360, 840, 3), 0.6, (840, 360, 3)]), ("unfolded", [(1092, 984, 2)]), ("folded again", [(840, 360, 3)])]


class Server(http.server.ThreadingHTTPServer): request_queue_size = 128      # (two pages load at once: the default of 5 refuses script files)


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass


def ok(good, text):
    global bad; bad += not good; print(("PASS  " if good else "FAIL  ") + text, flush=True)


def port():
    s = socket.socket(); s.bind(("127.0.0.1", 0)); p = s.getsockname()[1]; s.close(); return p


class Page:
    async def open(self, name, url):
        self.name = name; self.prof = tempfile.mkdtemp(prefix="ooze-chat-"); dbg = port(); self.logs = []; self.id = 0; self.wait = {}
        self.p = subprocess.Popen([CHROME, "--headless=new", "--remote-debugging-port=%d" % dbg, "--user-data-dir=" + self.prof, "--use-angle=d3d11", "--enable-gpu", "--ignore-gpu-blocklist",
                                   "--mute-audio", "--no-first-run", "--window-size=1400,1200", "about:blank"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(80):
            try: u = [t for t in json.load(urllib.request.urlopen("http://127.0.0.1:%d/json" % dbg)) if t["type"] == "page"][0]["webSocketDebuggerUrl"]; break
            except Exception: await asyncio.sleep(0.25)
        self.ws = await websockets.connect(u, max_size=300_000_000); self.rt = asyncio.create_task(self.read())
        for c in ("Runtime.enable", "Page.enable"): await self.cmd(c)
        await self.cmd("Emulation.setDeviceMetricsOverride", width=W, height=H, deviceScaleFactor=3, mobile=True, screenWidth=W, screenHeight=H, screenOrientation={"type": "landscapePrimary", "angle": 90})
        await self.cmd("Emulation.setTouchEmulationEnabled", enabled=True, maxTouchPoints=5)
        await self.cmd("Emulation.setUserAgentOverride", userAgent="Mozilla/5.0 (Linux; Android 16; Pixel 9) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36", platform="Android")
        await self.cmd("Page.addScriptToEvaluateOnNewDocument", source="try{sessionStorage.setItem('ooze20-windowed','1')}catch(e){}")
        await self.cmd("Page.navigate", url=url); return self

    async def read(self):
        async for raw in self.ws:
            m = json.loads(raw)
            if m.get("id") in self.wait: self.wait.pop(m["id"]).set_result(m.get("result", m))
            elif m.get("method") == "Runtime.consoleAPICalled": self.logs.append(" ".join(str(a.get("value", "")) for a in m["params"]["args"]))

    async def cmd(self, method, **params):
        self.id += 1; f = self.wait[self.id] = asyncio.get_event_loop().create_future(); await self.ws.send(json.dumps({"id": self.id, "method": method, "params": params})); return await f

    async def js(self, x): return (await self.cmd("Runtime.evaluate", expression=x, returnByValue=True, awaitPromise=True, userGesture=True)).get("result", {}).get("value")

    async def tap(self, x, y, after=0.8):
        await self.cmd("Input.dispatchTouchEvent", type="touchStart", touchPoints=[{"x": x, "y": y, "id": 1}]); await asyncio.sleep(0.08)
        await self.cmd("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[]); await asyncio.sleep(after)

    async def shot(self, n):
        im = Image.open(io.BytesIO(base64.b64decode((await self.cmd("Page.captureScreenshot", format="png"))["data"]))).convert("RGB"); im.save(os.path.join(OUT, "%s-%s.png" % (n, self.name))); return im

    async def end(self):
        self.rt.cancel(); self.p.kill(); await asyncio.sleep(0.6); shutil.rmtree(self.prof, ignore_errors=True)


async def until(f, t, step=0.4):
    t0 = time.time()
    while time.time() - t0 < t:
        v = await f()
        if v: return v
        await asyncio.sleep(step)
    return None


def marks(im):      # pure magenta, round, whole
    a = np.asarray(im).astype(int); m = (a[..., 0] > 235) & (a[..., 2] > 235) & (a[..., 1] < 25); lab, cnt = nd.label(m); out = []
    for i, z in enumerate(nd.find_objects(lab)):
        h, w = z[0].stop - z[0].start, z[1].stop - z[1].start; n = (lab[z] == i + 1).sum()
        if min(w, h) >= 8 and 0.8 < w / h < 1.25 and n > 0.72 * w * h: out.append(((z[1].start + z[1].stop) / 2, (z[0].start + z[0].stop) / 2))
    return out


def last(p, word): return next((json.loads(l[len(word):]) for l in reversed(p.logs) if l.startswith(word)), None)


async def touch(p, kind, *at): await p.cmd("Input.dispatchTouchEvent", type=kind, touchPoints=[{"x": at[0], "y": at[1], "id": 1}] if at else [])


async def change(p, steps):
    for s in steps:
        if isinstance(s, tuple) and s[0] == "cut": await p.cmd("Emulation.setSafeAreaInsetsOverride", insets={"top": 0, "left": s[1], "bottom": 0, "right": s[2]})
        elif isinstance(s, tuple):
            land = s[0] >= s[1]
            await p.cmd("Emulation.setDeviceMetricsOverride", width=s[0], height=s[1], deviceScaleFactor=s[2], mobile=True, screenWidth=s[0], screenHeight=s[1], screenOrientation={"type": "landscapePrimary" if land else "portraitPrimary", "angle": 90 if land else 0})
        elif s == "full": await p.js("document.documentElement.requestFullscreen({navigationUI:'hide'}).then(()=>1,e=>String(e))")
        elif s == "exit": await p.js("document.exitFullscreen().then(()=>1,e=>String(e))")
        elif s == "away": await p.cmd("Page.setWebLifecycleState", state="frozen"); await asyncio.sleep(3); await p.cmd("Page.setWebLifecycleState", state="active")
        else: await asyncio.sleep(s)


async def measure(p, name):
    await asyncio.sleep(1.8); im = await p.shot(re.sub(r"\W+", "-", name)); v = last(p, "TAPVIEW "); inner = await p.js("innerWidth"); k = im.width / inner; s = inner / v["view"][0]
    worst = {}; wrong = 0; presses = drags = 0; own = None
    for x, y in [(x / k, y / k) for x, y in marks(im)]:
        n0 = sum(l.startswith("TAPPROBE ") for l in p.logs); await touch(p, "touchStart", x, y); await touch(p, "touchEnd")
        if await until(lambda: asyncio.sleep(0, sum(l.startswith("TAPPROBE ") for l in p.logs) > n0), 3, 0.05) is None: wrong += 1; continue
        q = last(p, "TAPPROBE "); v = last(p, "TAPVIEW "); near = min(v["at"], key=lambda g: (v["at"][g][0] * s - x) ** 2 + (v["at"][g][1] * s - y) ** 2); presses += 1
        worst[near] = ((q["gx"] * s - x) ** 2 + (q["gy"] * s - y) ** 2) ** 0.5; wrong += str(q["node"]) != near
        if q.get("drag", -1) >= 0: own = (near, x, y)
    if own:
        await asyncio.sleep(0.6); await touch(p, "touchStart", own[1], own[2])
        for g, a in v["at"].items():
            if g == own[0] or g not in worst: continue
            n0 = len(p.logs); await touch(p, "touchMove", a[0] * s, a[1] * s); await asyncio.sleep(0.25); aim = last(p, "TAPAIM "); drags += 1
            wrong += not (aim and str(aim["to"]) == g)
        await touch(p, "touchMove", own[1], own[2]); await touch(p, "touchEnd")
    hi = sorted(worst, key=lambda g: v["at"][g][1])[:max(1, len(worst) // 3)] if worst else []
    ok(bool(own) and len(worst) >= 6 and max(worst.values()) <= TOL and not wrong, "%-5s %-22s worst %5.1f css px (top nodes %5.1f), %d presses + %d drags, wrong %d, 3D %s" % (p.name, name, max(worst.values()) if worst else -1, max(worst[g] for g in hi) if hi else -1, presses, drags, wrong, v["sub"]))


async def main():
    rp = port(); relay = subprocess.Popen([sys.executable, os.path.join(ROOT, "server", "relay.py"), "--port", str(rp)], stdout=open(os.path.join(OUT, "relay.log"), "wb"), stderr=subprocess.STDOUT)
    srv = Server(("127.0.0.1", 0), functools.partial(Quiet, directory=WEB)); threading.Thread(target=srv.serve_forever, daemon=True).start()
    html = open(os.path.join(WEB, "index.html"), encoding="utf-8").read()
    html = re.sub(r'"args":\[[^\]]*\]', lambda m: '"args":' + json.dumps(["--", "--hud-i5", "--no-notice", "--no-account", "--no-telemetry", "--tap-probe", "--tap-match-only"]), html).replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""')
    open(os.path.join(WEB, "touch-room.html"), "w", encoding="utf-8").write(html); url = "http://127.0.0.1:%d/touch-room.html?relay=ws://127.0.0.1:%d/ooze" % (srv.server_address[1], rp)
    a, b = await asyncio.gather(Page().open("host", url), Page().open("guest", url))
    try:
        for p in (a, b): ok(await until(lambda: p.js("!!(window.OozeChat&&document.querySelector('canvas')&&window.OozeRoom&&window.OozeViewport)"), 90) is not None, p.name + " page is up")
        await asyncio.sleep(float(os.environ.get("BOOT", "20")))                       # the way into a room: tests/chat_room_check.py
        await a.tap((1956 + 261) / 3, 366 / 3, 1.5); await a.tap((1236 + 36 + 148) / 3, (279 + 141 + 67) / 3, 6.0)
        code = await until(lambda: asyncio.sleep(0, (re.findall(r"room ([A-Z2-9]{4})\b", open(os.path.join(OUT, "relay.log"), encoding="utf8", errors="replace").read()) or [None])[-1]), 20)
        ok(code is not None, "the host has a room"); await b.tap((1956 + 261) / 3, 366 / 3, 1.5); await b.tap((1236 + 345 + 148) / 3, (279 + 141 + 67) / 3, 2.0)
        await b.js("(()=>{const i=document.querySelector('#ooze-room-code')||document.querySelector('#ooze-room input');i.focus();i.value='%s';i.dispatchEvent(new Event('input',{bubbles:true}));i.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true}));i.form&&i.form.requestSubmit()})()" % code)
        await asyncio.sleep(5); await b.tap(735, 354, 2.0); await a.tap(735, 354, 2.0)
        for p in (a, b): ok(await until(lambda: asyncio.sleep(0, last(p, "TAPVIEW ")), 90) is not None, p.name + " is in the match")
        await asyncio.gather(change(a, [FOLDED]), change(b, [FOLDED])); await asyncio.sleep(6); await a.shot("match"); await b.shot("match")
        for name, steps in CASES:
            await asyncio.gather(change(a, steps), change(b, steps)); await asyncio.gather(measure(a, name), measure(b, name))
        for p in (a, b):
            e = [l for l in p.logs if "SCRIPT ERROR" in l]; ok(not e, "%s: no script errors %s" % (p.name, e[:2])); print("      %s guard lines: %s" % (p.name, [l for l in p.logs if "TOUCHGUARD" in l][:4]))
    finally:
        for p in (a, b): open(os.path.join(OUT, p.name + ".log"), "w", encoding="utf8").write("\n".join(p.logs)); await p.end()
        relay.kill()

asyncio.run(main()); print("web_touch_online:", "PASS" if not bad else "%d FAILED" % bad); sys.exit(bad > 0)
