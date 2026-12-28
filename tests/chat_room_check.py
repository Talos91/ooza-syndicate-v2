"""The in-match chat in a REAL online room on this PC: server/relay.py locally, the web export in two headless Chromes (host + guest, a phone of 844 x 390).
  python tests/chat_room_check.py <web export folder> <shots folder>
HOST opens the room in its own browser (no match server here), the guest joins with the code, the match starts, both chat by touch.
The phone's keyboard is a stand-in (visualViewport made smaller). Needs Chrome, pip websockets pillow. Exit 0 = all passed."""
import asyncio, base64, functools, http.server, io, json, os, re, shutil, socket, subprocess, sys, tempfile, threading, time, urllib.request
import websockets
from PIL import Image
WEB, OUT = sys.argv[1], sys.argv[2]; ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.makedirs(OUT, exist_ok=True)
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"; W, H = 844, 390; bad = 0


def ok(b, t):
    global bad; bad += not b; print(("PASS " if b else "FAIL ") + t, flush=True)


class Server(http.server.ThreadingHTTPServer): request_queue_size = 128      # (two pages load at once: the default of 5 refuses script files)


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass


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
        await self.cmd("Emulation.setSafeAreaInsetsOverride", insets={"top": 0, "left": 0, "bottom": 0, "right": 0})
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

    async def on(self, sel, after=0.6):
        r = json.loads(await self.js("(()=>{const r=document.querySelector(%s).getBoundingClientRect();return JSON.stringify([r.x+r.width/2,r.y+r.height/2])})()" % json.dumps(sel))); await self.tap(r[0], r[1], after)

    async def shot(self, n):
        im = Image.open(io.BytesIO(base64.b64decode((await self.cmd("Page.captureScreenshot", format="png"))["data"]))).convert("RGB"); im.save(os.path.join(OUT, "%s-%s.png" % (n, self.name))); return im

    async def log(self): return json.loads(await self.js("JSON.stringify([...document.querySelectorAll('#ooze-chat-log p')].map(p=>[p.children[0].textContent,p.children[1].textContent,getComputedStyle(p.children[0]).color]))"))

    async def end(self):
        self.rt.cancel(); self.p.kill(); await asyncio.sleep(0.6); shutil.rmtree(self.prof, ignore_errors=True)


async def until(f, t, step=0.4):
    t0 = time.time()
    while time.time() - t0 < t:
        v = await f()
        if v: return v
        await asyncio.sleep(step)
    return None


KEYB = "(()=>{const v={height:%d,width:%d,offsetTop:0,offsetLeft:0,scale:1};Object.defineProperty(window,'visualViewport',{value:Object.assign(new EventTarget(),v),configurable:true});const k=document.createElement('div');k.id='kb';k.style.cssText='position:fixed;z-index:9999;left:0;right:0;bottom:0;top:%dpx;background:#3a3f47;color:#c8ccd2;display:grid;place-items:center;font:20px system-ui';k.textContent='phone keyboard (stand-in)';document.body.append(k)})()" % (H * .42, W, H * .42)
CHATKEY = ((2523 - 288 - 66) / 3, 32)


