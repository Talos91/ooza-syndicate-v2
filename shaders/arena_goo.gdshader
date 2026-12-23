// ARENA A "Blackglass Well" goo (debug only, --arena-a). Unshaded: 3 texture reads (mask twice, gradient once), no lights, no hash noise
// (the live pit_goo_r1 = lit, 0 reads, but a 9-cell Voronoi + 3 octaves of value noise per pixel).
// Layer A = the surface, layer B = deeper, seen through it (parallax from the view ray). A slow swell bends both, so the 24 m tile
// never repeats exactly. to_scene() cancels the scene's screen curve, so the gradient arrives on screen as painted.
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D mask_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D grad_tex : filter_linear, repeat_disable;     // read as display colours
uniform float tile_m = 24.0;
uniform float speed = 1.0;
uniform float deep_ridge = 0.3;                                  // how much of layer B's ridges shows
uniform float body = 1.0;                                        // contrast of the dark and light depth
uniform float depth_m = 2.2;                                     // layer B lies this far under the surface
uniform float swell = 1.3;                                       // m, how far the swell pushes the pattern
uniform float gain = 1.0;
uniform float calib = 0.0;
varying vec3 wpos;
uniform vec4 tone = vec4(0.1, 0.4, 0.5, 0.2);                    // display colour -> scene value (ArenaA.tone)
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = TIME * speed;
	vec2 p = wpos.xz;
	vec2 w = vec2(sin(p.y * 0.21 + t * 0.33) + 0.6 * sin(p.x * 0.13 - p.y * 0.09 + t * 0.21), sin(p.x * 0.19 - t * 0.27) + 0.6 * sin(p.y * 0.15 + p.x * 0.07 - t * 0.24));
	vec3 v = wpos - CAMERA_POSITION_WORLD;
	vec2 deep = v.xz / max(-v.y, 1.0) * depth_m;
	vec2 a = p + w * swell;
	vec2 b = p + deep + w.yx * swell * 0.7;
	a = mat2(vec2(0.94, 0.342), vec2(-0.342, 0.94)) * a;         // 20 deg: no ridge row lines up with the screen
	b = mat2(vec2(0.82, -0.572), vec2(0.572, 0.82)) * b;         // -35 deg
	vec3 A = texture(mask_tex, a / tile_m + vec2(0.0065, 0.0035) * t).rgb;
	vec3 B = texture(mask_tex, b * 1.6667 / tile_m + vec2(-0.0050, 0.0060) * t + vec2(0.35, 0.18)).rgb;
	float zone = 0.62 + 0.38 * sin(p.x * 0.083 + p.y * 0.052 + 1.0) * sin(p.y * 0.097 - p.x * 0.031);   // calm and busy water, 60-90 m
	float base = min(0.796, 0.032 + 0.60 * A.g + 0.19 * B.g + 0.22 * (A.b - 0.41) + 0.11 * (B.b - 0.41));
	base = clamp((base - 0.36) * body + 0.36, 0.0, 0.796);
	float ridge = max(A.r * zone, deep_ridge * B.r);
	float weight = ridge * (0.61 + 0.39 * clamp(A.g + 0.12, 0.0, 1.0));
	float k = clamp(mix(base, 0.76 + 0.24 * A.b, weight), 0.0, 1.0);
	ALBEDO = to_scene(texture(grad_tex, vec2((0.5 + 255.0 * k) / 256.0, 0.5)).rgb * gain);
	if (calib > 0.5) ALBEDO = vec3(pow(2.0, floor(SCREEN_UV.x * 24.0) * 0.4 - 8.8));
}
