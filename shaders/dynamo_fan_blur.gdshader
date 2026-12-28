shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
// THE JUICER'S FAN AT SPEED: what the eye sees of the racing blades, one soft disc over them (UV = place, 1 = the wall). It does not turn, so nothing can flicker.
uniform vec4 glow : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float speed = 0.0;               // 0 idle .. 1 racing
varying vec2 at;
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() { at = UV; }
void fragment() {
	float r = length(at);
	float a = atan(at.y, at.x);
	vec3 g = pow(glow.rgb, vec3(1.0 / 2.2));
	vec3 c = mix(vec3(0.13, 0.15, 0.18), g, 0.42 + 0.20 * smoothstep(0.4, 1.0, r));                     // dark metal and goo light, mixed as the gaps are
	c = mix(c, vec3(0.80, 0.86, 0.92), 0.38 * pow(0.5 + 0.5 * cos(a * 2.0 + 1.3), 6.0));              // the light stands still on it: two soft fans across from each other
	c = mix(c, vec3(1.0), 0.10 * smoothstep(0.03, 0.0, abs(r - 0.62)) + 0.08 * smoothstep(0.02, 0.0, abs(r - 0.82)));
	ALBEDO = to_scene(c);
	ALPHA = speed * 0.80 * smoothstep(0.26, 0.34, r) * smoothstep(1.0, 0.95, r);
}
