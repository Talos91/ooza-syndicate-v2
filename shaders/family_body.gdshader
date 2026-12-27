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
uniform float shine = 0.0;                                // POLISHED METAL (Daniele 2026-12-26): a fixed highlight on the warm paint only, no light and no reflection; 0 = the paint alone
uniform vec4 rings[5];                                    // xyz, inner diameter: the big rings, brushed round (two glints across from each other)
varying vec3 nrm;
varying vec3 rim;                                         // from the ring's middle outwards; z = 1 on a ring's top
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
	nrm = NORMAL;
	rim = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		vec2 d = VERTEX.xz - rings[i].xz;
		if (rings[i].w > 1.01 && abs(VERTEX.y - rings[i].y) < 0.45 && length(d) < rings[i].w * 0.72) { rim = vec3(d / rings[i].w, 1.0); }
	}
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
	vec3 c = texture(paint, UV).rgb * gain;
	float metal = shine * smoothstep(0.05, 0.20, (c.r - c.b) / max(c.r, 0.05)) * smoothstep(0.22, 0.50, c.r);
	vec3 n = normalize(nrm);
	float a = max(dot(n, vec3(-0.288, 0.835, 0.470)), 0.0);                         // half way between the light (front left, high) and the camera
	float g = abs(dot(normalize(rim.xy + vec2(0.0001)), vec2(-0.64, -0.77)));
	float flat_ring = rim.z * smoothstep(0.45, 0.8, n.y);
	float soft = mix(pow(a, 7.0), pow(g, 5.0), flat_ring);
	float hot = mix(smoothstep(0.90, 0.985, a), smoothstep(0.90, 0.985, g), flat_ring);
	c *= 1.0 + metal * (0.34 * soft - 0.04);
	c += metal * hot * vec3(0.24, 0.29, 0.31);
	ALBEDO = to_scene(c);
}
