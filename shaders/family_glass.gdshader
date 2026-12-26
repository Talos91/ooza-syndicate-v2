shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
// MACHINE FAMILY: clear glass over lit goo: a light line round the outline, one soft streak on the left, a thin one on the right. The machines never turn.
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float body = 0.06;
uniform float edge = 0.55;
uniform float glint = 0.55;
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
}   // VatColumn writes its cut-off height in here
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 w = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 r = normalize(INV_VIEW_MATRIX[0].xyz);
	float rim = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float x = dot(w.xz, r.xz) / max(length(w.xz), 0.05);
	float wall = 1.0 - smoothstep(0.45, 0.8, abs(w.y));
	float px = fwidth(x);                                                            // a streak thinner than a pixel fades instead of flickering
	float a = (x + 0.60) / (0.09 + px);
	float b = (x - 0.74) / (0.05 + px);
	float streak = glint * exp(-a * a) * 0.09 / (0.09 + px) + 0.6 * glint * exp(-b * b) * 0.05 / (0.05 + px);
	float light = clamp(streak * wall + edge * smoothstep(0.62, 0.97, rim), 0.0, 1.0);
	ALBEDO = to_scene(mix(vec3(0.13, 0.175, 0.215), vec3(0.78, 0.92, 0.98), clamp(light * 2.2, 0.0, 1.0)));
	ALPHA = clamp(body + 0.1 * rim + 0.8 * light, 0.0, 0.85);
}