async def main():
    rp = port(); relay = subprocess.Popen([sys.executable, os.path.join(ROOT, "server", "relay.py"), "--port", str(rp)], stdout=open(os.path.join(OUT, "relay.log"), "wb"), stderr=subprocess.STDOUT)
    srv = Server(("127.0.0.1", 0), functools.partial(Quiet, directory=WEB)); threading.Thread(target=srv.serve_forever, daemon=True).start()
    html = open(os.path.join(WEB, "index.html"), encoding="utf-8").read()
    html = re.sub(r'"args":\[[^\]]*\]', lambda m: '"args":' + json.dumps(["--", "--hud-i5", "--no-notice", "--no-account", "--no-telemetry"]), html).replace('"serviceWorker":"index.service.worker.js"', '"serviceWorker":""')
    open(os.path.join(WEB, "room.html"), "w", encoding="utf-8").write(html); url = "http://127.0.0.1:%d/room.html?relay=ws://127.0.0.1:%d/ooze" % (srv.server_address[1], rp)
    a, b = await asyncio.gather(Page().open("host", url), Page().open("guest", url))
    try:
        for p in (a, b):
            ok(await until(lambda: p.js("!!(window.OozeChat&&document.querySelector('canvas')&&window.OozeRoom&&window.OozeViewport)"), 90) is not None, p.name + " page is up")
        await asyncio.sleep(float(os.environ.get("BOOT", "25"))); await a.shot("0-home"); await b.shot("0-home")
        await a.tap((1956 + 261) / 3, 366 / 3, 1.5); await a.tap((1236 + 36 + 148) / 3, (279 + 141 + 67) / 3, 6.0); await a.shot("1-room")
        code = await until(lambda: asyncio.sleep(0, (re.findall(r"room ([A-Z2-9]{4})\b", open(os.path.join(OUT, "relay.log"), encoding="utf8", errors="replace").read()) or [None])[-1]), 20)
        ok(code is not None, "the host has a room: %s" % code)
        await b.tap((1956 + 261) / 3, 366 / 3, 1.5); await b.tap((1236 + 345 + 148) / 3, (279 + 141 + 67) / 3, 2.0); await b.shot("1-join")
        await b.js("(()=>{const i=document.querySelector('#ooze-room-code')||document.querySelector('#ooze-room input');i.focus();i.value='%s';i.dispatchEvent(new Event('input',{bubbles:true}));i.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',bubbles:true}));i.form&&i.form.requestSubmit()})()" % code)
        await asyncio.sleep(5); await b.shot("2-lobby"); await a.shot("2-lobby")
        if os.environ.get("STOP") == "lobby": return
        start = [float(v) for v in os.environ.get("START", "735,354").split(",")]
        await b.tap(*start, 2.0); await a.tap(*start, 2.0); await a.shot("3-start")
        await asyncio.sleep(float(os.environ.get("LOAD", "30"))); await a.shot("4-match"); await b.shot("4-match")
        for p in (a, b): print("    ", p.name, "margins", await p.js("JSON.stringify([OozeViewport.safe(),innerWidth,innerHeight,screen.orientation.angle])"))
        # guest writes first: the host sees the counter, then opens
        await b.tap(*CHATKEY); ok(await b.js("!!document.querySelector('#ooze-chat.i5')"), "guest: a tap on CHAT opens the window in the new shapes")
        ok(await b.js("document.activeElement!==document.querySelector('#ooze-chat input')"), "guest: opening does not open the keyboard")
        await b.on("#ooze-chat input"); ok(await b.js("document.activeElement===document.querySelector('#ooze-chat input')"), "guest: a tap on the field starts writing")
        await b.cmd("Input.insertText", text="I took your vat."); await b.on("#ooze-chat .send", 1.5)
        got = await until(lambda: a.js("OozeChat.unread()"), 10); ok(got == 1, "host: the counter says %s" % got); await asyncio.sleep(1); await a.shot("5-counter")
        await a.tap(*CHATKEY); L = await a.log(); print("     host reads", L); ok(len(L) == 1 and L[0][1] == "I took your vat.", "host: the guest's message is there"); ok(await a.js("OozeChat.unread()") == 0, "host: opening clears the counter")
        for p, t in ((a, "That's company property."), (b, "So are you."), (a, "See you in court.")):
            await p.on("#ooze-chat input"); await p.cmd("Input.insertText", text=t); await p.on("#ooze-chat .send", 1.8)
        L, M = await a.log(), await b.log(); print("     host ", L, "\n     guest", M)
        ok([x[1] for x in L] == [x[1] for x in M] and len(L) == 4, "both read the same four lines in the same order"); ok([x[2] for x in L] == [x[2] for x in M] and len({x[2] for x in L}) == 2 and len({x[0] for x in L}) == 2, "the same two colours on both sides, two names")
        await a.shot("6-open"); await b.shot("6-open")
        await a.on("#ooze-chat input"); await a.cmd("Input.insertText", text="So was your vat"); await a.js(KEYB); await a.js("document.querySelector('#ooze-chat input').blur();document.querySelector('#ooze-chat input').focus()"); await asyncio.sleep(0.5)
        r = json.loads(await a.js("(()=>{const r=document.querySelector('#ooze-chat').getBoundingClientRect(),c=document.querySelector('canvas').getBoundingClientRect();return JSON.stringify([r.top,r.bottom,c.width,c.height,!!document.querySelector('#ooze-chat.typing')])})()"))
        ok(r[4] and r[0] > 60 and r[1] <= H * .42, "keyboard up: the window lies %d..%d px, under the bar and above the keyboard" % (r[0], r[1])); ok(r[2:4] == [W, H], "keyboard up: the match keeps its size")
        i1 = await a.shot("7-keyboard"); await asyncio.sleep(2.2); i2 = await a.shot("7-keyboard")
        ok(i1.crop((1100, 20, 1430, 80)).tobytes() != i2.crop((1100, 20, 1430, 80)).tobytes(), "the clock runs on while writing")
        await a.on("#ooze-chat .send", 1.5); await a.js("document.querySelector('#kb').remove();visualViewport.height=%d;visualViewport.dispatchEvent(new Event('resize'))" % H)
        ok((await b.log())[-1][1] == "So was your vat", "SEND works with the keyboard up"); ok(await a.js("!document.querySelector('#ooze-chat.typing')"), "keyboard gone: the whole window again")
        await a.on("#ooze-chat .exit"); ok(await a.js("!document.querySelector('#ooze-chat')"), "X closes"); await a.shot("8-closed")
        for p in (a, b):
            e = [l for l in p.logs if "SCRIPT ERROR" in l]; ok(not e, "%s: no script errors %s" % (p.name, e[:2]))
    finally:
        for p in (a, b): open(os.path.join(OUT, p.name + ".log"), "w", encoding="utf8").write("\n".join(p.logs)); await p.end()
        relay.kill()

asyncio.run(main()); print("chat_room_check:", "PASS" if not bad else "%d FAILED" % bad); sys.exit(bad > 0)
