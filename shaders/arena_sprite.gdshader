// ARENA A goo sprites (debug only): bubbles, rings and glints on the lake. One MultiMesh, one draw call, 1 texture read. INSTANCE_CUSTOM = phase, period s, kind.
// The quads lie ON the goo and are stretched so the game camera sees the artist's flattened drawing unchanged: they never cut the surface.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec3 dark; uniform vec3 mid; uniform vec3 light;         // from the goo gradient
uniform float speed = 1.0;                                      // ArenaA.GOO_LOOKS
uniform float clock = -1.0;                                     // >= 0: the goo stands still at this second (comparison pictures)
uniform float strength = 1.0;
uniform float sparkle = 1.0;                                    // the glints, on top of strength
varying flat float fade;
uniform vec4 tone = vec4(0.1, 0.4, 0.5, 0.2);                    // display colour -> scene value (ArenaA.tone)
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
	float s = fract((clock >= 0.0 ? clock : TIME * speed) / INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x);
	float cell = 0.0, size = 1.0; fade = 0.0;
	if (INSTANCE_CUSTOM.z < 0.5) {                               // bubble: forms, sits, pops, leaves a ring
		if (s < 0.14) { cell = 0.0; size = 0.6 + s / 0.14 * 0.4; fade = s / 0.14; }
		else if (s < 0.56) { cell = INSTANCE_CUSTOM.w > 0.5 ? 3.0 : 1.0; size = 0.92 + 0.08 * sin(s * 40.0); fade = 1.0; }
		else if (s < 0.60) { cell = 2.0; fade = 1.0; }
		else if (s < 0.85) { cell = s < 0.68 ? 4.0 : 5.0; size = 0.7 + (s - 0.60) * 2.6; fade = 1.0 - (s - 0.60) / 0.25; }
	} else {                                                     // glint: a short flash
		cell = INSTANCE_CUSTOM.w > 0.5 ? 7.0 : 6.0;
		fade = s < 0.3 ? sin(s / 0.3 * PI) * sparkle : 0.0;
	}
	VERTEX.xz *= size * step(0.001, fade);
	UV = (UV + vec2(mod(cell, 4.0), floor(cell / 4.0))) / vec2(4.0, 2.0);
}
void fragment() {
	vec4 c = texture(sheet, UV);
	ALBEDO = c.r < 0.5 ? mix(dark, mid, c.r * 2.0) : mix(mid, light, c.r * 2.0 - 1.0);
	ALBEDO = to_scene(ALBEDO);
	ALPHA = c.a * fade * 0.95 * strength;
}
