shader_type spatial;
render_mode unshaded, cull_back;
// DYNAMO VAT (trial): family_body plus a pair of wings on every tank (UV2 = tank + 1, 6 left / 7 right) that lean out as its iris opens, and the dial's needle (UV2.x = 9). The light is IN the paint.
uniform sampler2D paint : filter_linear_mipmap;          // display values on purpose (no source_color)
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);          // cancels the scene's screen curve (ArenaA.tone)
uniform float gain = 1.0;
uniform vec4 mouths[5];                                   // xyz, inner diameter
uniform vec3 hinge[6];                                    // of an iris 1 m wide
uniform float open[5];                                    // 0 closed .. 1 open
uniform float angle = 1.3963;
uniform float shrink = 0.16;
uniform vec3 wing = vec3(0.99, 0.16, 0.14);               // hinge from the tank's middle, its height, radians out
uniform vec3 dial = vec3(0.0, 5.1, 0.86);                 // the needle's pin; the dial looks up at 45 degrees
uniform float fill = 0.5;                                 // how full the vat is: -120 .. +120 degrees
uniform float shine = 0.0;                                // POLISHED METAL (Daniele 2026-12-26): a fixed highlight on the warm paint only, no light and no reflection; 0 = the paint alone
uniform vec4 rings[5];                                    // xyz, inner diameter: the big rings, brushed round (two glints across from each other)
uniform float turning = 0.0;                              // the juicer's fan: 1 = lit live, as it turns under a light that stands still
uniform vec4 glow : source_color = vec4(0.0);             // the goo's light on the fan from below
varying float deep_y;
varying float deep;                                       // 0 at the blades' front edge .. 1 at the back
varying vec3 nrm;
uniform float low_edge = 0.0;                             // the fan's middle in its node's own height
varying vec3 rim;                                         // from the ring's middle outwards; z = 1 on a ring's top
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
	nrm = turning > 0.5 ? normalize(mat3(MODEL_MATRIX) * NORMAL) : NORMAL;
	deep_y = VERTEX.y - low_edge;
	deep = smoothstep(0.26, -0.20, VERTEX.y - low_edge);
	rim = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		vec2 d = VERTEX.xz - rings[i].xz;
		if (rings[i].w > 1.01 && abs(VERTEX.y - rings[i].y) < 0.45 && length(d) < rings[i].w * 0.72) { rim = vec3(d / rings[i].w, 1.0); }
	}
	int t = int(UV2.x + 0.5) - 1;
	int part = int(UV2.y + 0.5);
	if (t == 8) {
		vec3 up = vec3(0.0, 0.70711, -0.70711);
		vec3 q = VERTEX - dial;
		float a = mix(-2.0944, 2.0944, clamp(fill, 0.0, 1.0));
		float x = q.x;
		float y = dot(q, up);
		VERTEX += vec3(1.0, 0.0, 0.0) * (x * cos(a) + y * sin(a) - x) + up * (y * cos(a) - x * sin(a) - y);
	} else if (t >= 0 && t < 5 && part > 5) {
		float side = part == 6 ? -1.0 : 1.0;
		vec2 h = vec2(mouths[t].x + side * wing.x, wing.y);
		float a = -side * wing.z * open[t];
		vec2 q = VERTEX.xy - h;
		VERTEX.xy = h + vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
	} else if (t >= 0 && t < 5) {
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
	float bronze = smoothstep(0.50, 0.62, (c.r - c.b) / max(c.r, 0.05));             // (the cream dial and the pale crown stay as painted)
	float hot = mix(smoothstep(0.955, 0.998, a), smoothstep(0.93, 0.998, g), flat_ring);
	c = mix(c, vec3(0.99, 0.76, 0.36), bronze * metal * 0.62 * soft * mix(1.0, 0.75, flat_ring));      // shine: Astra's light edge colour, then a small hot spot
	c = mix(c, vec3(1.0, 0.94, 0.72), bronze * metal * hot * 0.85);
	if (turning > 0.5) {
		float worn = step(15.0, UV2.y);
		c = mix(c, vec3(0.62, 0.33, 0.11) * clamp(0.55 + 1.2 * c.g, 0.6, 1.3), worn);
		float cold = 1.0 - worn;
		float pale = smoothstep(0.02, 0.06, c.r - c.b) * smoothstep(0.40, 0.50, c.b);                                       // the spinner's spiral stays light all round
		c *= mix(0.40 + 0.85 * pow(max(dot(n, normalize(vec3(-0.62, 0.60, 0.50))), 0.0), 1.5), 0.95, pale);
		c *= mix(mix(1.35, 0.28, deep), 1.0, max(max(pale, worn), step(0.27, deep_y)));              // bright along the front edge, dark where the next blade lies over it; not on the cone
		c += vec3(0.62, 0.70, 0.80) * 0.17 * cold * (1.0 - pale) * pow(max(dot(n, normalize(vec3(-0.52, 0.72, 0.46))), 0.0), 16.0);
		c += vec3(0.95, 0.70, 0.36) * 0.45 * worn * pow(max(dot(n, normalize(vec3(-0.52, 0.72, 0.46))), 0.0), 10.0);
		c = mix(c, pow(glow.rgb, vec3(1.0 / 2.2)), glow.a * deep * cold * (1.0 - pale) * 0.50);
	}
	ALBEDO = to_scene(c);
}
