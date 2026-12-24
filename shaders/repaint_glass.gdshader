shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;
// REPAINT TEST (debug only, --repaint): smoky glass, light painted by the view direction (vats never turn). No texture, no lights.
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float body = 0.42;               // how much the smoke covers
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
}   // VatColumn writes its cut-off height in here (a machine growing or sinking)
void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = 1.0 - clamp(dot(n, VIEW), 0.0, 1.0);
	float side = 1.0 - smoothstep(0.55, 0.9, abs(n.y));                 // the wall, not the cap
	float key = smoothstep(0.17, 0.05, abs(n.x + 0.52)) * side;         // broad light on the left
	float back = smoothstep(0.07, 0.02, abs(n.x - 0.70)) * side;        // thin one on the right
	float line = smoothstep(0.50, 0.92, rim);
	float light = clamp(0.75 * key + 0.65 * back + 0.55 * line, 0.0, 1.0);
	ALBEDO = to_scene(mix(vec3(0.13, 0.175, 0.215), vec3(0.72, 0.84, 0.92), light));
	ALPHA = clamp(body + 0.25 * rim + 0.85 * light, 0.0, 0.92);
}
