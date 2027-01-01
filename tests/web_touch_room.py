"""AN EVENING ON ONE PAGE LOAD (Daniele's rooms of 2027-01-02): server/relay.py locally, the web export in two headless Chromes at the two phones' sizes
(guest 916 x 393 = the phone with the fault, host 891 x 673). Room 1: Y-17, Y-03 left after 93 s; a new room: Z-08, Y-17, Y-13, Y-06, Z-06 as rematches.
The AI plays both seats to each natural end; nothing touches the screen. The game's own watcher (scripts/tap_soak.gd) prints what changed in the view
and how far a press is read from the spot drawn. PASS = 2 CSS px at most in every match.
  python tests/web_touch_room.py <web export folder> <out folder> [maps, Y-17;Y-03@93;...] [speed, 3]
Needs Chrome, pip websockets pillow. Exit 0 = all passed."""
import asyncio, base64, functools, http.server, io, json, os, re, shutil, socket, subprocess, sys, tempfile, threading, time, urllib.request
import websockets
from PIL import Image
WEB, OUT = sys.argv[1], sys.argv[2]; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.makedirs(OUT, exist_ok=True)
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"; bad = 0; TOL = 2.0; LIMIT = float(os.environ.get("LIMIT", "1500"))   # s to the last end
MAPS = sys.argv[3] if len(sys.argv) > 3 else "Y-17;Y-03@93;Z-08;Y-17;Y-13;Y-06;Z-06"; SPEED = sys.argv[4] if len(sys.argv) > 4 else "3"


class Server(http.server.ThreadingHTTPServer): request_queue_size = 128      # (two pages load at once: the default of 5 refuses script files)


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass


def ok(good, text):
    global bad; bad += not good; print(("PASS  " if good else "FAIL  ") + text, flush=True)


def port():
    s = socket.socket(); s.bind(("127.0.0.1", 0)); p = s.getsockname()[1]; s.close(); return p


