"""The skill clips over the real web game: a Web export in headless Chrome as a phone with touch.
  python tests/skill_clip_check.py <web export folder> <picture folder> [--mode=sheet|fail|films|proof] [--size=812x375x3] [--fold=884x1104x2] [--clips=web/clips]
sheet: opens ARMIES, taps WRECK; the clip must play inside the sheet's window, stay in place after a resize / a fold, be gone after BACK, DONE, a tap
outside and a match start, leave nothing behind after 20 openings, and show the still when the file is missing or broken.
films: every film of clips/ (--clips=<export>/clips checks the published folder) through the game's own player: it starts, runs over its end, goes.
proof: an export WITHOUT the sheet: the page glue of scripts/skill_clip.gd alone, put over the running game by this script.
Run it through Tools/Godot/one_game.py. Needs Chrome, pip websockets numpy pillow. Exit 1 = something failed."""
import asyncio, base64, functools, http.server, io, json, os, re, shutil, subprocess, sys, tempfile, threading, time, urllib.request
import numpy as np
from PIL import Image
A = [a for a in sys.argv[1:] if not a.startswith("--")]; OPT = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
WEB, OUT = os.path.abspath(A[0]), os.path.abspath(A[1]); os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); CLIPS = os.path.abspath(OPT.get("clips", HERE + "/web/clips"))
size = lambda s: [int(v) for v in s.split("x")]
SIZE = size(OPT.get("size", "812x375x3")); FOLD = size(OPT.get("fold", "960x832x2")); MODE = OPT.get("mode", "sheet")
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
UA = "Mozilla/5.0 (Linux; Android 16; SM-F966B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36"
broken = {"how": ""}; asked = []; bad = []


class Site(http.server.SimpleHTTPRequestHandler):
    """The export, with clips/ from the repo; byte ranges as GitHub Pages gives them."""
    def log_message(self, *a): pass

    def do_GET(self):
        path = self.path.split("?")[0]
        if not path.startswith("/clips/"): return super().do_GET()
        asked.append(self.path); f = os.path.join(CLIPS, os.path.basename(path))
        if broken["how"] == "missing" or not os.path.exists(f): return self.send_error(404)
        b = open(f, "rb").read() if broken["how"] != "broken" else b"not a film" * 400
        if broken["how"] == "slow": time.sleep(4)
        m = re.match(r"bytes=(\d+)-(\d*)", self.headers.get("Range", "")); a, z = 0, len(b) - 1
        if m: a = int(m[1]); z = min(int(m[2] or z), z)
        self.send_response(206 if m else 200); self.send_header("Content-Type", "video/mp4"); self.send_header("Accept-Ranges", "bytes"); self.send_header("Cache-Control", "no-store"); self.send_header("Content-Length", str(z - a + 1))
        if m: self.send_header("Content-Range", "bytes %d-%d/%d" % (a, z, len(b)))
        self.end_headers()
        try: self.wfile.write(b[a:z + 1])
        except OSError: pass


def ok(what, good, more=""):
    print("%s %s %s" % ("ok  " if good else "FAIL", what, more), flush=True)
    if not good: bad.append(what)


