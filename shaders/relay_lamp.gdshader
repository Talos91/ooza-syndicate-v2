shader_type spatial;
render_mode unshaded, cull_back;
// A RELAY'S LAMPS and its button's ring. UV2.x = the lamp's place in the row (0..1; 2 = shows the state only), on the ring the way round from the top.
// mode 0 = nobody's (dim green), 1 = ready (green), 2 = moving (red, blink 0/1), 3 = recharging (yellow up to `fill`)
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform int mode = 0;
uniform float fill = 1.0;
uniform float blink = 1.0;
uniform float ring = 0.0;                                 // 1 = the button's ring: it fills in the player's colour
uniform vec3 seat = vec3(0.2, 0.9, 1.0);
varying vec3 nrm;
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() { nrm = NORMAL; }
void fragment() {
	vec3 green = vec3(0.16, 1.0, 0.36);
	vec3 red = vec3(1.0, 0.13, 0.08);
	vec3 yellow = vec3(1.0, 0.74, 0.08);
	float row = UV2.x > 1.5 ? 0.5 : UV2.x;
	vec3 c;
	float lit;
	if (ring > 0.5) {
		c = mode == 2 ? red : seat;
		lit = mode == 2 ? blink : (mode == 0 ? 0.35 : step(UV2.x, fill));
	} else if (mode == 2) { c = red; lit = blink; }
	else if (mode == 3) { c = yellow; lit = UV2.x > 1.5 ? 0.55 : step(row * 0.999 + 0.0005, fill); }
	else { c = green; lit = mode == 1 ? 1.0 : 0.30; }
	float top = 0.5 + 0.5 * normalize(nrm).y;
	vec3 on = mix(c, vec3(1.0), 0.45 * smoothstep(0.80, 1.0, top) * (1.0 - ring));
	ALBEDO = to_scene(mix(c * 0.13 + 0.025, on, lit));
}
