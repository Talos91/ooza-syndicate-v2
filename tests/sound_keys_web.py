"""The menu keys sound in a real Web export: headless Chrome as a phone with touch (own temp profile, muted, never on screen), sound blocked until the first tap.
  python tests/sound_keys_web.py <web export folder> [--shots=<folder>]
Each tap must bring exactly one sound out of the game's audio node; the speaker key silences effects and music. Needs Chrome, pip websockets numpy pillow."""
import asyncio, base64, functools, http.server, io, json, os, re, shutil, subprocess, sys, tempfile, threading, time, urllib.request
import numpy as np
from PIL import Image
WEB = sys.argv[1]; SHOTS = next((a[8:] for a in sys.argv if a.startswith("--shots=")), ""); bad = 0
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"; SPK = 720
TABS = {"home": 363, "armies": 699, "profile": 1503, "guide": 1839}   # PageI5.TABS, 3 px per point
UA = "Mozilla/5.0 (Linux; Android 16; SM-F966B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36"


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
            await cmd("Page.addScriptToEvaluateOnNewDocument", source="""try{sessionStorage.setItem('ooze20-windowed','1')}catch(e){};window.__ev=[];window.__fx=[];window.__ctx=[];
              (function(){const c0=AudioNode.prototype.connect;AudioNode.prototype.connect=function(d){const r=c0.apply(this,arguments);if(d instanceof AudioDestinationNode){if(!__ctx.includes(this.context))__ctx.push(this.context);
              if(this instanceof AudioWorkletNode||this.constructor.name=='ScriptProcessorNode'){const a=this.context.createAnalyser();a.fftSize=4096;c0.call(this,a);let on=false,q=0;
              setInterval(()=>{const b=new Float32Array(4096);a.getFloatTimeDomainData(b);let p=0;for(const v of b)p=Math.max(p,Math.abs(v));const t=performance.now();__fx.push([t,0,p]);
              if(p>0.001){if(!on){on=true;__ev.push([t,p,t])}const e=__ev[__ev.length-1];e[1]=Math.max(e[1],p);e[2]=t;q=0}else if(on&&++q>2)on=false},30)}}return r}})()""")
            await cmd("Page.navigate", url="http://127.0.0.1:%d/sound-keys.html" % port); t0 = time.time()
            while True:
                await asyncio.sleep(1.5); r, g, b = np.asarray((await shot("")).resize((844, 390)))[335:368, 380:470].reshape(-1, 3).mean(0)
                if r > 130 and g > 80 and b < 90: break
                if time.time() - t0 > 120: ok("the menu came", False); return
            async def ev(): return json.loads(await js("JSON.stringify(rep())"))
            async def level(): return max(v[2] for v in json.loads(await js("JSON.stringify(__fx.slice(-12))")))

            async def key(what, x, y, want=1, wait=1.6):
                """Taps; how many separate sounds came out of the game's own audio node (not the music's)."""
                k = await js("__ev.length"); await tap(x, y); await asyncio.sleep(wait); e = json.loads(await js("JSON.stringify(__ev.slice(%d))" % k))
                ok("%s: %d sound%s %s" % (what, len(e), "" if len(e) == 1 else "s", ["%d ms, peak %.3f" % (v[2] - v[0], v[1]) for v in e]), len(e) == want); await shot(what.replace(" ", "-"))
            await asyncio.sleep(3); st = await js("__ctx.map(c=>c.state).join()"); ok("before the first tap the browser holds the sound (%s), nothing heard (%d)" % (st, await js("__ev.length")), "running" not in st and await js("__ev.length") == 0)
            tab = lambda x: (x + 165) / 3
            await key("1 the very first tap: GUIDE", tab(TABS["guide"]), 357, wait=2.5); st = await js("__ctx.map(c=>c.state).join()"); ok("after it the sound runs (%s)" % st, "suspended" not in st)
            await key("2 HOME tab", tab(TABS["home"]), 357); await key("3 ARMIES tab", tab(TABS["armies"]), 357); await key("4 PLAY", 422, 352); await key("5 PLAY again closes", 422, 352)
            await key("6 gear", 769, 26); await key("7 BACK", 352, 26); await key("8 GUIDE", tab(TABS["guide"]), 357)
            await key("9 speaker off", SPK, 26, 0); await asyncio.sleep(1); ok("muted: effects %.5f, music gain target silent %s" % (await level(), await js("OozeMusic.wanted")), await level() < 0.0005)
            for q, x in [("HOME", "home"), ("GUIDE", "guide")]: await key("10 muted " + q, tab(TABS[x]), 357, 0)
            m = await js("(()=>{const b=new Float32Array(2048);if(!OozeMusic.open)return -1;const a=OozeMusic.ctx.createAnalyser();a.fftSize=2048;OozeMusic.open.connect(a);return new Promise(r=>setTimeout(()=>{a.getFloatTimeDomainData(b);r(Math.max(...b.map(Math.abs)))},400))})()"); ok("muted: music %.5f" % m, m < 0.0005)
            await key("11 speaker on", SPK, 26); await key("12 HOME", tab(TABS["home"]), 357)
    finally:
        p.kill(); await asyncio.sleep(0.6); shutil.rmtree(prof, ignore_errors=True)


srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=WEB)); threading.Thread(target=srv.serve_forever, daemon=True).start()
html = open(os.path.join(WEB, "index.html"), encoding="utf-8").read(); t = re.sub(r'"args":\[[^\]]*\]', lambda m: '"args":' + json.dumps(["--", "--no-notice", "--no-account", "--no-telemetry"]), html)
open(os.path.join(WEB, "sound-keys.html"), "w", encoding="utf-8").write(t.replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""'))
asyncio.run(run(srv.server_address[1], 9500 + os.getpid() % 400)); print("sound_keys_web: " + ("PASS" if bad == 0 else "%d FAILED" % bad)); sys.exit(1 if bad else 0)
