shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// WHERE A RELAY'S BRIDGE WILL BE: faint hexagon outlines, brighter while the warning runs.
uniform vec3 col = vec3(0.62, 0.86, 0.95);
uniform float strength = 0.30;
void fragment() { ALBEDO = col; ALPHA = strength; }
