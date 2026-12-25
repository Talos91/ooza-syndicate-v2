shader_type spatial;
render_mode unshaded, cull_back;
// REPAINT TEST (debug only, --repaint): a painted machine that never turns. The light is IN the paint; the game's lights add nothing.
// tone / to_scene cancel the scene's screen curve (ArenaA.tone), so a painted grey 107 is 107 on the screen.
uniform sampler2D paint : filter_linear_mipmap;          // display values on purpose (no source_color)
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float gain = 1.0;
uniform float rim = 0.0;                                  // light edge on round dark metal (paint alpha = 0.25 + 0.75 * round; never 0, or the importer rewrites the colour): dome, pipes. Flat parts have none
uniform float shine = 0.0;
uniform float light = 0.0;                                // --machines-light: grey metal lifted towards silver, the darkest most; 0 = as painted
vec3 lighter(vec3 c) {
	float v = max(c.r, max(c.g, c.b));
	float grey = 1.0 - smoothstep(0.22, 0.45, (v - min(c.r, min(c.g, c.b))) / max(v, 0.12));   // copper, lamps and stripes keep their paint
	float add = light * max(0.0, 0.92 - v) * smoothstep(0.0, 0.2, v);                           // the seams stay dark: a lifted base keeps its shape
	return c + vec3(add * mix(0.35, 1.0, grey));
}
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
}   // VatColumn writes its cut-off height in here (a machine growing or sinking)
void fragment() {
	vec4 k = texture(paint, UV);
	vec3 c = lighter(k.rgb * gain);
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	float up = smoothstep(-0.35, 0.35, dot(n, normalize(vec3(-0.45, 0.8, 0.0))));        // the lit side, upper left
	float line = smoothstep(0.80, 0.45, facing) * mix(0.35, 1.0, up);
	float h = smoothstep(0.86, 0.97, dot(n, normalize(vec3(-0.42, 0.62, 0.66))));          // one soft reflection on a dome,
	h = max(h, smoothstep(0.20, 0.05, abs(n.x + 0.42)) * smoothstep(0.45, 0.25, abs(n.y)));  // one long streak on a pipe
	c = mix(c, vec3(0.80, 0.86, 0.92), clamp(clamp((k.a - 0.25) * 1.3333, 0.0, 1.0) * (rim * line + shine * h), 0.0, 1.0));
	ALBEDO = to_scene(c);
}
