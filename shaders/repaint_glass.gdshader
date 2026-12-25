shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
// REPAINT TEST (debug only, --repaint): smoky glass, two soft lights and a rim painted by the view direction (vats never turn). No texture, no lights.
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float body = 0.12;               // how much the smoke covers (it lies over the goo: more would dull the goo)
uniform float edge = 0.55;               // light line round the outline: an empty tank still reads as glass
uniform float glint = 0.42;              // the soft reflection on the left; the right one is 0.6 of it
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
}   // VatColumn writes its cut-off height in here (a machine growing or sinking)
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 r = normalize(INV_VIEW_MATRIX[0].xyz);
	float rim = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float x = dot(w.xz, r.xz) / max(length(w.xz), 0.05);                 // -1 left edge .. 1 right edge, the same all the way up a standing wall
	float wall = smoothstep(0.01, 0.06, abs(w.y)) * (1.0 - smoothstep(0.20, 0.31, abs(w.y)));   // glass_fix.py tilts the wall towards the shoulder: the light fades out before it
	float px = fwidth(x);                                                // a phone's tank is ~20 px wide: a streak under a pixel fades instead of flickering
	float a = (x + 0.58) / (0.09 + px);
	float b = (x - 0.74) / (0.05 + px);
	float key = glint * exp(-a * a) * 0.09 / (0.09 + px);                 // soft light on the left
	float back = 0.6 * glint * exp(-b * b) * 0.05 / (0.05 + px);                // thin one on the right
	float line = edge * smoothstep(0.62, 0.97, rim);
	float light = clamp((key + back) * wall + line, 0.0, 1.0);
	ALBEDO = to_scene(mix(vec3(0.13, 0.175, 0.215), vec3(0.72, 0.84, 0.92), clamp(light * 2.2, 0.0, 1.0)));
	ALPHA = clamp(body + 0.1 * rim + 0.8 * light, 0.0, 0.85);
}
