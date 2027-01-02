/* Ooze Syndicate 2.0 - no waiting for the GPU to answer a question the page can answer (optimise-0364).
   At the end of every frame the engine's web layer (Emscripten's blitOffscreenFramebuffer) asks WebGL two things: is the
   scissor test on, and which framebuffer is bound. The browser cannot answer before its GPU process has worked through the
   whole frame, so the game stood still for it (about 3.5 ms of every frame in Chrome on the test PC). Both are only what
   the game itself set last, so they are remembered here and answered at once. Nothing drawn changes. */
(() => {
 const SCISSOR = 0x0C11, DRAW_FBO = 0x8CA6, FBO = 0x8D40, DRAW = 0x8CA9;
 const make = HTMLCanvasElement.prototype.getContext;
 HTMLCanvasElement.prototype.getContext = function (type, ...more) {
  const gl = make.call(this, type, ...more);
  if (!gl || type !== 'webgl2' || gl.oozeState) return gl;
  gl.oozeState = true;
  let scissor = false, fbo = null;                 // a new context's own values
  const P = WebGL2RenderingContext.prototype;
  const ask = P.getParameter, on = P.enable, off = P.disable, bind = P.bindFramebuffer, del = P.deleteFramebuffer;
  gl.enable = function (c) { if (c === SCISSOR) scissor = true; on.call(gl, c); };
  gl.disable = function (c) { if (c === SCISSOR) scissor = false; off.call(gl, c); };
  gl.bindFramebuffer = function (t, f) { if (t === FBO || t === DRAW) fbo = f || null; bind.call(gl, t, f); };
  gl.deleteFramebuffer = function (f) { if (f && f === fbo) fbo = null; del.call(gl, f); };
  gl.getParameter = function (p) { return p === SCISSOR ? scissor : p === DRAW_FBO ? fbo : ask.call(gl, p); };
  this.addEventListener('webglcontextrestored', () => { scissor = false; fbo = null; }, true);
  return gl;
 };
})();
