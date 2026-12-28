// ARENA A goo light round the platforms (debug only): one soft pool of light on the goo at each column's foot (UV2.x = 0) and a skirt on
// the deck's lower side and the air under it (UV2.x = 1). 1 texture read in the pools. Fades as the lake sinks away from the decks.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 colour = vec3(0.50, 0.54, 0.13);
uniform sampler2D mask_tex : filter_linear_mipmap, repeat_enable;
uniform float pool_k = 0.55;
uniform float skirt_k = 0.6;
uniform float full_level = -2.9;                                 // the lake at 0:00
uniform float lake_level = -2.9;                                 // pit metres (Pit3D.set_time writes it)
uniform vec4 tone = vec4(0.1, 0.4, 0.5, 0.2);
uniform float speed = 1.0;                                      // ArenaA.GOO_LOOKS
uniform float clock = -1.0;                                     // >= 0: the goo stands still at this second (comparison pictures)
varying vec2 at;
varying float part;
varying vec3 wpos;
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() { at = UV; part = UV2.x; wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = clock >= 0.0 ? clock : TIME * speed;
	float near = clamp(1.0 - (full_level - lake_level) / 14.0, 0.12, 1.0);
	ALBEDO = to_scene(colour);
	if (part < 0.5) {
		float r = length(at);
		float wob = 0.06 * sin(wpos.x * 0.9 + t * 0.4) + 0.06 * sin(wpos.z * 1.1 - t * 0.33);
		float f = clamp(1.0 - r + wob * (1.0 - r), 0.0, 1.0);
		vec2 u = mat2(vec2(0.94, 0.342), vec2(-0.342, 0.94)) * (wpos.xz + 0.9 * vec2(sin(wpos.z * 0.21 + t * 0.33), sin(wpos.x * 0.19 - t * 0.27))) / 34.0 + vec2(0.0065, 0.0035) * t;
		vec3 g = textureLod(mask_tex, u, 2.5).rgb;           // the goo's own pattern takes the light, so it is no fog
		ALPHA = pool_k * clamp(1.5 * (g.g - 0.12) + 2.0 * g.r, 0.08, 1.0) * f * f * (3.0 - 2.0 * f) * mix(0.6, 1.0, near);
	} else {                                                     // on a black side: painted, not added (the screen curve eats faint light)
		float k = skirt_k * at.y * near;
		ALBEDO = to_scene(colour * k);
		ALPHA = smoothstep(0.03, 0.25, k) * 0.9;
	}
}
