// ARENA A rock (debug only): the artist's painted kit and the lake bed (tools/arena_a/make_bed.py). Unshaded, 1 texture read: the
// tile's colour with the mask's wetness in alpha. The dry stone is tile x vertex grey (the artist's own light) x a last touch of the
// upper-left light, because pieces are turned to any angle. The game's part on top: wet band, goo glow, bright shore line, tide marks.
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D tile_tex : filter_linear_mipmap, repeat_enable;   // display values on purpose (no source_color)
uniform float bed = 0.0;                                         // 1: the lake bed (COLOR.g = light of a last pool)
uniform float lake_level = -2.9;                                 // pit metres (Pit3D.set_time writes it)
uniform float map_scale = 1.0;
uniform float map_origin_y = 0.0;
uniform float full_y = -3.0;
uniform vec3 glow; uniform vec3 shore;                           // goo olive / goo bright line
uniform float glow_h = 3.4;
uniform float v_scale = 1.428173;                              // rows 0-716 of the artist's rock tile fill the game copy (bark: 1)
uniform float gain = 1.0;                                        // brightness of the dry stone
uniform float con = 1.0;                                         // contrast of the paint round its middle value (1 = as painted)
uniform float form = 1.0;                                        // light on tops / shade on sides, over the artist's paint (1 = as before)
uniform vec3 tint = vec3(1.0);
uniform float edge_k = 0.0;                                      // painted light along the top edges of the plates (rock-kit-edges.glb only)
uniform float rim_k = 1.0;                                       // the lake bed's own light edge (its plates carry it in COLOR.ba)
uniform float edge_w = 0.30;                                     // its width in metres
uniform float edge_dir = 0.0;                                    // 0 = every edge alike, 1 = only edges that face the light, broken by the paint
uniform float top_px = 0.0;                                      // > 0: tops take their paint straight from above at this many sheet pixels a metre
uniform float cap = 0.24;                                        // tops above this brightness are held back
uniform float deep = 1.0;                                        // x the painted pit's drain (Pit3D.FLOOR_K): the light's story runs on the drained share
uniform float haze_m = 46.0;                                     // m under the full lake where the haze is full
uniform float haze_k = 0.0;                                      // 0 = none
uniform vec3 haze = vec3(0.05, 0.1, 0.09);
uniform vec4 decks[24];                                          // the bed only: x, z, -, there 0-1 (Hover): the platforms' shadows
uniform int deck_n = 0;
varying float shade;
varying vec3 top_edge;
varying float is_top;
varying vec3 plate_n;
varying float edge_lit;
varying vec3 wpos;
varying float lit;
varying float pool;
varying float facing;
varying vec2 rim;
uniform vec4 tone = vec4(0.1, 0.4, 0.5, 0.2);                    // display colour -> scene value (ArenaA.tone)
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	float up = smoothstep(0.35, 0.95, n.y);
	is_top = step(0.6, n.y);
	plate_n = n;
	float side = clamp(dot(n, normalize(vec3(-0.75, 0.25, 0.60))) * 0.5 + 0.5, 0.0, 1.0);
	float plate = clamp(-n.x * 1.6 + n.z * 0.8 + 0.45, 0.0, 1.0);   // tops tilted to the light
	float h = smoothstep(-16.0, 12.0, wpos.y);
	lit = COLOR.r * gain * mix(mix(0.55, 1.30, side * side), mix(0.62, 1.12, plate), up) * mix(0.72 + 0.35 * h, 1.0, bed);
	lit *= mix(mix(1.0, 0.80, form - 1.0), mix(1.0, 1.45, form - 1.0), up);
	top_edge = COLOR.gba * 16.0;
	edge_lit = mix(0.35 + 0.65 * side, 1.0, up) * (0.7 + 0.3 * h);
	pool = COLOR.g * bed;
	facing = 1.0 - 0.75 * up;
	rim = COLOR.ba * bed;
	float dry = 1.0 - smoothstep(-13.0, -4.0, -2.9 + (lake_level + 2.9) / deep);       // no more light from the lake: the back falls into the dark
	lit *= 1.0 - (1.0 - bed) * dry * (0.22 + 0.33 * smoothstep(-12.0, -34.0, wpos.z));
	shade = 0.0;
	if (bed > 0.5) for (int i = 0; i < deck_n; i++) {
		float there = decks[i].w;
		shade = max(shade, there * (1.0 - smoothstep(4.0 * there, 9.5 * there + 0.01, length(wpos.xz - decks[i].xy))));
	}
}
void fragment() {
	float y = wpos.y - (map_origin_y + lake_level * map_scale);  // height over the goo now
	vec4 k = texture(tile_tex, vec2(UV.x, UV.y * v_scale));     // rows 0-716 of the artist's tile; alpha = 0.25 + 0.75 wetness
	if (top_px > 0.0 && is_top > 0.5) {                          // rows 520-708 = the painted tops; the strip folds back at its ends, each plate is turned by its own tilt
		vec2 pn = floor(normalize(plate_n).xz * 60.0 + 0.5);
		float an = dot(pn, vec2(1.37, 2.71));
		mat2 r = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an)));
		vec2 s = r * wpos.xz * top_px + vec2(an * 311.0, an * 97.0);
		s.y = 520.0 + abs(mod(s.y, 376.0) - 188.0);
		vec2 q = vec2(1.0, v_scale) / 1024.0;
		k = textureGrad(tile_tex, s * q, r * dFdx(wpos.xz) * top_px * q, r * dFdy(wpos.xz) * top_px * q);
	}
	k.a = (k.a - 0.25) * 1.333;
	k.rgb = tint * k.rgb * pow(max(dot(k.rgb, vec3(0.333)), 0.004) / 0.23, con - 1.0);
	vec3 c = k.rgb * lit * mix(vec3(1.0), vec3(0.94, 1.0, 1.10), bed);
	float ragged = 1.0;
	vec3 toward = vec3(1.0);                                      // per edge: does it face the light (front left)?
	if (edge_dir > 0.0) {
		vec3 px_ = dFdx(wpos); vec3 py_ = dFdy(wpos); vec3 cr = cross(px_, py_);
		mat3 inv = mat3(cross(py_, cr), cross(cr, px_), vec3(0.0));
		vec3 ex = dFdx(top_edge); vec3 ey = dFdy(top_edge);
		vec2 l = vec2(-0.55, 0.835);
		float rx = dFdx(rim.x); float ry = dFdy(rim.x);
		for (int i = 0; i < 3; i++) toward[i] = dot(-normalize((inv[0] * ex[i] + inv[1] * ey[i]).xz + 1e-9), l);
		toward = mix(vec3(1.0), 0.10 + 0.90 * smoothstep(-0.1, 0.8, toward), edge_dir);
		float rl = dot(normalize((inv[0] * rx + inv[1] * ry).xz + 1e-9), l);
		float brk = sin(wpos.x * 1.9 + wpos.z * 0.8) * sin(wpos.z * 1.5 - wpos.x * 0.9 + 1.3) + 0.5 * sin(wpos.x * 4.3 - wpos.z * 3.1);
		ragged = mix(1.0, (0.25 + 0.75 * smoothstep(-0.45, 0.55, brk)) * clamp(dot(k.rgb, vec3(0.333)) * 5.0, 0.4, 1.3), edge_dir);
		c += rim_k * vec3(0.075, 0.09, 0.105) * smoothstep(0.90, 0.97, rim.x) * rim.y * ragged * mix(1.0, 0.10 + 0.90 * smoothstep(-0.1, 0.8, rl), edge_dir);
	} else
	c += rim_k * vec3(0.075, 0.09, 0.105) * smoothstep(0.90, 0.97, rim.x) * rim.y;   // worn light edge where a plate drops
	if (edge_k > 0.0) {                                           // width and strength follow the paint, so the line looks drawn; never under 1.2 pixels wide
		vec3 px = fwidth(top_edge) * 1.2;
		float drawn = clamp(dot(k.rgb, vec3(0.333)) * 4.0, 0.65, 1.15) * mix(1.0, ragged, 0.5);
		vec3 e = smoothstep(max(vec3(edge_w * drawn), px), max(vec3(edge_w * drawn * 0.35), px * 0.3), top_edge);
		float top = dot(c, vec3(0.3, 0.5, 0.2));
		c *= mix(1.0, (cap + 0.09 * (1.0 - exp((cap - top) * 5.0))) / max(top, 0.01), step(cap, top));      // no top goes near white
		c += vec3(0.20, 0.27, 0.33) * edge_k * edge_lit * drawn * ragged * max(e.x * toward.x, max(e.y * toward.y, e.z * toward.z)) * smoothstep(0.02, 0.15, y);
	}
	float below = clamp((full_y - wpos.y) * 2.0, 0.0, 1.0);      // was under goo at the start: stained, with 5 tide marks
	float tide = smoothstep(0.80, 0.97, fract((full_y - wpos.y) / (2.6 * deep))) * below;
	c = mix(c, c * vec3(0.84, 0.88, 0.82), below * 0.35);
	c = mix(c, glow * 0.40, tide * 0.18 * facing);
	float wob = 0.18 * sin(wpos.x * 1.7 + TIME * 0.5) + 0.14 * sin(wpos.z * 2.1 - TIME * 0.4);
	c *= 1.0 - (0.40 + 0.45 * k.a) * smoothstep(1.3 + wob, 0.9 + wob, y);   // wet band, 1 m
	float late = mix(0.22, 1.0, smoothstep(-13.0, -4.0, -2.9 + (lake_level + 2.9) / deep));   // the last goo is dull: a calm bed late in the match
	c += late * glow * (exp(-max(y, 0.0) / glow_h * 2.0) * facing * facing + 0.55 * pool * (0.4 + 0.6 * facing)) * (0.55 + 1.0 * dot(k.rgb, vec3(1.0)));
	c = mix(c, shore, smoothstep(0.34 + wob * 0.6, 0.05, y) * 0.9 * (0.4 + 0.6 * late) * clamp(facing * 2.0 - 0.7, 0.0, 1.0));
	c = mix(c, haze, haze_k * smoothstep(0.0, 1.0, (full_y - wpos.y) / haze_m));
	c *= 1.0 - 0.70 * shade * step(0.01, haze_k);      // the depth: every metre down is hazier
	ALBEDO = to_scene(c);
}
