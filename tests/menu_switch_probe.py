"""How a menu page change looks and how long it takes in the browser: a real Web export in headless Chrome as a phone with touch, slowed down.
  python tests/menu_switch_probe.py <web export folder> [--cpu=6] [--strips=<folder>] [--rounds=2] [--walk=ARMIES,PROFILE,...] [--size=844x390x3]
Taps the walk's keys and records every frame. Per tap: ms to the finished page, the longest frame, and how much of the bars and of the middle was
missing in the worst frame (100 % = whole). Needs Chrome, pip websockets numpy pillow. Exit 1 = a bar vanished, or a page seen before took too long."""
import asyncio, base64, functools, http.server, io, json, os, re, shutil, subprocess, sys, tempfile, threading, time, urllib.request
import numpy as np
from PIL import Image, ImageDraw
A = [a for a in sys.argv[1:] if not a.startswith("--")]; OPT = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
WEB = A[0]; CPU = float(OPT.get("cpu", 6)); STRIPS = OPT.get("strips", ""); F = int(OPT.get("film", 1)); W, H, D = [int(v) for v in OPT.get("size", "844x390x3").split("x")]
KEYS = {"HOME": (176, 357), "ARMIES": (288, 357), "PROFILE": (556, 357), "GUIDE": (668, 357)}      # CSS px on 844 x 390
KEYS.update({k: tuple(float(v) for v in xy.split(":")) for k, xy in (q.split("@") for q in OPT.get("keys", "").split(",") if q)})
WALK = OPT.get("walk", "ARMIES,PROFILE,GUIDE,HOME").split(",") * int(OPT.get("rounds", 2))
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
UA = "Mozilla/5.0 (Linux; Android 16; SM-F966B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36"


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass
    def end_headers(self): self.send_header("Cache-Control", "no-store"); super().end_headers()


