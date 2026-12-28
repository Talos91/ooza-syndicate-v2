shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// THE HOVER BRIDGE'S THRUSTERS: a jet under each (UV.y 0..1) and its light on the goo (UV.y 2..3). Neutral warm white: no player's colour.
void fragment() {
	float y = UV.y;
	float f = y < 1.5 ? pow(1.0 - y, 1.4) * (0.62 + 0.10 * sin(TIME * 23.0)) : pow(max(3.0 - y, 0.0), 2.2) * 0.42;
	ALBEDO = mix(vec3(1.0, 0.86, 0.62), vec3(1.0, 0.97, 0.90), y < 1.5 ? 1.0 - y : 0.0) * f;
}
