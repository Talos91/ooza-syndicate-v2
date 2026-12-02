// MAP r1 pit rock (rock C, baked 2026-11-27) + the live drain overlay of build_rock_C.py, for Godot 4.6 (gl_compatibility ok).
// Baked maps (from OOZE3_MapR1_Pit_r1_*.glb, UV0): base colour, roughness (glTF metallicRoughness, G), tangent normal.
// Live: 5 tide rings + oily drips between the full and dry goo levels (fixed world-height bands) and the wet sheen in the 1 m
// above the goo, all from ONE uniform, lake_level. Heights are in map metres (Blender metres, z up = Godot y up); if the map
// root is scaled to game metres, set map_scale = 0.78927 (world units per map metre) and map_origin_y = the root's world y.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rough_tex : hint_roughness_g, filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_disable;

uniform float lake_level = -2.9;      // current goo height, map metres: -2.9 full (0:00) -> -15.5 dry (4:00)
uniform float full_level = -2.9;
uniform float dry_level = -15.5;
uniform float ring_steps = 5.0;
uniform float map_scale = 1.0;
uniform float map_origin_y = 0.0;
// linear colours, as in Blender (not sRGB)
uniform vec3 tide_color = vec3(0.040, 0.027, 0.014);
uniform vec3 wet_color = vec3(0.020, 0.016, 0.012);
uniform float wet_rough = 0.38;

varying vec3 map_pos;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	map_pos = vec3(w.x, w.y - map_origin_y, w.z) / map_scale;
}

float mr(float x, float a, float b, float c, float d) { return mix(c, d, clamp((x - a) / (b - a), 0.0, 1.0)); }
float h3(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float vnoise(vec3 p) {
	vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
	           mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	float z = map_pos.y;
	float step_h = (full_level - dry_level) / ring_steps;
	float gg = fract((z - dry_level) / step_h);
	float inband = mr(z, full_level + 0.25, full_level, 0.0, 1.0) * mr(z, dry_level - 0.2, dry_level, 0.0, 1.0);
	float ring = mr(gg, 0.155, 0.17, 1.0, 0.0) * inband;
	// drips: vertical streaks (Blender: noise of P * (2.5, 2.5, 0.15), 2 octaves, 0.55..0.65)
	vec3 q = map_pos * vec3(2.5, 0.15, 2.5);
	float n = (vnoise(q) + 0.5 * vnoise(q * 2.0)) / 1.5;
	float drip = mr(gg, 0.72, 0.99, 0.0, 1.0) * mr(n, 0.55, 0.65, 0.0, 1.0) * inband;
	float wet = mr(z - lake_level, 0.0, 1.0, 1.0, 0.0);

	vec3 col = texture(albedo_tex, UV).rgb;
	col = mix(col, tide_color, ring);
	col = mix(col, tide_color, drip * 0.8);
	col = mix(col, wet_color, wet * 0.7);
	ALBEDO = col;
	float wetall = max(max(ring, drip * 0.8), wet);
	ROUGHNESS = mix(texture(rough_tex, UV).g, wet_rough, wetall);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
}