class Phone:
    async def start(self, port, dbg):
        import websockets
        self.prof = tempfile.mkdtemp(prefix="ooze-clip-"); self.port = port; self.n = 0; self.wait = {}; self.logs = []
        self.p = subprocess.Popen([CHROME, "--headless=new", "--remote-debugging-port=%d" % dbg, "--user-data-dir=" + self.prof, "--use-angle=d3d11", "--enable-gpu", "--ignore-gpu-blocklist",
                                   "--mute-audio", "--no-first-run", "--window-size=1400,1200", "about:blank"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(80):
            try: url = [t for t in json.load(urllib.request.urlopen("http://127.0.0.1:%d/json" % dbg)) if t["type"] == "page"][0]["webSocketDebuggerUrl"]; break
            except Exception: await asyncio.sleep(0.25)
        self.ws = await websockets.connect(url, max_size=300_000_000); self.rt = asyncio.create_task(self.read())
        for c in ("Runtime.enable", "Page.enable"): await self.cmd(c)
        await self.resize(SIZE); await self.cmd("Emulation.setTouchEmulationEnabled", enabled=True, maxTouchPoints=5); await self.cmd("Emulation.setUserAgentOverride", userAgent=UA, platform="Android")
        await self.cmd("Page.addScriptToEvaluateOnNewDocument", source="try{sessionStorage.setItem('ooze20-windowed','1')}catch(e){};window.__n=0;(function g(){__n++;requestAnimationFrame(g)})()")

    async def read(self):
        async for raw in self.ws:
            m = json.loads(raw)
            if m.get("id") in self.wait: self.wait.pop(m["id"]).set_result(m.get("result", m))
            elif m.get("method") == "Runtime.consoleAPICalled": self.logs.append(" ".join(str(a.get("value", "")) for a in m["params"]["args"]))

    async def cmd(self, method, **params):
        self.n += 1; f = self.wait[self.n] = asyncio.get_event_loop().create_future()
        await self.ws.send(json.dumps({"id": self.n, "method": method, "params": params})); return await asyncio.wait_for(f, 60)

    async def js(self, x): return (await self.cmd("Runtime.evaluate", expression=x, returnByValue=True, awaitPromise=True)).get("result", {}).get("value")

    async def resize(self, s):
        self.size = s; wide = s[0] >= s[1]
        await self.cmd("Emulation.setDeviceMetricsOverride", width=s[0], height=s[1], deviceScaleFactor=s[2], mobile=True, screenWidth=s[0], screenHeight=s[1],
                       screenOrientation={"type": "landscapePrimary" if wide else "portraitPrimary", "angle": 90 if wide else 0})

    async def shot(self, name=""):
        im = Image.open(io.BytesIO(base64.b64decode((await self.cmd("Page.captureScreenshot", format="png"))["data"]))).convert("RGB")
        if name: im.save("%s/%s.png" % (OUT, name))
        return im

    async def tap(self, x, y, wait=0.5):
        await self.cmd("Input.dispatchTouchEvent", type="touchStart", touchPoints=[{"x": x, "y": y, "id": 1}]); await asyncio.sleep(0.05)
        await self.cmd("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[]); await asyncio.sleep(wait)

    async def menu(self, query=""):
        await self.cmd("Page.navigate", url="http://127.0.0.1:%d/clip.html%s" % (self.port, query)); t0 = time.time()
        while await self.js("document.readyState=='complete'&&!!window.OozePour&&OozePour.state().closed") is not True:
            await asyncio.sleep(0.5)
            if time.time() - t0 > 120: await self.shot("start-failed"); raise SystemExit("FAIL: the menu did not come\n" + "\n".join(self.logs[-8:]))
        print("menu after %.1f s" % (time.time() - t0), flush=True); await asyncio.sleep(1.0)

    async def rate(self, s=2.0):
        a = await self.js("[__n,performance.now()]"); await asyncio.sleep(s); b = await self.js("[__n,performance.now()]"); return (b[0] - a[0]) * 1000 / (b[1] - a[1])

    async def video(self):
        return json.loads(await self.js("""JSON.stringify([...document.querySelectorAll('video')].map(v=>{const b=v.getBoundingClientRect(),q=v.getVideoPlaybackQuality();
            return {x:b.x,y:b.y,w:b.width,h:b.height,t:v.currentTime,paused:v.paused,muted:v.muted,on:getComputedStyle(v).opacity,drop:q.droppedVideoFrames,all:q.totalVideoFrames,vw:v.videoWidth}}))"""))

    async def stop(self):
        try: await asyncio.wait_for(self.cmd("Browser.close"), 3)
        except Exception: pass
        self.rt.cancel(); self.p.kill(); await asyncio.sleep(0.6); shutil.rmtree(self.prof, ignore_errors=True)


def moved(a, b, r, d):
    """How much the picture changed inside the rect (CSS px)."""
    c = [int(v * d) for v in (r["x"] + 8, r["y"] + 8, r["x"] + r["w"] - 8, r["y"] + r["h"] - 8)]
    return float(np.abs(np.asarray(a.crop(c)).astype(int) - np.asarray(b.crop(c)).astype(int)).mean())


async def proof(ph):
    glue = re.search(r'const JS := """(.*?)"""', open(HERE + "/scripts/skill_clip.gd", encoding="utf-8").read(), re.S)[1]
    await ph.menu(); before = await ph.rate()
    await ph.tap(ph.size[0] * 0.341, ph.size[1] * 0.915, 2.5); await ph.shot("proof-armies"); armies = await ph.rate()
    await ph.js(glue); await ph.js("OozeClip.show('clips/demolish.mp4?v=proof',.079,.197,.394,.48,.0074)"); t0 = time.time()
    while not json.loads(await ph.js("JSON.stringify(OozeClip.state())"))["shown"] and time.time() - t0 < 10: await asyncio.sleep(0.05)
    print("first picture after %.2f s" % (time.time() - t0)); await asyncio.sleep(0.5)
    a = await ph.shot("proof-1"); u = (await ph.video())[0]; fps = await ph.rate(6.0); v = (await ph.video())[0]; b = await ph.shot("proof-2")
    print("video", v); ok("it plays and loops", not v["paused"] and v["all"] - u["all"] > 120, "%d film frames in about 6 s, %d dropped" % (v["all"] - u["all"], v["drop"] - u["drop"]))
    ok("the picture moves on the screen", moved(a, b, v, ph.size[2]) > 1.0, "%.1f" % moved(a, b, v, ph.size[2]))
    print("game frames per second: HOME %.0f, ARMIES %.0f, ARMIES with the clip %.0f" % (before, armies, fps))
    await ph.js("OozeClip.remove()"); ok("gone", len(await ph.video()) == 0)


# keys in CSS px: fractions of the 812 x 375 page (ARMIES tab, WRECK, the sheet's two keys, the dim left of it, PLAY)
AT = {"ARMIES": (277, 343), "WRECK": (266, 261), "DONE": (716, 287), "BACK": (67, 287), "OUTSIDE": (20, 150), "PLAY": (406, 343)}
STILL = Image.open(HERE + "/assets/ui/clips/demolish.webp").convert("L")


async def key(ph, k, wait=0.6): await ph.tap(AT[k][0] * SIZE[0] / 812, AT[k][1] * SIZE[1] / 375, wait)


async def state(ph): return json.loads(await ph.js("JSON.stringify(window.OozeClip?OozeClip.state():{made:0,gone:0,on:false,shown:false})"))


async def shown(ph, want=True, t=10.0):
    t0 = time.time()
    while (await state(ph))["shown"] != want and time.time() - t0 < t: await asyncio.sleep(0.05)
    return time.time() - t0


async def fits(ph, name):
    """The film against the still the GAME drew under it: hide the film, look for the still exactly where the film was."""
    v = (await ph.video())[0]; d = ph.size[2]; await ph.shot(name)
    await ph.js("document.querySelector('video').style.visibility='hidden'"); await asyncio.sleep(0.3); im = np.asarray((await ph.shot()).convert("L")).astype(float)
    await ph.js("document.querySelector('video').style.visibility=''")
    w, h = round(v["w"] * d), round(v["h"] * d); still = np.asarray(STILL.resize((w, h), Image.BILINEAR)).astype(float)[20:-20, 20:-20]; still -= still.mean(); best = (-1, 0, 0)
    for dy in range(-9, 10):
        for dx in range(-9, 10):
            y, x = round(v["y"] * d) + 20 + dy, round(v["x"] * d) + 20 + dx; c = im[y:y + still.shape[0], x:x + still.shape[1]]
            if c.shape != still.shape: continue
            c = c - c.mean(); best = max(best, (float((c * still).sum() / max(1e-9, np.sqrt((c * c).sum() * (still * still).sum()))), dx, dy))
    ok("%s: the film lies on the window" % name, best[0] > 0.9 and max(abs(best[1]), abs(best[2])) <= d, "%.0f x %.0f at %.0f,%.0f; match %.2f, off by %d,%d picture px" % (v["w"], v["h"], v["x"], v["y"], *best))
    return v


async def sheet(ph):
    await ph.menu(); await key(ph, "ARMIES", 2.0); ok("nothing asked from the site before a skill is opened", not asked and not await ph.video()); armies = await ph.rate()
    await key(ph, "WRECK", 0); t = await shown(ph); print("film on the screen %.2f s after the tap; asked: %s" % (t, asked[:1])); await asyncio.sleep(0.6)
    u = await fits(ph, "1-sheet"); a = await ph.shot(); fps = await ph.rate(6.0); v = (await ph.video())[0]; b = await ph.shot()
    ok("muted, in the page, plays on and round", v["muted"] and not v["paused"] and v["all"] - u["all"] > 120, "%d film frames, %d dropped" % (v["all"] - u["all"], v["drop"] - u["drop"]))
    ok("the picture moves", moved(a, b, v, ph.size[2]) > 1.0); print("game frames per second: ARMIES %.0f, with the film %.0f" % (armies, fps))
    for s, n in ((FOLD, "2-unfolded"), (SIZE, "3-folded-again"), ([SIZE[0] + 60, SIZE[1] - 20, SIZE[2]], "4-toolbar")):
        await ph.resize(s); await asyncio.sleep(1.6); await shown(ph); await asyncio.sleep(0.4); await fits(ph, n); ok("%s: one film" % n, len(await ph.video()) == 1)
    await ph.resize(SIZE); await asyncio.sleep(1.5)
    for k in ("DONE", "BACK", "OUTSIDE"):
        if not await ph.video(): await key(ph, "WRECK"); await shown(ph)
        on = len(await ph.video()); await key(ph, k); ok("%s closes it" % k, on == 1 and not await ph.video())
    await ph.shot("5-closed")
    for i in range(20):
        await key(ph, "WRECK", 0.25 if i % 2 else 0.7)
        if i == 10: ok("open again (11th)", len(await ph.video()) == 1)
        await key(ph, "DONE" if i % 3 else "OUTSIDE", 0.45)
    s = await state(ph); ok("20 openings leave no film behind", not await ph.video() and s["made"] == s["gone"] and s["made"] >= 20, str(s))


async def fail(ph):
    """The film late, missing, damaged; then a match."""
    await ph.menu(); await key(ph, "ARMIES", 2.0)
    for how in ("missing", "broken", "slow"):              # (the good film last: Chrome keeps it in the page and would not ask again)
        was = len(asked); broken["how"] = how; await key(ph, "WRECK", 1.5); s = await state(ph); im = await ph.shot("6-" + how)
        ok("%s: the still shows" % how, not s["shown"] and len(await ph.video()) == (1 if how == "slow" else 0), str(s))
        ok("%s: the site was asked" % how, len(asked) > was); n = len(asked); await asyncio.sleep(1.5); ok("%s: not asked again and again" % how, len(asked) - n <= 1)
        if how == "slow": await shown(ph); ok("slow: the film comes late", (await state(ph))["shown"])
        broken["how"] = ""; await key(ph, "DONE")
    await key(ph, "WRECK"); await shown(ph); ok("good again at the next opening", (await state(ph))["shown"])
    await ph.resize([SIZE[1], SIZE[0], SIZE[2]]); await asyncio.sleep(1.5); await ph.shot("7-upright"); await ph.resize(SIZE); await asyncio.sleep(1.5); await fits(ph, "8-turned-back")
    await key(ph, "DONE"); await key(ph, "PLAY", 3.0); await ph.shot("9-play"); ok("no film after PLAY", not await ph.video())


async def films(ph):
    """Each film of the folder in the sheet's window, over the running game."""
    await ph.menu(); await key(ph, "ARMIES", 2.0); await key(ph, "WRECK"); await shown(ph)
    for f in sorted(os.listdir(CLIPS)):
        await ph.js("OozeClip.show('clips/%s?v=films',.079,.197,.394,.48,.0074)" % f); await asyncio.sleep(0.2); t = await shown(ph); v = (await ph.video() or [{}])[0]
        end = await ph.js("(()=>{const v=document.querySelector('video');const d=v.duration;v.currentTime=d-.4;return d})()"); await asyncio.sleep(1.2); w = (await ph.video())[0]
        ok(f, v.get("vw") == 960 and not w["paused"] and 0.1 < w["t"] < 2.0 and len(await ph.video()) == 1, "%.1f s long, on the screen after %.2f s, goes round" % (end, t))
    await ph.js("OozeClip.remove()"); ok("gone", not await ph.video())


async def main():
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Site, directory=WEB)); threading.Thread(target=srv.serve_forever, daemon=True).start()
    html = open(os.path.join(WEB, "index.html"), encoding="utf-8").read(); args = ["--", "--no-notice", "--no-account", "--no-telemetry"] + [a for a in OPT.get("args", "").split(" ") if a]
    html = re.sub(r'"args":\[[^\]]*\]', lambda m: '"args":' + json.dumps(args), html).replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""')
    open(os.path.join(WEB, "clip.html"), "w", encoding="utf-8").write(html); ph = Phone()
    try:
        await ph.start(srv.server_address[1], 9500 + os.getpid() % 400); await globals()[MODE](ph)
        err = [l for l in ph.logs if "SCRIPT ERROR" in l]; ok("no script errors", not err, str(err[:2]) if err else "")
    finally:
        await ph.stop(); os.remove(os.path.join(WEB, "clip.html"))
    print("skill_clip_check %s: %s" % (MODE, "PASS" if not bad else "%d FAILED" % len(bad))); sys.exit(1 if bad else 0)


if __name__ == "__main__": asyncio.run(main())
