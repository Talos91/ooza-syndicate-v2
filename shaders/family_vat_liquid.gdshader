shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;
// MACHINE FAMILY: thick lit goo. Same uniforms as vat_liquid, so Scenery drives it. UV = lowest and highest point of the goo in this tank: every tank fills on its own scale.
// Opaque; the mesh is pushed down to the level (build.py cut it along level planes), so the surface closes the tank at any height.
uniform vec4 liquid_color : source_color = vec4(0.2, 0.9, 1.0, 1.0);
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float level = 1.0;
uniform float y_min = 0.0;
uniform float y_max = 1.0;
uniform float agitation = 0.0;
uniform float lab_boost = 0.0;
uniform float least = 0.12;              // an almost empty tank still shows whose it is
varying vec3 lpos;
varying float top;
varying float cap;
varying float tall;
varying float gem;                       // the laser's cut diamond: UV.y = UV.x - 10 - how bright this corner is (tools/family/resize.py)
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
	float f = mix(least, 1.0, clamp((level - y_min) / max(y_max - y_min, 0.001), 0.0, 1.0));
	tall = UV.y - UV.x;
	gem = -10.0 - tall;
	bool still = tall < 1.0;                                                        // a crystal or the bowl's goo: always whole
	top = still ? max(UV.x, UV.y) + (tall < -5.0 ? 9.0 : 0.0) : mix(UV.x, UV.y, f) + sin(TIME * 0.9 + UV.y) * (0.008 + 0.04 * agitation) * (1.0 - f * 0.8);
	cap = max(smoothstep(0.6, 0.9, NORMAL.y), VERTEX.y > top + 0.002 ? 1.0 : 0.0);
	VERTEX.y = min(VERTEX.y, top);
	lpos = VERTEX;
}
void fragment() {
	vec3 c = pow(liquid_color.rgb, vec3(1.0 / 2.2));                               // display values, like the paint
	vec3 light = mix(c, vec3(1.0), 0.45);
	vec3 deep = c * mix(vec3(0.42), c, 0.35);
	if (tall < -5.0) {                                                              // dark facets, the player's colour, a white-hot core
		float b = clamp(gem, 0.0, 1.0);
		vec3 g3 = b < 0.5 ? mix(c * 0.30, c, b * 2.0) : mix(c, vec3(1.0), (b - 0.5) * 1.7);
		ALBEDO = to_scene(g3);
	} else {
	float d = max(top - lpos.y, 0.0);
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float glow = smoothstep(0.75, 0.25, facing);                                    // the walls shine, the middle is deep
	vec3 body = mix(c, deep, smoothstep(0.3, 3.2, d) * mix(0.85, 0.25, glow));
	body = mix(body, light, 0.30 * glow);
	vec2 g = vec2((lpos.x + lpos.z) * 2.4, lpos.y * 2.4 - TIME * (0.35 + 1.0 * agitation));
	float rnd = fract(sin(dot(floor(g), vec2(12.9898, 78.233))) * 43758.5453);
	float bub = rnd > 0.78 ? smoothstep(0.30, 0.12, length(fract(g) - 0.5)) * smoothstep(0.1, 0.4, d) : 0.0;
	body = mix(body, light, max(0.40 * bub, 0.8 * smoothstep(0.12, 0.04, d)));
	ALBEDO = to_scene(mix(body, mix(c, light, 0.45), step(0.5, cap)));
	}
}
