// ARENA A "Blackglass Well" goo (debug only, --arena-a). Unshaded: 3 texture reads (mask: sharp, blurred, deep layer), no lights, no hash noise
// (the live pit_goo_r1 = lit, 0 reads, but a 9-cell Voronoi + 3 octaves of value noise per pixel).
// Layer A = the surface, layer B = deeper, seen through it (parallax from the view ray). A slow swell bends both, so the 24 m tile
// never repeats exactly. to_scene() cancels the scene's screen curve, so the colours arrive on screen as written here.
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D mask_tex : filter_linear_mipmap, repeat_enable;
// the artist's gradient as five stops (no texture read), pushed toward picture A: the depth greener and deeper, the bright lines yellower and
// paler, so they stay between the BLOOM green (hue 81+) and gold (hue 45-58, saturated)
uniform vec3 g0 = vec3(0.028, 0.055, 0.016);
uniform vec3 g1 = vec3(0.095, 0.155, 0.022);
uniform vec3 g2 = vec3(0.250, 0.315, 0.040);
uniform vec3 g3 = vec3(0.500, 0.540, 0.130);
uniform vec3 g4 = vec3(0.830, 0.840, 0.420);
uniform float halo = 0.55;                                       // the soft light round the bright lines
uniform float tile_m = 24.0;
uniform float speed = 1.0;                                      // ArenaA.GOO_LOOKS
uniform float clock = -1.0;                                     // >= 0: the goo stands still at this second (comparison pictures)
uniform float line = 1.0;                                       // how much of the bright part (lines and patches) stays
uniform float thin = -1.0;                                      // 0.1-0.3: only the heart of a line stays
uniform float black = 0.0;                                      // sinks the darkest part of the depth to black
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
	float t = clock >= 0.0 ? clock : TIME * speed;
	vec2 p = wpos.xz;
	vec2 w = vec2(sin(p.y * 0.21 + t * 0.33) + 0.6 * sin(p.x * 0.13 - p.y * 0.09 + t * 0.21), sin(p.x * 0.19 - t * 0.27) + 0.6 * sin(p.y * 0.15 + p.x * 0.07 - t * 0.24));
	vec3 v = wpos - CAMERA_POSITION_WORLD;
	vec2 deep = v.xz / max(-v.y, 1.0) * depth_m;
	vec2 a = p + w * swell;
	vec2 b = p + deep + w.yx * swell * 0.7;
	a = mat2(vec2(0.94, 0.342), vec2(-0.342, 0.94)) * a;         // 20 deg: no ridge row lines up with the screen
	b = mat2(vec2(0.82, -0.572), vec2(0.572, 0.82)) * b;         // -35 deg
	vec2 ua = a / tile_m + vec2(0.0065, 0.0035) * t;
	vec3 A = texture(mask_tex, ua).rgb;
	float soft = textureLod(mask_tex, ua, 3.4).r;                // the same lines, 10 texels wide: their glow
	vec3 B = texture(mask_tex, b * 1.6667 / tile_m + vec2(-0.0050, 0.0060) * t + vec2(0.35, 0.18)).rgb;
	// a few busy streams, calm dark pools between them (60-90 m waves, so no tile shows)
	float zone = smoothstep(-0.50, 0.45, sin(p.x * 0.103 + p.y * 0.062 + 0.6 + t * 0.02) * sin(p.y * 0.117 - p.x * 0.041 + 0.4) + 0.25 * sin(p.x * 0.21 - p.y * 0.17));
	float depth = clamp((0.60 * A.g + 0.40 * B.g + 0.25 * (A.b - 0.41) - 0.36) * body + 0.36, 0.0, 1.0);
	float k = depth * (0.50 + 0.32 * zone) + halo * soft * (0.15 + 0.85 * zone) + deep_ridge * B.r;
	float ridge = A.r * smoothstep(thin, thin + 0.15, soft);
	k = mix(k, 0.80 + 0.20 * A.b, ridge * (0.10 + 0.90 * zone) * (0.55 + 0.45 * A.g));
	k -= black * (1.0 - smoothstep(0.15, 0.55, k));
	k -= max(k - 0.5, 0.0) * (1.0 - line);                       // everything brighter than the middle olive comes down together
	k = clamp(k, 0.0, 1.0);
	vec3 c = mix(g0, g1, smoothstep(0.0, 0.28, k));
	c = mix(c, g2, smoothstep(0.24, 0.55, k));
	c = mix(c, g3, smoothstep(0.52, 0.80, k));
	c = mix(c, g4, smoothstep(0.78, 1.0, k));
	ALBEDO = to_scene(c * gain);
	if (calib > 0.5) ALBEDO = vec3(pow(2.0, floor(SCREEN_UV.x * 24.0) * 0.4 - 8.8));
}
