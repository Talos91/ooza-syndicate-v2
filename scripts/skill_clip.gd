class_name SkillClip
extends Node
## A skill's short clip over its still picture, on the web only: the browser's own video player, muted and looping, lies exactly over the picture.
## The file is clips/<skill id>.mp4 beside the game (repo: web/clips/), never in the pack; the version in its address keeps an old one from being shown.
## The picture under it is what you see while the clip loads, when the file is missing, when the phone will not play it (iPhone low power mode starts
## it with the next tap) and outside the browser. One video at most: a sheet drawn anew (a resize, a fold) keeps the one that plays.
## The page glue is installed at run time (as Menu.NAME_UI_JS), so the export's script list stays as it is.

const JS := """(()=>{if(window.OozeClip)return;
let v=null,url='',box=null,bad='',made=0,gone=0;
function lay(){const c=document.getElementById('canvas');if(!v||!box||!c)return;const b=c.getBoundingClientRect(),s=v.style,px=n=>n+'px';
s.left=px(b.left+box[0]*b.width);s.top=px(b.top+box[1]*b.height);s.width=px(box[2]*b.width);s.height=px(box[3]*b.height);s.borderRadius=px(box[4]*b.width)}
const again={};function go(){if(!v||!v.paused)return;const p=v.play();if(p)p.catch(()=>{})}
function drop(){const o=v;v=null;if(!o)return;gone++;o.pause();o.removeAttribute('src');o.load();o.remove()}
function remove(){drop();url='';bad='';box=null}
function show(u,x,y,w,h,r){box=[x,y,w,h,r];if(u===bad)return;if(u!==url||!v){drop();url=u;made++;
const o=v=document.createElement('video');o.className='ooze-skill-clip';o.muted=true;o.defaultMuted=true;o.loop=true;o.autoplay=true;o.playsInline=true;
for(const a of ['muted','playsinline','webkit-playsinline','disablepictureinpicture','disableremoteplayback'])o.setAttribute(a,'');
o.setAttribute('aria-hidden','true');o.preload='auto';
o.style.cssText='position:fixed;z-index:5;margin:0;object-fit:cover;pointer-events:none;opacity:0;transition:opacity .2s;background:transparent';
const seen=()=>{if(o===v)o.style.opacity=1};
o.addEventListener('playing',()=>{if(o.requestVideoFrameCallback)o.requestVideoFrameCallback(seen);else setTimeout(seen,60)});
o.addEventListener('canplay',()=>{if(o===v)go()});
o.addEventListener('error',()=>{if(o===v){bad=url;again[url]=(again[url]||0)+1;drop()}});
o.src=u+(again[u]?'&again='+again[u]:'');document.body.appendChild(o);go()}lay()}
addEventListener('resize',lay);if(window.visualViewport)visualViewport.addEventListener('resize',lay);
addEventListener('pointerdown',go,true);document.addEventListener('visibilitychange',()=>{if(!document.hidden)go()});
window.OozeClip={show,remove,state:()=>({made,gone,bad,url,on:!!v,shown:!!v&&v.style.opacity==='1',t:v?v.currentTime:-1,w:v?v.videoWidth:0})}})()"""

static var _cur: SkillClip                         # the one that may show a video
static var _up := false                            # the page has been asked for one
static var test_page := Callable()                 # tests: gets the words for the page instead (and there is a "page" off the web)

var src := ""
var radius := 0.0                                  # the window's corners, in the picture's own units
var _sent := []


static func over(picture: Control, id: String, corner: float) -> void:
	if not OS.has_feature("web") and not test_page.is_valid():
		return
	var c := SkillClip.new()
	c.src = "clips/%s.mp4?v=%s" % [id, str(Rules.VERSION).uri_encode()]
	c.radius = corner
	picture.add_child(c)


func _enter_tree() -> void:
	_cur = self
	_sent = []


func _exit_tree() -> void:
	if _cur == self:
		_cur = null
		SkillClip._tidy.call_deferred()            # (not at once: a sheet drawn anew takes the video over)


static func _page(js: String) -> void:
	if test_page.is_valid():
		test_page.call(js)
	else:
		JavaScriptBridge.eval(js, true)


static func _tidy() -> void:
	if _up and not is_instance_valid(_cur):
		_up = false
		_page("window.OozeClip&&OozeClip.remove()")


func _process(_dt: float) -> void:
	if _cur != self:
		return
	var pic := get_parent() as Control
	if not pic.is_visible_in_tree() or _covered(pic):
		if _up:
			_up = false
			_sent = []
			_page("window.OozeClip&&OozeClip.remove()")
		return
	var t := pic.get_global_transform_with_canvas()
	var vp := get_viewport().get_visible_rect().size
	var s := pic.size * t.get_scale()
	var now := [t.origin.x / vp.x, t.origin.y / vp.y, s.x / vp.x, s.y / vp.y, radius * t.get_scale().x / vp.x]
	if now == _sent:
		return
	if _sent.is_empty():
		_page(JS)
	_sent = now
	_up = true
	_page("window.OozeClip&&OozeClip.show(%s,%f,%f,%f,%f,%f)" % ([JSON.stringify(src)] + now))


func _covered(pic: Control) -> bool:
	## Another sheet lies over ours (each one's dim carries "modal"): a video would shine through it.
	var n: Node = pic
	while n.get_parent() != null:
		var up := n.get_parent()
		for i in range(n.get_index() + 1, up.get_child_count()):
			var c := up.get_child(i)
			if c is CanvasItem and c.has_meta("modal") and (c as CanvasItem).visible and not c.is_queued_for_deletion():
				return true
		if up is Menu:
			return false
		n = up
	return false
