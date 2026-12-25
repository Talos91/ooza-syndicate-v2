shader_type spatial;
render_mode unshaded, cull_back;
// MACHINE FAMILY: the painted sheet as it is (the light is IN the paint), and the six blades of every iris (UV2 = tank + 1, blade; 0 = not an iris).
uniform sampler2D paint : filter_linear_mipmap;          // display values on purpose (no source_color)
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);          // cancels the scene's screen curve (ArenaA.tone)
uniform float gain = 1.0;
uniform vec4 mouths[5];                                   // xyz, inner diameter
uniform vec3 hinge[6];                                    // of an iris 1 m wide
uniform float open[5];                                    // 0 closed .. 1 open
uniform float angle = 1.3963;
uniform float shrink = 0.16;
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
	int t = int(UV2.x + 0.5) - 1;
	if (t >= 0 && t < 5) {
		vec4 m = mouths[t];
		vec3 h = hinge[clamp(int(UV2.y + 0.5), 0, 5)];
		vec3 q = ((VERTEX - m.xyz) / m.w - h) * mix(1.07, shrink, open[t])   /* a little wider than drawn: closed blades overlap, no goo shows between them */;
		float a = angle * open[t];
		VERTEX = m.xyz + m.w * (h + vec3(q.x * cos(a) + q.z * sin(a), q.y, q.z * cos(a) - q.x * sin(a)));
	}
}
void fragment() {
	ALBEDO = to_scene(texture(paint, UV).rgb * gain);
}
