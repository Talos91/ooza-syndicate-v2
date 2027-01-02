/* Ooze Syndicate 2.0 - pick up a new build by itself (Alpha 16). Godot's PWA service worker serves the
   cached game first, and a new build's worker waits until every tab of the game is closed - so phones
   and installed apps kept showing an old alpha. This asks for the new worker on every load and, once
   it is installed, tells it to take over ('update' is handled by Godot's own worker: skipWaiting,
   claim, reload the page), unless a match or a room is on: then it waits until the game is back on
   the menu.
   0.31.5 (ROOM FULL bug, 2026-12-07: one phone still ran 0.31.3 a day after 0.31.4, so the two phones
   could never share a room): a page whose worker was swapped under it without the reload (a phone tab
   kept in the background) is STALE and reloads on the menu; every new worker gets its own kick (one
   failed kick no longer blocks the next build); the game asks before opening a room (oozeStale) and
   when a room says it runs a newer build (oozeUpdateNow).
   optimise-0364 (the "cached" start was slower than the cold one): Godot registers its worker only once the game runs, so
   the first visit's download went past it and the second visit fetched the whole pack again. Now the first visit keeps its
   own download (keep) and hands it to the worker's cache once that exists. */
(()=>{
 if (!('serviceWorker' in navigator)) return;
 const sw = navigator.serviceWorker;
 const loadCtl = sw.controller;                  // the worker that served this page's game files
 let kicked = null, pending = null, reg = null, reloading = false;
 // The game sets window.oozeBusy while a match or an online room is on (Net.set_busy): a reload
 // then would end the match (and close the room for everyone if this is the host), so the new
 // worker waits for the menu.
 const busy = () => { try { return !!window.oozeBusy; } catch (e) { return false; } };
 const kick = (w, force) => { if (!w || (w === kicked && !force)) return; if (busy() && !force) { pending = w; return; } kicked = w; pending = null; w.postMessage('update'); };
 // A new worker took over without reloading this page: the game in memory is the old build.
 const stale = () => !!(loadCtl && sw.controller && sw.controller !== loadCtl);
 const reload = () => { if (reloading) return; reloading = true; location.reload(); };
 sw.addEventListener('controllerchange', () => { if (loadCtl && !busy() && !kicked) reload(); });   // after a kick Godot's worker reloads us itself
 setInterval(() => { if (busy()) return; if (pending) kick(pending); else if (stale()) reload(); }, 5000);
 function watch(r) {
  if (!r) return;
  reg = r;
  if (r.waiting && sw.controller) kick(r.waiting);
  r.addEventListener('updatefound', () => {
   const nw = r.installing;
   if (!nw) return;
   nw.addEventListener('statechange', () => {
    if (nw.state === 'installed' && sw.controller) kick(nw);
   });
  });
  if (r.installing) r.installing.addEventListener('statechange', () => { if (r.waiting && sw.controller) kick(r.waiting); });
  r.update().catch(() => {});
  let tries = 0;                                  // the new worker may install before we listen
  const poll = setInterval(() => { if (r.waiting && sw.controller) kick(r.waiting); if (kicked || ++tries > 15) clearInterval(poll); }, 2000);
 }
 // The game, before it opens a room: true = this page is not the newest build here and is updating now
 // (the room would only meet phones on the new build with "another version").
 window.oozeStale = () => {
  if (stale()) { reload(); return true; }
  if (reg && reg.waiting && sw.controller) { kick(reg.waiting, true); return true; }
  if (reg) reg.update().catch(() => {});
  return false;
 };
 // The game, when a room runs a newer build than this page: fetch it and take it now (we are on the menu).
 window.oozeUpdateNow = () => {
  if (window.oozeStale()) return;
  sw.getRegistration().then(r => {
   if (!r) return reload();
   reg = reg || r;
   return r.update().then(() => {
    if (r.waiting) return kick(r.waiting, true);
    if (r.installing) return r.installing.addEventListener('statechange', () => { if (r.waiting) kick(r.waiting, true); });
    reload();                                      // no newer worker: a plain reload (HTTP cache or no worker at all)
   });
  }).catch(() => reload());
 };
 // --- the first visit's download, kept for the second one
 const HOLD = 'ooze-first-visit ' + new URL('.', location.href).pathname, BIG = ['index.wasm', 'index.pck'];
 const here = f => new URL(f, location.href.split(/[?#]/)[0]).href, saved = [];
 if (window.caches) caches.delete(HOLD).catch(() => {});     // left over from a visit that was closed half-way
 if (window.caches && !loadCtl) {
  const real = window.fetch;
  window.fetch = function (u, ...o) {
   const p = real.call(this, u, ...o), f = BIG.find(n => typeof u === 'string' && new URL(u, location.href).href === here(n));
   if (!f) return p;
   return p.then(r => {
    if (r.ok) { const c = r.clone(); saved.push(caches.open(HOLD).then(h => h.put(here(f), c)).then(() => f)); }
    if (saved.length === BIG.length) { window.fetch = real; keep().catch(() => {}).then(() => caches.delete(HOLD)).catch(() => {}); }
    return r;
   });
  };
 }
 async function keep() {
  await Promise.all(saved);
  await sw.ready;
  const size = t => (/"index\.pck":(\d+)/.exec(t) || [])[1];
  const hold = await caches.open(HOLD);
  for (const k of await caches.keys()) {                       // the worker's cache = the one that holds this folder's index.html
   if (k === HOLD) continue;
   const c = await caches.open(k), page = await c.match(here('index.html'));
   // never an old pack beside a new page: the worker's page must name the very pack we downloaded
   if (!page || size(await page.text()) !== String(GODOT_CONFIG.fileSizes['index.pck'])) continue;
   for (const f of BIG) {
    if (!(await c.match(here(f)))) await c.put(here(f), await hold.match(here(f)));
    await hold.delete(here(f));
   }
  }
 }
 addEventListener('load', () => sw.getRegistration().then(watch).catch(() => {}));
 setInterval(() => sw.getRegistration().then(r => r && r.update()).catch(() => {}), 10 * 60 * 1000);
})();
