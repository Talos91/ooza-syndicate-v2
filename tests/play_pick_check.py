"""PLAY's selector in a real Web export (headless Chrome, 844 x 390 @3): browser back, no connection, room server away. The server is a local stand-in.
  python tests/play_pick_check.py <web export folder> [--shots=<folder>]"""
import asyncio, base64, functools, http.server, io, json, os, re, shutil, subprocess, sys, tempfile, threading, time, urllib.request
import numpy as np, websockets
from PIL import Image
WEB = sys.argv[1]; SHOTS = next((a[8:] for a in sys.argv if a.startswith("--shots=")), ""); bad = 0
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"; UA = "Mozilla/5.0 (Linux; Android 16; SM-F966B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36"


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass


def ok(what, good):
    global bad
    bad += 0 if good else 1; print(("ok    " if good else "FAIL  ") + what)


async def run(port, dbg):
    prof = tempfile.mkdtemp(prefix="ooze-play-"); seen = [0]

    async def room(ws):
        seen[0] += 1
        async for _ in ws: pass
    srv = await websockets.serve(room, "127.0.0.1", 0); rp = srv.sockets[0].getsockname()[1]
    p = subprocess.Popen([CHROME, "--headless=new", "--remote-debugging-port=%d" % dbg, "--user-data-dir=" + prof, "--use-angle=d3d11", "--enable-gpu", "--ignore-gpu-blocklist", "--mute-audio", "--no-first-run",
                          "--window-size=1400,1200", "about:blank"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        url = ""
        for _ in range(80):
            try: url = [t for t in json.load(urllib.request.urlopen("http://127.0.0.1:%d/json" % dbg)) if t["type"] == "page"][0]["webSocketDebuggerUrl"]; break
            except Exception: await asyncio.sleep(0.25)
        async with websockets.connect(url, max_size=300_000_000) as ws:
            n = [0]

            async def cmd(method, **params):
                n[0] += 1; await ws.send(json.dumps({"id": n[0], "method": method, "params": params}))
                while True:
                    m = json.loads(await ws.recv())
                    if m.get("id") == n[0]: return m.get("result", m)

            async def js(x): return (await cmd("Runtime.evaluate", expression=x, returnByValue=True)).get("result", {}).get("value")

            async def shot(name=""):
                im = Image.open(io.BytesIO(base64.b64decode((await cmd("Page.captureScreenshot", format="png"))["data"]))).convert("RGB")
                if SHOTS and name: os.makedirs(SHOTS, exist_ok=True); im.save(os.path.join(SHOTS, name + ".png"))
                return np.asarray(im.resize((844, 390))).astype(int)

            async def tap(x, y, wait=1.2):
                await cmd("Input.dispatchTouchEvent", type="touchStart", touchPoints=[{"x": x, "y": y, "id": 1}]); await cmd("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[]); await asyncio.sleep(wait)

            def is_open(a): return a[20:44, 540:700].mean() < base[0][20:44, 540:700].mean() * 0.75        # the page behind is dimmed

            def bright(a): return int((a[262:300, 440:610].min(2) > 200).sum())                             # ONLINE's word and icon in full ink
            base = [None]
            await cmd("Page.enable"); await cmd("Network.enable"); await cmd("Emulation.setDeviceMetricsOverride", width=844, height=390, deviceScaleFactor=3, mobile=True, screenWidth=844, screenHeight=390, screenOrientation={"type": "landscapePrimary", "angle": 90})
            await cmd("Emulation.setTouchEmulationEnabled", enabled=True, maxTouchPoints=5); await cmd("Emulation.setUserAgentOverride", userAgent=UA, platform="Android")
            await cmd("Page.addScriptToEvaluateOnNewDocument", source="try{sessionStorage.setItem('ooze20-windowed','1')}catch(e){}")

            async def start(relay):
                await cmd("Page.navigate", url="http://127.0.0.1:%d/play.html?relay=ws://127.0.0.1:%d" % (port, relay)); t0 = time.time(); await asyncio.sleep(3)
                while time.time() - t0 < 120:
                    r, g, b = (await shot())[335:368, 380:470].reshape(-1, 3).mean(0)
                    if r > 130 and g > 80 and b < 90: break
                    await asyncio.sleep(1)
                await asyncio.sleep(4); base[0] = await shot()
            await start(rp); href = await js("location.href")
            await tap(422, 352); a = await shot("play-open"); on = bright(a); ok("PLAY opens it, ONLINE in full ink (%d px), the server was asked once (%d)" % (on, seen[0]), is_open(a) and on > 150 and seen[0] == 1)
            await js("history.back()"); await asyncio.sleep(1.2); ok("the browser's back closes it, the game stays", not is_open(await shot()) and await js("location.href") == href and await js("!history.state"))
            await tap(422, 352); await tap(200, 120); ok("a tap beside it closes it and leaves no step behind", not is_open(await shot()) and await js("!history.state"))
            await tap(422, 352); await tap(422, 352); ok("PLAY again closes it", not is_open(await shot()) and await js("!history.state"))
            await cmd("Network.emulateNetworkConditions", offline=True, latency=0, downloadThroughput=-1, uploadThroughput=-1); await tap(422, 352); a = await shot("play-no-connection"); ok("no connection: ONLINE dimmed (%d px)" % bright(a), is_open(a) and bright(a) < on * 0.2)
            await cmd("Network.emulateNetworkConditions", offline=False, latency=0, downloadThroughput=-1, uploadThroughput=-1); await asyncio.sleep(1); a = await shot(); ok("connection back: ONLINE lights up by itself (%d px)" % bright(a), is_open(a) and bright(a) > on * 0.7)
            await start(1); await tap(422, 352, 4.0); a = await shot("play-server-away"); ok("server away: ONLINE dimmed (%d px)" % bright(a), is_open(a) and bright(a) < on * 0.2)
            await tap(321, 280, 5.0); a = await shot("play-vs-ai"); ok("VS AI still leads to the lobby", np.abs(a - base[0]).mean() > 15)
    finally:
        p.kill(); srv.close(); await asyncio.sleep(0.6); shutil.rmtree(prof, ignore_errors=True)


web = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=WEB)); threading.Thread(target=web.serve_forever, daemon=True).start()
html = open(os.path.join(WEB, "index.html"), encoding="utf-8").read(); t = re.sub(r'"args":\[[^\]]*\]', lambda m: '"args":' + json.dumps(["--", "--no-notice", "--no-account", "--no-telemetry"]), html)
open(os.path.join(WEB, "play.html"), "w", encoding="utf-8").write(t.replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""'))
asyncio.run(run(web.server_address[1], 9500 + os.getpid() % 400)); print("play_pick_check: " + ("PASS" if bad == 0 else "%d FAILED" % bad)); sys.exit(1 if bad else 0)