class Page:
    async def open(self, name, url, W, H, dpr):
        self.name = name; self.prof = tempfile.mkdtemp(prefix="ooze-chat-"); dbg = port(); self.logs = []; self.out = open(os.path.join(OUT, name + ".log"), "w", encoding="utf8"); self.id = 0; self.wait = {}
        self.p = subprocess.Popen([CHROME, "--headless=new", "--remote-debugging-port=%d" % dbg, "--user-data-dir=" + self.prof, "--use-angle=d3d11", "--enable-gpu", "--ignore-gpu-blocklist",
                                   "--mute-audio", "--no-first-run", "--window-size=1400,1200", "about:blank"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for _ in range(80):
            try: u = [t for t in json.load(urllib.request.urlopen("http://127.0.0.1:%d/json" % dbg)) if t["type"] == "page"][0]["webSocketDebuggerUrl"]; break
            except Exception: await asyncio.sleep(0.25)
        self.ws = await websockets.connect(u, max_size=300_000_000); self.rt = asyncio.create_task(self.read())
        for c in ("Runtime.enable", "Page.enable"): await self.cmd(c)
        await self.cmd("Emulation.setDeviceMetricsOverride", width=W, height=H, deviceScaleFactor=dpr, mobile=True, screenWidth=W, screenHeight=H, screenOrientation={"type": "landscapePrimary", "angle": 90})
        await self.cmd("Emulation.setTouchEmulationEnabled", enabled=True, maxTouchPoints=5)
        await self.cmd("Emulation.setUserAgentOverride", userAgent="Mozilla/5.0 (Linux; Android 16; Pixel 9) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36", platform="Android")
        await self.cmd("Page.addScriptToEvaluateOnNewDocument", source="try{sessionStorage.setItem('ooze20-windowed','1')}catch(e){}")
        await self.cmd("Page.navigate", url=url); return self

    async def read(self):
        async for raw in self.ws:
            m = json.loads(raw)
            if m.get("id") in self.wait: self.wait.pop(m["id"]).set_result(m.get("result", m))
            elif m.get("method") == "Runtime.consoleAPICalled":
                self.logs.append(" ".join(str(a.get("value", "")) for a in m["params"]["args"])); self.out.write(self.logs[-1] + "\n"); self.out.flush()

    async def cmd(self, method, **params):
        self.id += 1; f = self.wait[self.id] = asyncio.get_event_loop().create_future(); await self.ws.send(json.dumps({"id": self.id, "method": method, "params": params})); return await f

    async def js(self, x): return (await self.cmd("Runtime.evaluate", expression=x, returnByValue=True, awaitPromise=True, userGesture=True)).get("result", {}).get("value")

    async def shot(self, n):
        im = Image.open(io.BytesIO(base64.b64decode((await self.cmd("Page.captureScreenshot", format="png"))["data"]))).convert("RGB"); im.save(os.path.join(OUT, "%s-%s.png" % (n, self.name))); return im

    async def end(self):
        self.rt.cancel(); self.p.kill(); await asyncio.sleep(0.6); shutil.rmtree(self.prof, ignore_errors=True)


async def main():
    rp = port(); relay = subprocess.Popen([sys.executable, os.path.join(ROOT, "server", "relay.py"), "--port", str(rp)], stdout=open(os.path.join(OUT, "relay.log"), "wb"), stderr=subprocess.STDOUT)
    srv = Server(("127.0.0.1", 0), functools.partial(Quiet, directory=WEB)); threading.Thread(target=srv.serve_forever, daemon=True).start()
    html = open(os.path.join(WEB, "index.html"), encoding="utf-8").read()
    html = re.sub(r'"args":\[[^\]]*\]', lambda m: '"args":' + json.dumps(["--", "--hud-i5", "--no-notice", "--no-account", "--no-telemetry", "--tap-probe", "--tap-match-only", "--tap-soak", "--tap-room=" + MAPS, "--tap-speed=" + SPEED, "--tap-role=ROLE"]), html).replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""')
    for r in ("host", "guest"): open(os.path.join(WEB, "touch-%s.html" % r), "w", encoding="utf-8").write(html.replace("--tap-role=ROLE", "--tap-role=" + r))
    url = lambda r: "http://127.0.0.1:%d/touch-%s.html?relay=ws://127.0.0.1:%d/ooze" % (srv.server_address[1], r, rp)
    a, b = await asyncio.gather(Page().open("host", url("host"), 891, 673, 2.75), Page().open("guest", url("guest"), 916, 393, 2.75))
    try:
        code = ""
        n = len(MAPS.split(";")); ends = lambda p: [l for l in p.logs if l.startswith("TAPSOAK ") and " END " in l]; t0 = time.time(); seen = 0
        while time.time() - t0 < LIMIT and min(len(ends(a)), len(ends(b))) < n:
            await asyncio.sleep(2); new = next((l[8:] for l in reversed(a.logs) if l.startswith("TAPROOM ")), "")
            if new != code: code = new; print("      room opened", flush=True); await b.js("window.oozeTapCode='%s'" % code)
            if len(ends(b)) > seen: seen = len(ends(b)); await b.shot("end-%d" % seen)
        for p in (a, b):
            await p.shot("last")
            for l in p.logs:
                if l.startswith("TAPSOAK ") and " start " not in l or "TOUCHGUARD" in l or "SCRIPT ERROR" in l: print("      %s %s" % (p.name, l[:420]))
            for l in ends(p): ok(float(re.search(r"picked ([\d.]+) pt", l).group(1)) <= TOL, "%s %s" % (p.name, l[8:]))
            ok(len(ends(p)) == n, "%s: %d of %d matches ended" % (p.name, len(ends(p)), n))
    finally:
        for p in (a, b): await p.end()
        relay.kill()

asyncio.run(main()); print("web_touch_room:", "PASS" if not bad else "%d FAILED" % bad); sys.exit(bad > 0)
