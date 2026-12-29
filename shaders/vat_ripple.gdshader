shader_type canvas_item;
// Small rings running out over the pool from where the stream lands (VatWindow). A flat ellipse: UV 0..1 over its box.
uniform vec4 tint : source_color = vec4(1.0);
uniform float speed = 0.55;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float w = fract(r * 2.6 - TIME * speed);
	float ring = smoothstep(0.0, 0.16, w) * smoothstep(0.42, 0.16, w);
	COLOR = vec4(tint.rgb, tint.a * ring * smoothstep(1.0, 0.45, r));
}
