"""The match's chat window (web/chat-ui.js in HudI5.chat_skin's shapes) in headless Chrome over a match picture.
  python tests/chat_i5_check.py <dir of hud_i5_shots> <tag> <css width> <css height>
Needs 8-chat-key-<tag>.png and chat-skin-<tag>.json there; writes 9-chat-open-<tag>.png and 9-chat-typing-<tag>.png. Checks places, 44 px touches, sending, errors, closing."""
import json, os, re, subprocess, sys, tempfile
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
d, tag, w, h = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
js = open(root + "/web/chat-ui.js", encoding="utf8").read(); skin = open(d + "/chat-skin-%s.json" % tag, encoding="utf8").read()
bg = "file:///" + os.path.abspath(d + "/8-chat-key-%s.png" % tag).replace("\\", "/")
hist = json.dumps([{"id": i + 1, "pid": p, "who": "X", "seat": "AB"[p - 1], "text": t} for i, (p, t) in enumerate([(2, "First."), (1, "I took your vat."), (2, "That's company property."), (2, "So are you.")])])
TEST = """
const C=OozeChat,out=[],ok=(b,t)=>out.push((b?'PASS ':'FAIL ')+t),q=s=>document.querySelector('#ooze-chat '+s);
C.sync(true,HIST,'1');ok(C.unread()===3,'unread counts only the rival: '+C.unread());C.show(SKIN);C.show(SKIN);
ok(document.querySelectorAll('#ooze-chat').length===1,'one window');ok(C.unread()===0,'opening clears the counter');
const box=document.querySelector('#ooze-chat').getBoundingClientRect();ok(box.left>=0&&box.top>=0&&box.right<=%d&&box.bottom<=%d,'inside the screen '+[box.left,box.top,box.right,box.bottom].map(Math.round));
for(const s of ['.exit','input','.send']){const r=q(s).getBoundingClientRect();ok(Math.min(r.width,r.height)>=43.9,s+' '+r.width.toFixed(1)+' x '+r.height.toFixed(1));
 ok(document.elementFromPoint(r.x+r.width/2,r.y+r.height/2)===q(s),s+' takes the touch')}
ok(document.activeElement!==q('input'),'opening does not open the keyboard');
ok(parseFloat(getComputedStyle(q('#ooze-chat-log')).fontSize)>=12.4,'text '+getComputedStyle(q('#ooze-chat-log')).fontSize);
q('input').value=' hello ';q('.send').click();ok(C.takeMessage()==='hello','SEND hands the words over');ok(q('input').value===''&&!q('form').hidden,'the field is empty and still there');
C.error('Please wait a moment before sending again.');ok(q('input').placeholder.startsWith('Please wait'),'an error shows in the field');
KEYB;q('input').focus();const tb=document.querySelector('#ooze-chat').getBoundingClientRect(),low=VH-tb.bottom;ok(document.querySelector('#ooze-chat.typing')!==null&&low>=0&&tb.top>=0,'keyboard up: the window ends '+Math.round(low)+' px above it, top at '+Math.round(tb.top));
for(const s of ['.exit','input','.send']){const r=q(s).getBoundingClientRect();ok(Math.min(r.width,r.height)>=43.9&&r.bottom<=VH,'keyboard up: '+s+' '+r.width.toFixed(1)+' x '+r.height.toFixed(1));ok(document.elementFromPoint(r.x+r.width/2,r.y+r.height/2)===q(s),'keyboard up: '+s+' takes the touch')}
q('input').blur();ok(!document.querySelector('#ooze-chat.typing'),'keyboard gone: the whole window again');
q('.exit').click();ok(!document.querySelector('#ooze-chat'),'X closes');C.show('');ok(!document.querySelector('#ooze-chat.i5')&&!!document.querySelector('#ooze-chat'),'without a skin: the old window (lobby)');
console.log('RESULT '+out.join(' | '));"""
bad = 0
KEYB = "const VH=Math.round(%d*.42);Object.defineProperty(window,'visualViewport',{value:Object.assign(new EventTarget(),{height:VH,width:%d,offsetTop:0,offsetLeft:0,scale:1}),configurable:true})" % (h, w)   # a made-up keyboard over the lower 58 %
for mode in ["test", "shot", "typing"]:
    body = TEST.replace("KEYB", KEYB).replace("box.right<=%d&&box.bottom<=%d", "box.right<=%d&&box.bottom<=%d" % (w, h)) if mode == "test" else ("" if mode == "shot" else KEYB + ";") + "OozeChat.sync(true,HIST,'1');OozeChat.show(SKIN);" + ("" if mode == "shot" else "const i=document.querySelector('#ooze-chat input');i.value='So was your vat';i.focus();const kb=document.createElement('div');kb.style.cssText='position:fixed;z-index:9999;left:0;right:0;bottom:0;top:'+VH+'px;background:#3a3f47;color:#c8ccd2;display:grid;place-items:center;font:20px system-ui';kb.textContent='phone keyboard (stand-in)';document.body.append(kb)")
    page = "<!doctype html><meta charset=utf8><body style='margin:0;overflow:hidden'><img id=canvas src='%s' style='width:%dpx;height:%dpx;display:block'><script>%s</script><script>const HIST=%s,SKIN=%s;onload=()=>{%s}</script>" % (bg, w, h, js, json.dumps(hist), json.dumps(skin), body)
    t = tempfile.mkdtemp(); f = t + "/p.html"; open(f, "w", encoding="utf8").write(page)
    a = [CHROME, "--headless=new", "--user-data-dir=" + t + "/prof", "--allow-file-access-from-files", "--window-size=%d,%d" % (w, h + (200 if mode == "test" else 0)), "--force-device-scale-factor=3" if w < 1000 else "--force-device-scale-factor=2",
         "--virtual-time-budget=3000", "--enable-logging=stderr", "--v=0", "--hide-scrollbars", "--screenshot=" + (os.path.abspath(d + "/9-chat-open-%s.png" % tag) if mode == "shot" else os.path.abspath(d + "/9-chat-typing-%s.png" % tag) if mode == "typing" else t + "/x.png"), "file:///" + f.replace("\\", "/")]
    err = subprocess.run(a, capture_output=True, timeout=60).stderr.decode("utf8", "replace")
    if mode == "test":
        m = re.search(r"RESULT (.*?)\", source", err, re.S)
        lines = m.group(1).split(" | ") if m else ["FAIL no result: " + err[-400:]]
        print("\n".join(lines)); bad = sum(l.startswith("FAIL") for l in lines)
print("chat_i5_check %s: %s" % (tag, "PASS" if not bad else "%d FAILED" % bad)); sys.exit(bad > 0)
