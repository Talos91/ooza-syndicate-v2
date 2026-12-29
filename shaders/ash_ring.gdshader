shader_type spatial;
// The loser's wave when its juicer is captured (ForgePulse): a ring of dull ash drifting over the ground. It covers, it never
// lights: no additive glow, so it can't be read as a bonus. The band sits at r 0.82 of the plane, as in flare.gdshader's mode 2.
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 color : source_color = vec4(0.35, 0.33, 0.32, 1.0);
uniform float strength = 0.5;
uniform float thickness = 0.05;
uniform float grain = 9.0;         // clumps round the ring

float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	vec2 d = q / max(r, 0.001);
	float n = noise2(d * grain + vec2(40.0)) * 0.6 + noise2(d * grain * 2.7 + vec2(r * 30.0 + 90.0)) * 0.4;
	float band = exp(-pow((r - 0.82) / max(thickness * (0.6 + 0.8 * n), 0.003), 2.0));
	ALBEDO = color.rgb * (0.75 + 0.5 * n);
	ALPHA = clamp(band * strength * (0.55 + 0.8 * n), 0.0, 1.0) * (1.0 - smoothstep(0.95, 1.0, r));
}
