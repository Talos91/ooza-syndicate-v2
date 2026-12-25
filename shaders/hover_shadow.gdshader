// HOVERING PLATFORMS (scripts/hover.gd): the soft shadow of a platform on the goo. No texture. INSTANCE_CUSTOM.x: 1 = there, 0 = gone.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float strength = 0.45;
uniform vec4 tone = vec4(0.1, 0.4, 0.5, 0.2);                    // ArenaA.tone
varying float there;
void vertex() { there = INSTANCE_CUSTOM.x; }
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(tone.x);
	ALPHA = strength * smoothstep(0.0, 0.05, there) * (1.0 - smoothstep(0.41 * there, there + 0.001, r));
}
