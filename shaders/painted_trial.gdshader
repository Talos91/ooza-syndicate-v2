shader_type spatial;
render_mode unshaded, cull_back;
// PAINTED-MODEL TRIAL B (2026-12-23, debug only: --painted=B). For Better or Rift's paint shader (033 paint.gdshader) adapted
// to a closed 3D mesh under the tilted Ooze camera: the light is fixed in VIEW space (a unit looks the same whichever way it
// turns), a hard toon band, a small warm sheen, a rim in the player's colour (ONE MAIN COLOUR) and a dark edge toward the
// silhouette. The painted atlas carries the baked AO. Units: the paint is hue-shifted to the seat colour like creature.gdshader
// and the atlas alpha is the neon mask (tint). Structures: hue_shift 0, no mask.

uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float hue_shift = 0.0;
uniform vec3 accent : source_color = vec3(1.0);
uniform float rim_gain = 0.8;
uniform float self_glow = 0.0;              // kept so UnitView.style can set it (unused)
uniform vec3 tint_color : source_color = vec3(1.0);
uniform float tint_mix = 0.0;               // > 0: atlas alpha = neon mask
uniform float tint_glow = 0.0;              // > 0 marks a v4 unit for Mats.is_v4
uniform float albedo_gain = 1.0;
uniform float shade_base = 0.62;            // shadow side of the toon band
uniform float edge_dark = 1.0;              // dark edge toward the silhouette (0 = off)
uniform float sheen_gain = 0.13;
uniform float leg_amp = 0.0;
uniform float leg_h = 0.22;
uniform vec2 leg_r = vec2(0.3, 0.45);
uniform float leg_stride = 0.55;
uniform float leg_bob = 0.0;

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

void vertex() {
	if (leg_amp > 0.0 || leg_bob > 0.0) {        // creature.gdshader's walk, unchanged
		vec3 fwd = normalize(MODEL_MATRIX[2].xyz);
		float ph0 = dot(MODEL_MATRIX[3].xz, fwd.xz) / leg_stride * 6.2831853;
		float bob = sin(ph0 * 2.0) * leg_bob;
		VERTEX.y *= 1.0 + bob;
		VERTEX.xz *= 1.0 - 0.5 * bob;
		float w = (1.0 - smoothstep(0.03, leg_h, VERTEX.y)) * smoothstep(leg_r.x, leg_r.y, length(VERTEX.xz));
		float ph = ph0 + (VERTEX.x * VERTEX.z > 0.0 ? 0.0 : 3.1415927);
		VERTEX.z += sin(ph) * leg_amp * w;
		VERTEX.y += max(0.0, cos(ph)) * leg_amp * 0.6 * w;
	}
}

void fragment() {
	vec4 ink = texture(paint, UV);
	vec3 hsv = rgb2hsv(ink.rgb);
	hsv.x = fract(hsv.x + hue_shift);
	vec3 base = hsv2rgb(hsv) * albedo_gain;
	float tm = tint_mix > 0.0 ? ink.a : 0.0;
	vec3 n = normalize(NORMAL);
	vec3 sun = normalize(vec3(-0.52, 0.79, 0.55));
	float facing = max(dot(n, VIEW), 0.0);
	float light = dot(sun, n);
	float band = smoothstep(0.16, 0.21, light);
	float sheen = pow(max(dot(normalize(sun + VIEW), n), 0.0), 17.0);
	float rim = pow(1.0 - facing, 2.0);
	vec3 col = base * (vec3(shade_base, shade_base * 0.95, shade_base * 1.05) + band * vec3(0.32, 0.30, 0.27) + light * 0.085);
	col += vec3(1.0, 0.82, 0.51) * sheen * sheen_gain;
	col += accent * rim * rim_gain * 0.35;
	col = mix(vec3(0.035, 0.03, 0.05), col, mix(1.0, smoothstep(0.04, 0.26, facing), edge_dark));
	col = mix(col, tint_color * 1.15, tm * 0.9);   // the neon in the seat colour, flat and bright (unshaded)
	ALBEDO = col;
}
