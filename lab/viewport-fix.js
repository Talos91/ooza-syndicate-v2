/* Ooze Syndicate 2.0 - the game fills the real screen on iPhone (Alpha 21). An iPhone 14 Pro home-screen app in
   landscape showed a black band over the bottom ~15 % below the skill dock: Godot sizes its canvas from
   window.innerWidth / innerHeight every frame (canvas_resize_policy 2), and iOS standalone web apps report an
   innerHeight short by the portrait status bar (393 - 59 = 334 CSS px on a 14 Pro) after a rotation - or a
   stale one from the other orientation - while the page itself covers the whole screen (viewport-fit=cover,
   black-translucent status bar). Here, in a standalone / fullscreen page only, innerWidth / innerHeight give
   the real screen size when the reported one falls short of it; the canvas is pinned to the top-left corner
   (a rotation can leave the page scrolled); and OozeViewport.safe() hands the game the safe-area insets
   (notch / Dynamic Island / home indicator, CSS px) so the HUD stays clear of them (main._apply_safe_area).
   A browser tab (toolbars in view) keeps the browser's own numbers. */
(()=>{
 const own = n => Object.getOwnPropertyDescriptor(window, n) || Object.getOwnPropertyDescriptor(Window.prototype, n);
 const dw = own('innerWidth'), dh = own('innerHeight');
 if (!dw || !dh || !dw.get || !dh.get) return;
 const nativeW = () => dw.get.call(window), nativeH = () => dh.get.call(window);
 const ua = navigator.userAgent;
 const ios = /iPhone|iPad|iPod/i.test(ua) || (navigator.maxTouchPoints > 1 && /Macintosh/.test(ua));
 // 0.23.14 (every iPhone): Godot sizes its canvas in device pixels - 3x on most iPhones, ~3 million pixels in landscape.
 // At 2x the board reads the same on a phone, and Safari's WebGL needs less than half the memory and fill rate.
 if (ios && (window.devicePixelRatio || 1) > 2) {
  try { Object.defineProperty(window, 'devicePixelRatio', {configurable: true, get: () => 2}); } catch (e) {}
 }
 function covering() {                      // the page is meant to cover the whole screen
  if (navigator.standalone === true) return true;
  for (const m of ['fullscreen', 'standalone']) if (matchMedia('(display-mode: ' + m + ')').matches) return true;
  return !!(document.fullscreenElement || document.webkitFullscreenElement);
 }
 function size() {
  let w = nativeW(), h = nativeH();
  if (!ios || !covering()) return [w, h];
  const land = matchMedia('(orientation: landscape)').matches;
  const a = screen.width, b = screen.height;  // iOS: always the portrait numbers
  const sw = land ? Math.max(a, b) : Math.min(a, b), sh = land ? Math.min(a, b) : Math.max(a, b);
  // short by up to a quarter (a status bar, a home indicator, the other orientation's leftovers): the screen
  if (w < sw && w >= sw * 0.75) w = sw;
  if (h < sh && h >= sh * 0.75) h = sh;
  return [w, h];
 }
 try {
  Object.defineProperty(window, 'innerWidth', {configurable: true, get: () => size()[0], set: v => {}});
  Object.defineProperty(window, 'innerHeight', {configurable: true, get: () => size()[1], set: v => {}});
 } catch (e) { return; }
 const style = document.createElement('style');
 style.textContent = 'html,body{margin:0;height:100%;overflow:hidden;background:#000}' +
  // A Fold opened and closed again: the canvas still has the wide size, Chrome keeps the page that wide and shrinks it (77 %), so
  // the game never hears of the small screen. So never wider than the page (iOS: its size is corrected above, left alone).
  '#canvas{position:fixed;left:0;top:0' + (ios ? '' : ';max-width:100vw') + '}' +
  '#ooze-safe-probe{position:fixed;left:0;top:0;width:0;height:0;visibility:hidden;pointer-events:none;' +
  'padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)}';
 document.head.appendChild(style);
 let probe = null;
 function safe() {                          // [left, top, right, bottom] in CSS px
  if (!probe) {
   if (!document.body) return [0, 0, 0, 0];
   probe = document.createElement('div'); probe.id = 'ooze-safe-probe'; document.body.appendChild(probe);
  }
  const cs = getComputedStyle(probe), px = s => parseFloat(s) || 0;
  return [px(cs.paddingLeft), px(cs.paddingTop), px(cs.paddingRight), px(cs.paddingBottom)];
 }
 function angle() {                         // the screen's rotation: 90 = the device's top on the LEFT, 270 = on the RIGHT, 0 / 180
  try {                                     // portrait; -1 unknown (3.0 WP4: iOS gives the same inset both sides in landscape,
   if (screen.orientation && typeof screen.orientation.angle === 'number') return screen.orientation.angle;   // this says which
  } catch (e) {}                            // side the notch / Dynamic Island is on - UiKit.resolve_sides)
  if (typeof window.orientation === 'number') return (window.orientation + 360) % 360;
  return -1;
 }
 function settle() {                        // iOS finishes a rotation (and hides its bars) a little later
  if (covering()) window.scrollTo(0, 0);
  for (const ms of [50, 250, 600, 1200]) setTimeout(() => { if (covering()) window.scrollTo(0, 0); dispatchEvent(new Event('ooze-viewport')); }, ms);
 }
 addEventListener('orientationchange', settle);
 addEventListener('resize', settle);
 addEventListener('pageshow', settle);
 if (window.visualViewport) visualViewport.addEventListener('resize', settle);
 // FOLDABLES (ui-fold, 2026-11-07): what the device reports, for the game's quality tier "hi" (PerfProfile.hi_capable).
 // Capability only, never the brand: the screen in CSS px, the WebGL2 max texture size, deviceMemory / hardwareConcurrency
 // (Chromium only; 0 = not reported), and the fold hints where the browser has them (viewport segments, Chrome 138+;
 // device posture, Chrome 132+ / Samsung Internet) - logged, not used to decide.
 let capsCache = null;
 function caps() {
  if (capsCache) return capsCache;
  let maxTex = 0;
  try {
   const c = document.createElement('canvas'), gl = c.getContext('webgl2') || c.getContext('webgl');
   if (gl) { maxTex = gl.getParameter(gl.MAX_TEXTURE_SIZE) || 0; const lose = gl.getExtension('WEBGL_lose_context'); if (lose) lose.loseContext(); }
  } catch (e) {}
  const a = screen.width || 0, b = screen.height || 0;
  let segs = 0, posture = '';
  try { segs = (window.viewport && window.viewport.segments) ? window.viewport.segments.length : 0; } catch (e) {}
  try { posture = (navigator.devicePosture && navigator.devicePosture.type) || ''; } catch (e) {}
  capsCache = {w: Math.max(a, b), h: Math.min(a, b), dpr: window.devicePixelRatio || 1, max_tex: maxTex,
   mem: navigator.deviceMemory || 0, cores: navigator.hardwareConcurrency || 0, segments: segs, posture: posture};
  return capsCache;
 }
 // ?taps in the address (a tester's own screen only; nothing stored, nothing sent): a ring where the browser felt the last finger and
 // one line of sizes. The game draws its own cross and the node it picked (scripts/tap_probe.gd): one screenshot shows which side is off.
 if (/[?&]taps\b/.test(location.search)) addEventListener('pointerdown', e => {
  const c = document.getElementById('canvas'); if (!c || !document.body) return;
  let ring = document.getElementById('ooze-tap-ring'), line = document.getElementById('ooze-tap-line');
  if (!ring) {
   ring = document.createElement('div'); ring.id = 'ooze-tap-ring'; line = document.createElement('div'); line.id = 'ooze-tap-line';
   ring.style.cssText = 'position:fixed;width:44px;height:44px;margin:-24px 0 0 -24px;border:2px solid #fff;border-radius:50%;pointer-events:none;z-index:99999';
   line.style.cssText = 'position:fixed;left:50%;bottom:4px;transform:translateX(-50%);background:#000c;color:#fff;font:12px monospace;padding:2px 6px;pointer-events:none;z-index:99999;white-space:pre;text-align:center';
   document.body.append(ring, line);
  }
  const r = c.getBoundingClientRect(), v = window.visualViewport, n = x => Math.round(x * 10) / 10;
  ring.style.left = e.clientX + 'px'; ring.style.top = e.clientY + 'px';
  line.textContent = 'finger ' + n(e.clientX) + ',' + n(e.clientY) + '  page ' + nativeW() + 'x' + nativeH() + ' @' + n(devicePixelRatio) + '  screen ' + screen.width + 'x' + screen.height + (covering() ? '  full' : '') +
   '\ncanvas ' + c.width + 'x' + c.height + ' shown ' + [r.x, r.y, r.width, r.height].map(n).join(',') + (v ? '  zoom ' + Math.round(v.scale * 100) / 100 + ' at ' + n(v.offsetLeft) + ',' + n(v.offsetTop) : '') + '  scroll ' + n(scrollX) + ',' + n(scrollY);
 }, true);
 window.OozeViewport = {size, safe, angle, nativeSize: () => [nativeW(), nativeH()], covering, caps};
})();
