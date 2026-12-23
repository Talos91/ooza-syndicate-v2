// ARENA A rock (debug only): the kit pieces and the pit bed, BEFORE the artist's rock paint. Unshaded with its own cool upper-left light
// per vertex (flat faces), so no scene light, no normal map. Kit: 0 texture reads (2 when the paint comes); bed: 1.
// The game's part: the wet band, the goo's glow on the stone, the bright shore line and faint tide marks, all from lake_y.
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float use_tex = 0.0;
uniform float lake_level = -2.9;                                 // pit metres (Pit3D.set_time writes it)
uniform float map_scale = 1.0;
uniform float map_origin_y = 0.0;
uniform float full_y = -3.0;
uniform vec3 dark; uniform vec3 mid; uniform vec3 light;         // rock palette #14171C / #2B313B / #666A70
uniform vec3 glow; uniform vec3 shore;                           // goo olive / goo bright line
uniform float glow_h = 3.4;
uniform float top_k = 1.0;                                       // how light the tops are (the bed less than the columns)
varying vec3 wpos;
varying vec3 lit;
varying float facing;
uniform vec4 tone = vec4(0.1, 0.4, 0.5, 0.2);                    // display colour -> scene value (ArenaA.tone)
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	float up = smoothstep(0.35, 0.95, n.y);
	float side = clamp(dot(n, normalize(vec3(-0.75, 0.25, 0.60))), 0.0, 1.0);
	float h = smoothstep(-16.0, 12.0, wpos.y);
	lit = mix(dark * (0.25 + 0.65 * h), mid, side * side * (0.35 + 0.65 * h));
	lit = mix(lit, mix(mid * 0.8, light, 0.70 * clamp(-n.x * 1.6 + n.z * 0.8 + 0.35, 0.0, 1.0)) * (0.55 + 0.45 * h) * top_k, up);
	facing = 1.0 - 0.75 * up;
}
void fragment() {
	float y = wpos.y - (map_origin_y + lake_level * map_scale);  // height over the goo now
	vec3 c = lit;
	if (use_tex > 0.5) { float g = dot(texture(albedo_tex, UV).rgb, vec3(0.3, 0.5, 0.2)); c *= clamp(0.35 + g * 7.0, 0.35, 1.7); }
	float below = clamp((full_y - wpos.y) * 2.0, 0.0, 1.0);      // was under goo at the start: stained, with 5 tide marks
	float tide = smoothstep(0.80, 0.97, fract((full_y - wpos.y) / 2.6)) * below;
	c = mix(c, c * vec3(0.72, 0.72, 0.56), below * 0.7);
	c = mix(c, glow * 0.55, tide * 0.35);
	float wob = 0.18 * sin(wpos.x * 1.7 + TIME * 0.5) + 0.14 * sin(wpos.z * 2.1 - TIME * 0.4);
	c *= 1.0 - 0.55 * smoothstep(1.3 + wob, 0.9 + wob, y);       // wet band, 1 m
	c += glow * exp(-max(y, 0.0) / glow_h * 2.0) * facing * facing;
	c = mix(c, shore, smoothstep(0.34 + wob * 0.6, 0.05, y) * 0.9 * clamp(facing * 2.0 - 0.7, 0.0, 1.0));
	ALBEDO = to_scene(c);
}
