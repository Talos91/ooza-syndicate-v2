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
	float side = clamp(dot(n, normalize(vec3(-0.75, 0.25, 0.60))) * 0.5 + 0.5, 0.0, 1.0);
	float plate = clamp(-n.x * 1.6 + n.z * 0.8 + 0.45, 0.0, 1.0);   // tops tilted to the light
	float h = smoothstep(-16.0, 12.0, wpos.y);
	lit = COLOR.r * gain * mix(mix(0.55, 1.30, side * side), mix(0.62, 1.12, plate), up) * mix(0.72 + 0.35 * h, 1.0, bed);
	pool = COLOR.g * bed;
	facing = 1.0 - 0.75 * up;
	rim = COLOR.ba * bed;
	float dry = 1.0 - smoothstep(-13.0, -4.0, lake_level);       // no more light from the lake: the back falls into the dark
	lit *= 1.0 - (1.0 - bed) * dry * (0.22 + 0.33 * smoothstep(-12.0, -34.0, wpos.z));
}
void fragment() {
	float y = wpos.y - (map_origin_y + lake_level * map_scale);  // height over the goo now
	vec4 k = texture(tile_tex, vec2(UV.x, UV.y * v_scale));     // rows 0-716 of the artist's tile; alpha = 0.25 + 0.75 wetness
	k.a = (k.a - 0.25) * 1.333;
	vec3 c = k.rgb * lit * mix(vec3(1.0), vec3(0.94, 1.0, 1.10), bed);
	c += vec3(0.075, 0.09, 0.105) * smoothstep(0.90, 0.97, rim.x) * rim.y;   // worn light edge where a plate drops
	float below = clamp((full_y - wpos.y) * 2.0, 0.0, 1.0);      // was under goo at the start: stained, with 5 tide marks
	float tide = smoothstep(0.80, 0.97, fract((full_y - wpos.y) / 2.6)) * below;
	c = mix(c, c * vec3(0.84, 0.88, 0.82), below * 0.35);
	c = mix(c, glow * 0.40, tide * 0.18 * facing);
	float wob = 0.18 * sin(wpos.x * 1.7 + TIME * 0.5) + 0.14 * sin(wpos.z * 2.1 - TIME * 0.4);
	c *= 1.0 - (0.40 + 0.45 * k.a) * smoothstep(1.3 + wob, 0.9 + wob, y);   // wet band, 1 m
	float late = mix(0.22, 1.0, smoothstep(-13.0, -4.0, lake_level));   // the last goo is dull: a calm bed late in the match
	c += late * glow * (exp(-max(y, 0.0) / glow_h * 2.0) * facing * facing + 0.55 * pool * (0.4 + 0.6 * facing)) * (0.55 + 1.0 * dot(k.rgb, vec3(1.0)));
	c = mix(c, shore, smoothstep(0.34 + wob * 0.6, 0.05, y) * 0.9 * (0.4 + 0.6 * late) * clamp(facing * 2.0 - 0.7, 0.0, 1.0));
	ALBEDO = to_scene(c);
}
