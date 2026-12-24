shader_type spatial;
render_mode unshaded, cull_back;
// REPAINT TEST (debug only, --repaint): a painted unit. The paint holds only light from ABOVE (true for every heading); what depends on the
// view - one soft highlight from the upper left and the dark edge - is added here in VIEW space, so it stays put while the unit turns.
// Paint alpha = 0.25 + 0.75 * goo: only goo takes the player's hue, gear and eye keep their colours. tone / to_scene as in repaint.gdshader.
uniform sampler2D paint : filter_linear_mipmap;
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float hue_shift = 0.0;
uniform float like_vex = 0.0;                // 1 = the goo takes VEX's hue and strength at the same brightness: one body colour per player
uniform float own_hue = 0.0;                 // Mats.V4_BODY_HUE of this unit (hue_shift is counted from it)
uniform float lift = 1.0;                    // power on the goo's brightness
uniform float highlight = 0.75;
uniform float edge = 0.60;
uniform float gain = 1.0;
uniform float tint_glow = 1.0;               // marks a v4 unit for Mats.is_v4
uniform vec3 accent : source_color = vec3(1.0);       // UnitView.style sets these; the paint does not need them
uniform vec3 tint_color : source_color = vec3(1.0);
uniform float rim_gain = 0.0;
uniform float self_glow = 0.0;
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

uniform float leg_amp = 0.0;                // model units (a Rodin unit is ~1.9 tall)
uniform float leg_h = 0.22;                 // feet region height
uniform vec2 leg_r = vec2(0.3, 0.45);       // radius range where the feet are fully weighted
uniform float leg_stride = 0.55;            // metres of travel per leg cycle
uniform float leg_bob = 0.0;                // whole-body squash-and-stretch on each step (a fraction), for a unit whose feet barely move

void vertex() {
	if (leg_amp > 0.0 || leg_bob > 0.0) {
		vec3 fwd = normalize(MODEL_MATRIX[2].xyz);
		float ph0 = dot(MODEL_MATRIX[3].xz, fwd.xz) / leg_stride * 6.2831853;
		float bob = sin(ph0 * 2.0) * leg_bob;               // two steps per cycle
		VERTEX.y *= 1.0 + bob;
		VERTEX.xz *= 1.0 - 0.5 * bob;
		float w = (1.0 - smoothstep(0.03, leg_h, VERTEX.y)) * smoothstep(leg_r.x, leg_r.y, length(VERTEX.xz));
		float ph = ph0 + (VERTEX.x * VERTEX.z > 0.0 ? 0.0 : 3.1415927);
		VERTEX.z += sin(ph) * leg_amp * w;
		VERTEX.y += max(0.0, cos(ph)) * leg_amp * 0.6 * w;
	}
}

void fragment() {
	vec4 k = texture(paint, UV);
	float goo = clamp((k.a - 0.25) * 1.3333, 0.0, 1.0);
	vec3 hsv = rgb2hsv(k.rgb);
	if (like_vex > 0.5) {                                                                        // measured on vex_paint_a.png
		hsv.z = pow(hsv.z, lift);
		hsv.x = own_hue + clamp(0.043 - 0.085 * (hsv.z - 0.42), -0.004, 0.043);
		hsv.y = min(hsv.y, mix(0.93, 0.60, smoothstep(0.80, 1.0, hsv.z)));
	}
	hsv.x = fract(hsv.x + hue_shift);
	vec3 c = mix(k.rgb, hsv2rgb(hsv), goo) * gain;
	vec3 n = normalize(NORMAL);
	float facing = clamp(dot(n, VIEW), 0.0, 1.0);
	c *= mix(1.0 - edge, 1.0, smoothstep(0.10, 0.55, facing));                                  // dark edge in its own colour
	float h = dot(n, normalize(vec3(-0.42, 0.62, 0.66)));
	c = mix(c, vec3(1.0), highlight * mix(0.25, 1.0, goo) * smoothstep(0.945, 0.985, h));         // one soft highlight
	ALBEDO = to_scene(c);
}