async def run(port, dbg):
    import websockets
    prof = tempfile.mkdtemp(prefix="ooze-menu-"); bad = 0
    p = subprocess.Popen([CHROME, "--headless=new", "--remote-debugging-port=%d" % dbg, "--user-data-dir=" + prof, "--use-angle=d3d11", "--enable-gpu", "--ignore-gpu-blocklist",
                          "--mute-audio", "--no-first-run", "--window-size=1400,1200", "about:blank"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        url = ""
        for _ in range(80):
            try: url = [t for t in json.load(urllib.request.urlopen("http://127.0.0.1:%d/json" % dbg)) if t["type"] == "page"][0]["webSocketDebuggerUrl"]; break
            except Exception: await asyncio.sleep(0.25)
        async with websockets.connect(url, max_size=300_000_000) as ws:
            mid = [0]; pending = {}; logs = []; film = []

            async def reader():
                async for raw in ws:
                    m = json.loads(raw)
                    if m.get("id") in pending: pending.pop(m["id"]).set_result(m.get("result", m)); continue
                    if m.get("method") == "Page.screencastFrame":
                        q = m["params"]; film.append((q["metadata"]["timestamp"], q["data"])); mid[0] += 1
                        await ws.send(json.dumps({"id": mid[0], "method": "Page.screencastFrameAck", "params": {"sessionId": q["sessionId"]}}))
                    if m.get("method") == "Runtime.consoleAPICalled": logs.append(" ".join(str(a.get("value", "")) for a in m["params"]["args"]))
            rt = asyncio.create_task(reader())

            async def cmd(method, **params):
                mid[0] += 1; f = asyncio.get_event_loop().create_future(); pending[mid[0]] = f
                await ws.send(json.dumps({"id": mid[0], "method": method, "params": params})); return await f

            async def js(x): return (await cmd("Runtime.evaluate", expression=x, returnByValue=True, awaitPromise=True)).get("result", {}).get("value")

            async def shot(): return Image.open(io.BytesIO(base64.b64decode((await cmd("Page.captureScreenshot", format="png"))["data"]))).convert("RGB")
            for c in ("Runtime.enable", "Page.enable"): await cmd(c)
            await cmd("Emulation.setDeviceMetricsOverride", width=W, height=H, deviceScaleFactor=D, mobile=True, screenWidth=W, screenHeight=H, screenOrientation={"type": "landscapePrimary", "angle": 90})
            await cmd("Emulation.setTouchEmulationEnabled", enabled=True, maxTouchPoints=5); await cmd("Emulation.setUserAgentOverride", userAgent=UA, platform="Android")
            await cmd("Page.addScriptToEvaluateOnNewDocument", source="""try{sessionStorage.setItem('ooze20-windowed','1')}catch(e){};window.__f=[];window.__t=0;
              addEventListener('touchend',()=>{__t=Date.now()},true);(function g(){__f.push(Date.now());requestAnimationFrame(g)})()""")
            await cmd("Page.navigate", url="http://127.0.0.1:%d/probe.html" % port)
            t0 = time.time()
            while True:                                 # the loading picture is gone when the bottom bar's gold key stands there
                await asyncio.sleep(1.5); im = await shot(); r, g, b = np.asarray(im.resize((W, H)))[335:368, 380:470].reshape(-1, 3).mean(0)
                if r > 130 and g > 80 and b < 90: break
                if time.time() - t0 > 150: im.save("start-failed.png"); print("FAIL: the menu did not come\n   " + "\n   ".join(logs[-8:])); return 1
            await asyncio.sleep(6.0); await cmd("Emulation.setCPUThrottlingRate", rate=CPU); await asyncio.sleep(1.0)
            print("cpu / %g   %d x %d @%d" % (CPU, W, H, D)); print("%-22s %9s %9s %9s %7s %7s %7s" % ("tap", "first ms", "done ms", "long ms", "head %", "foot %", "mid %")); seen = set(["HOME"]); last = "HOME"
            for n, k in enumerate(WALK):
                x, y = KEYS[k]; film.clear(); await js("__f.length=0;1"); await cmd("Page.startScreencast", format="jpeg", quality=70 if F == 1 else 90, maxWidth=W * F, maxHeight=H * F, everyNthFrame=1); await asyncio.sleep(0.35)
                await cmd("Input.dispatchTouchEvent", type="touchStart", touchPoints=[{"x": x, "y": y, "id": 1}]); await cmd("Input.dispatchTouchEvent", type="touchEnd", touchPoints=[])
                await asyncio.sleep(2.2); await cmd("Page.stopScreencast"); q = json.loads(await js("JSON.stringify([__t,__f])"))
                t = q[0]; fr = [f for f in q[1] if f >= t - 100]; long_ = max(b - a for a, b in zip(fr, fr[1:]) if b >= t)
                pic = [(ts * 1000 - t, Image.open(io.BytesIO(base64.b64decode(d))).convert("L")) for ts, d in list(film)]; a = [(ts, np.asarray(im).astype(float)) for ts, im in pic]
                end = a[-1][1]; h = end.shape[0]; Z = {"head": slice(0, int(h * 0.13)), "foot": slice(int(h * 0.85), int(h * 0.98)), "mid": slice(int(h * 0.15), int(h * 0.80))}
                old = [q for q in a if q[0] < 0][-1][1] if any(q[0] < 0 for q in a) else a[0][1]; post = [q for q in a if q[0] >= 0]
                diff = lambda u, v, z: float(np.abs(u[Z[z]] - v[Z[z]]).mean())
                full = max(diff(old, end, "mid"), 0.1); first = next((ts for ts, v in post if diff(old, v, "mid") > 0.12 * full), -1); done = 0
                for ts, v in post:
                    if diff(v, end, "mid") > max(0.10 * full, 0.8) or diff(v, end, "foot") > 3.0: done = -1
                    elif done < 0: done = ts
                edge = lambda v, z: float(np.abs(np.diff(v[Z[z]], axis=1)).mean()); low = {z: min([edge(v, z) for _, v in post] or [0]) / max(min(edge(old, z), edge(end, z)), 0.01) * 100 for z in Z}
                print("%-22s %9.0f %9.0f %9.0f %7.0f %7.0f %7.0f%s" % (last + " > " + k, first, done, long_, low["head"], low["foot"], low["mid"], "" if k in seen else "   (first visit)"))
                if STRIPS:
                    os.makedirs(STRIPS, exist_ok=True); us = [q for q in pic if q[0] >= -40][:200]; pick = []
                    for ts in (-30, 40, 80, 120, 160, 220, 300, 500): pick.append(min(us, key=lambda q: abs(q[0] - ts)))
                    col = [Image.open(io.BytesIO(base64.b64decode(d))).convert("RGB") for ts, d in list(film) for pt, _ in pick if abs(ts * 1000 - t - pt) < 0.01]; S = Image.new("RGB", (4 * 430, 2 * 226), (18, 20, 26)); dr = ImageDraw.Draw(S)
                    if F > 1: [im.save("%s/%02d-%s-%d-%dms.png" % (STRIPS, n, k, i, pick[i][0])) for i, im in enumerate(col[:8])]
                    for i, im in enumerate(col[:8]): S.paste(im.resize((424, 196)), (i % 4 * 430, i // 4 * 226 + 24)); dr.text((i % 4 * 430 + 4, i // 4 * 226 + 6), "%d ms" % pick[i][0], fill=(255, 210, 120))
                    S.save(os.path.join(STRIPS, "%02d-%s-%s.png" % (n, last, k)))
                if low["foot"] < 60 and last != "HOME" and k != "HOME": bad += 1
                if k in seen and done > 250: bad += 1
                seen.add(k); last = k
            mem = await cmd("Runtime.evaluate", expression="JSON.stringify({heap:performance.memory&&performance.memory.usedJSHeapSize,wasm:(window.engine||0)&&0})", returnByValue=True)
            err = [l for l in logs if "SCRIPT ERROR" in l]; print("script errors: %d %s" % (len(err), err[:1])); [print("   " + l) for l in logs if l.startswith("MENUPAGES")]
            rt.cancel()
    finally:
        p.kill(); await asyncio.sleep(0.6); shutil.rmtree(prof, ignore_errors=True)
    return bad


def main():
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=WEB)); threading.Thread(target=srv.serve_forever, daemon=True).start()
    html = open(os.path.join(WEB, "index.html"), encoding="utf-8").read(); args = ["--", "--hud-i5", "--no-notice", "--no-account", "--no-telemetry"] + [a for a in OPT.get("args", "").split(" ") if a]
    t = re.sub(r'"args":\[[^\]]*\]', lambda m: '"args":' + json.dumps(args), html).replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""')
    open(os.path.join(WEB, "probe.html"), "w", encoding="utf-8").write(t)
    bad = asyncio.run(run(srv.server_address[1], 9500 + os.getpid() % 400)); print("menu_switch_probe: " + ("PASS" if bad == 0 else "%d FAILED" % bad)); sys.exit(1 if bad else 0)


main()
