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
uniform float sunk = 0.0;                                       // 0 full lake, 1 = HAZE_M down: the goo is seen through the haze of the pit
varying vec3 wpos;
uniform vec4 tone = vec4(0.1, 0.4, 0.5, 0.2);                    // display colour -> scene value (ArenaA.tone)
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
#ifdef HOVER
// HOVER TRIAL (scripts/hover.gd): the goo is drawn into the producing platforms. Summed per vertex of the lake grid, so neighbours blend.
const int MAX_DECKS = 24;
uniform vec4 decks[MAX_DECKS];                                   // x, z, pull 0-1, there 0-1
uniform vec3 deck_col[MAX_DECKS];
uniform int deck_n = 0;
uniform float flow_mps = 1.5;                                    // m/s toward the platform at full pull
uniform float flow_t = 6.0;                                      // s: one of the two crossfaded moves
uniform float flow_tile = 20.0;                                  // m: the current's own, finer streaks
uniform float flow_line = 0.8;                                   // how bright they get
uniform float flow_gain = 0.3;                                   // extra light on them, and darker goo between them
uniform float stretch = 0.65;                                    // how far the pattern is drawn out toward the platform
uniform float lift = 0.35;                                       // how much of the calm dark pools wakes up in a current
uniform float shade_k = 0.55;
uniform float tint_k = 0.0;
varying vec4 pull;                                               // xy: way out from the platforms x pull; z: how much current; w: shadow
varying vec2 bend;
varying vec4 body_col;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pull = vec4(0.0);
	bend = vec2(0.0);
	body_col = vec4(0.0);
	float sum = 0.0001;
	for (int i = 0; i < deck_n; i++) {
		vec2 d = wpos.xz - decks[i].xy;
		float r = max(length(d), 0.01);
		vec2 o = d / r;
		float s = decks[i].z;
		float g = (1.0 - smoothstep(9.0, 15.0 + 8.0 * s, r)) * smoothstep(0.0, 4.0, r) * smoothstep(0.0, 0.35, s);
		pull.xy += o * g * s;
		pull.z += g * (0.45 + 0.55 * s);
		bend -= o * g * g * stretch * (r - 7.0);
		sum += g * g;
		float there = decks[i].w;
		pull.w = max(pull.w, there * (1.0 - smoothstep(3.5 * there, 8.6 * there + 0.01, r)));
		float c = (1.0 - smoothstep(7.5, 13.0, r)) * smoothstep(0.0, 0.35, s);
		body_col += vec4(deck_col[i] * c, c);
	}
	bend /= sum;                                                 // between two platforms: half way
	pull.z = min(pull.z, 1.0);
}
#else
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
#endif
void fragment() {
	float t = clock >= 0.0 ? clock : TIME * speed;
	vec2 p = wpos.xz;
	vec2 w = vec2(sin(p.y * 0.21 + t * 0.33) + 0.6 * sin(p.x * 0.13 - p.y * 0.09 + t * 0.21), sin(p.x * 0.19 - t * 0.27) + 0.6 * sin(p.y * 0.15 + p.x * 0.07 - t * 0.24));
	vec3 v = wpos - CAMERA_POSITION_WORLD;
	vec2 deep = v.xz / max(-v.y, 1.0) * depth_m;
#ifdef HOVER
	float ft = (clock >= 0.0 ? clock : TIME) / flow_t + 0.12 * (sin(p.x * 0.23 + p.y * 0.11) + sin(p.y * 0.19 - p.x * 0.07));
	float ph = fract(ft);
	float ph2 = fract(ft + 0.5);
	vec2 go = pull.xy * flow_mps * flow_t * (1.0 - stretch);
	vec2 f = p + w * swell * 0.35 + bend;
	vec2 f1 = (f + go * (ph - 0.5)) / flow_tile;
	vec2 f2 = (f + go * (ph2 - 0.5)) / flow_tile + vec2(0.37, 0.21);
#endif
	vec2 a = p + w * swell;
	vec2 b = p + deep + w.yx * swell * 0.7;
	a = mat2(vec2(0.94, 0.342), vec2(-0.342, 0.94)) * a;         // 20 deg: no ridge row lines up with the screen
	b = mat2(vec2(0.82, -0.572), vec2(0.572, 0.82)) * b;         // -35 deg
	vec2 ua = a / tile_m + vec2(0.0065, 0.0035) * t;
	vec3 A = texture(mask_tex, ua).rgb;
	float soft = textureLod(mask_tex, ua, 3.4).r;                // the same lines, 10 texels wide: their glow
#ifdef HOVER
	float mx = abs(1.0 - 2.0 * ph);                              // the move that is about to jump back is the one not seen
	vec3 C = mix(texture(mask_tex, f1).rgb, texture(mask_tex, f2).rgb, mx);
	A = mix(A, vec3(min(C.r * flow_line, 1.0), C.g * (1.0 - flow_gain), C.b), pull.z);
	soft = mix(soft, C.r * flow_line, pull.z);
#endif
	vec3 B = texture(mask_tex, b * 1.6667 / tile_m + vec2(-0.0050, 0.0060) * t + vec2(0.35, 0.18)).rgb;
	// a few busy streams, calm dark pools between them (60-90 m waves, so no tile shows)
	float zone = smoothstep(-0.50, 0.45, sin(p.x * 0.103 + p.y * 0.062 + 0.6 + t * 0.02) * sin(p.y * 0.117 - p.x * 0.041 + 0.4) + 0.25 * sin(p.x * 0.21 - p.y * 0.17));
#ifdef HOVER
	zone = mix(zone, max(zone, 0.95), lift * pull.z + 0.3 * pull.z);
#endif
	float depth = clamp((0.60 * A.g + 0.40 * B.g + 0.25 * (A.b - 0.41) - 0.36) * body + 0.36, 0.0, 1.0);
	float k = depth * (0.50 + 0.32 * zone) + halo * soft * (0.15 + 0.85 * zone) + deep_ridge * B.r;
	float ridge = A.r * smoothstep(thin, thin + 0.15, soft);
	k = mix(k, 0.80 + 0.20 * A.b, ridge * (0.10 + 0.90 * zone) * (0.55 + 0.45 * A.g));
#ifdef HOVER
	k += flow_gain * pull.z * C.r;
#endif
	k -= black * (1.0 - smoothstep(0.15, 0.55, k));
	k -= max(k - 0.5, 0.0) * (1.0 - line);                       // everything brighter than the middle olive comes down together
	k = clamp(k, 0.0, 1.0);
	vec3 c = mix(g0, g1, smoothstep(0.0, 0.28, k));
	c = mix(c, g2, smoothstep(0.24, 0.55, k));
	c = mix(c, g3, smoothstep(0.52, 0.80, k));
	c = mix(c, g4, smoothstep(0.78, 1.0, k));
#ifdef HOVER
	float bl = min(body_col.a, 1.0) * tint_k;
	vec3 bc = body_col.rgb / max(body_col.a, 0.001);
	c = mix(c, bc * (0.10 + 0.75 * max(c.r, c.g)), bl);          // the goo keeps its own light and dark
	c *= 1.0 - shade_k * pull.w;
#endif
	ALBEDO = to_scene(mix(c * gain, vec3(0.110, 0.188, 0.184), 0.45 * smoothstep(0.0, 1.0, sunk)));
	if (calib > 0.5) ALBEDO = vec3(pow(2.0, floor(SCREEN_UV.x * 24.0) * 0.4 - 8.8));
}
