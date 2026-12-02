// MAP r1 goo lake + spill pools (palette B / rock C): neutral near-black, glossy, with sparse brass glints.
// Glints = Blender's PIT3_goo_C_neutral recipe (Voronoi F1 spots, ramp 0 -> 0.22, noise mask 0.48..0.62, x 0.225, colour
// 0.32 / 0.22 / 0.09) but in WORLD x/z metres: Blender sampled Object coordinates of a +-1 quad, so its glints barely showed.
// glint_strength = 0 matches the Blender renders exactly. Godot 4.6, gl_compatibility ok.
// 0.30.7 (pit-0307): lake_tint = the map's lake colour (Pit3D, assets/pit/pit_maps.json), mixed into the near-black goo and a faint
// glow so the hue reads under the game light; tint_albedo / tint_glow set how much.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 goo_color = vec3(0.009, 0.0075, 0.006);    // linear
uniform float goo_rough = 0.45;                          // 0.30.7: was 0.12 (the sun burned a white hotspot, the sky greyed the pools)
uniform vec3 glint_color = vec3(0.32, 0.22, 0.09);      // linear brass
uniform float glint_strength = 1.0;
uniform float glint_cell = 0.09;                        // cells per map metre (Blender Voronoi scale)
uniform float mask_scale = 0.03;
uniform float map_scale = 1.0;                          // world units per map metre (0.78927 in game metres)
uniform vec4 lake_tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float tint_albedo = 0.16;
uniform float tint_glow = 0.08;
uniform float goo_specular = 0.12;                      // 0.30.7: was 0.5 (the sky reflection greyed the lake and pools)

varying vec2 map_xz;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	map_xz = w.xz / map_scale;
}

float mr(float x, float a, float b, float c, float d) { return mix(c, d, clamp((x - a) / (b - a), 0.0, 1.0)); }
vec2 h22(vec2 p) { vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973)); a += dot(a, a.yzx + 33.33); return fract((a.xx + a.yz) * a.zy); }
float h21(vec2 p) { vec3 a = fract(p.xyx * 0.1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float voronoi_f1(vec2 p) {
	vec2 i = floor(p), f = fract(p); float d = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); d = min(d, length(g + h22(i + g) - f));
	}
	return d;
}

void fragment() {
	ALBEDO = goo_color + lake_tint.rgb * tint_albedo;
	ROUGHNESS = goo_rough;
	METALLIC = 0.0;
	SPECULAR = goo_specular;
	float spot = mr(voronoi_f1(map_xz * glint_cell), 0.0, 0.22, 1.0, 0.0);
	vec2 m = map_xz * mask_scale;
	float mask = mr((vnoise(m) + 0.5 * vnoise(m * 2.0) + 0.25 * vnoise(m * 4.0)) / 1.75, 0.48, 0.62, 0.0, 1.0);
	EMISSION = glint_color * spot * mask * 0.225 * glint_strength + lake_tint.rgb * tint_glow;
}
