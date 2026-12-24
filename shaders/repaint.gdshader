shader_type spatial;
render_mode unshaded, cull_back;
// REPAINT TEST (debug only, --repaint): a painted machine that never turns. The light is IN the paint; the game's lights add nothing.
// tone / to_scene cancel the scene's screen curve (ArenaA.tone), so a painted grey 107 is 107 on the screen.
uniform sampler2D paint : filter_linear_mipmap;          // display values on purpose (no source_color)
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float gain = 1.0;
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void fragment() {
	ALBEDO = to_scene(texture(paint, UV).rgb * gain);
}
