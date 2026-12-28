"""The first tap wakes the sound, softly: a real Web export (with its music folder) in headless Chrome, autoplay blocked as on a phone.
  python tests/sound_start_check.py <web export folder> [--shots=<folder>]
PASS = silent and the speaker crossed before the tap; after it the level rises without a jump, the speaker is open; a tap on the speaker silences all."""
import asyncio, base64, functools, http.server, io, json, os, re, shutil, subprocess, sys, tempfile, threading, time, urllib.request
import numpy as np
from PIL import Image
WEB = sys.argv[1]; SHOTS = next((a[8:] for a in sys.argv if a.startswith("--shots=")), ""); bad = 0
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"; UA = "Mozilla/5.0 (Linux; Android 16; SM-F966B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36"


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass


def ok(what, good):
    global bad
    bad += 0 if good else 1; print(("ok    " if good else "FAIL  ") + what)


async def run(port, dbg):
    import websockets
    prof = tempfile.mkdtemp(prefix="ooze-sound-")
    p = subprocess.Popen([CHROME, "--headless=new", "--remote-debugging-port=%d" % dbg, "--user-data-dir=" + prof, "--use-angle=d3d11", "--enable-gpu", "--ignore-gpu-blocklist", "--mute-audio",
                          "--autoplay-policy=document-user-activation-required", "--no-first-run", "--window-size=1400,1200", "about:blank"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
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

            async def js(x): return (await cmd("Runtime.evaluate", expression=x, returnByValue=True, awaitPromise=True)).get("result", {}).get("value")

            async def shot(name):
                im = Image.open(io.BytesIO(base64.b64decode((await cmd("Page.captureScreenshot", format="png"))["data"]))).convert("RGB")
                if SHOTS and name: os.makedirs(SHOTS, exist_ok=True); im.save(os.path.join(SHOTS, name + ".png"))
                return im

            def crossed(im):                              # the red line in HOME's speaker key (CSS 725..775 x 5..49 on 844 x 390)
                a = np.asarray(im.crop((725 * 3, 15, 775 * 3, 147))).astype(int); return int(((a[..., 0] > 170) & (a[..., 1] < 100) & (a[..., 2] < 120)).sum())

            async def tap(x, y):
                await cmd("Input.dispatchTouchEvent", type="touchStart", touchPoints=[{"x": x, "y": y, "id": 1}]); await cmd("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[])
            await cmd("Page.enable"); await cmd("Emulation.setDeviceMetricsOverride", width=844, height=390, deviceScaleFactor=3, mobile=True, screenWidth=844, screenHeight=390, screenOrientation={"type": "landscapePrimary", "angle": 90})
            await cmd("Emulation.setTouchEmulationEnabled", enabled=True, maxTouchPoints=5); await cmd("Emulation.setUserAgentOverride", userAgent=UA, platform="Android")
            await cmd("Page.addScriptToEvaluateOnNewDocument", source="""try{sessionStorage.setItem('ooze20-windowed','1')}catch(e){};window.__lv=[];
              setInterval(()=>{const M=window.OozeMusic;if(!M||!M.open)return;if(!M.__a){M.__a=M.ctx.createAnalyser();M.__a.fftSize=2048;M.open.connect(M.__a)}
              const b=new Float32Array(2048);M.__a.getFloatTimeDomainData(b);let s=0,p=0;for(const v of b){s+=v*v;p=Math.max(p,Math.abs(v))}__lv.push([performance.now(),Math.sqrt(s/2048),p,M.open.gain.value])},40)""")
            await cmd("Page.navigate", url="http://127.0.0.1:%d/sound.html" % port); t0 = time.time()
            while True:
                await asyncio.sleep(1.5); r, g, b = np.asarray((await shot("")).resize((844, 390)))[335:368, 380:470].reshape(-1, 3).mean(0)
                if r > 130 and g > 80 and b < 90: break
                if time.time() - t0 > 120: ok("the menu came", False); return
            await asyncio.sleep(3); a = await js("OozeMusic.awake()"); im = await shot("sound-before-tap"); ok("before the first tap: silent (%s), the speaker crossed (%d red px)" % (a, crossed(im)), a == -1 and crossed(im) > 60)
            await tap(420, 200); await asyncio.sleep(5); L = json.loads(await js("JSON.stringify(__lv)")); im = await shot("sound-after-tap")
            peak = [v[2] for v in L]; gain = [v[3] for v in L]; steps = max([b - a for a, b in zip(gain, gain[1:])] or [9])
            ok("after it: the speaker is open (%d red px), music at %.4f" % (crossed(im), max(peak or [0])), crossed(im) < 30 and max(peak or [0]) > 0.001)
            ok("the level rises softly (greatest step %.2f in 40 ms, 0 to %.2f)" % (steps, gain[-1] if gain else -1), steps < 0.25 and bool(gain) and gain[-1] > 0.99)
            await tap(750, 26); await asyncio.sleep(1.5); im = await shot(""); L = json.loads(await js("JSON.stringify(__lv.slice(-8))")); ok("a tap on the speaker: crossed (%d red px), silent (%.4f)" % (crossed(im), max(v[2] for v in L)), crossed(im) > 60 and max(v[2] for v in L) < 0.0005)
            await tap(750, 26); await asyncio.sleep(4); im = await shot(""); L = json.loads(await js("JSON.stringify(__lv.slice(-20))")); ok("and again: open (%d red px), music back (%.4f)" % (crossed(im), max(v[2] for v in L)), crossed(im) < 30 and max(v[2] for v in L) > 0.001)
            await cmd("Page.navigate", url="http://127.0.0.1:%d/sound.html" % port); await asyncio.sleep(12); await tap(750, 26); await asyncio.sleep(3); im = await shot(""); ok("a first tap right on the speaker wakes the sound (%d red px)" % crossed(im), crossed(im) < 30)
    finally:
        p.kill(); await asyncio.sleep(0.6); shutil.rmtree(prof, ignore_errors=True)


srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=WEB)); threading.Thread(target=srv.serve_forever, daemon=True).start()
html = open(os.path.join(WEB, "index.html"), encoding="utf-8").read(); t = re.sub(r'"args":\[[^\]]*\]', lambda m: '"args":' + json.dumps(["--", "--no-notice", "--no-account", "--no-telemetry"]), html)
open(os.path.join(WEB, "sound.html"), "w", encoding="utf-8").write(t.replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""'))
asyncio.run(run(srv.server_address[1], 9500 + os.getpid() % 400)); print("sound_start_check: " + ("PASS" if bad == 0 else "%d FAILED" % bad)); sys.exit(1 if bad else 0)
