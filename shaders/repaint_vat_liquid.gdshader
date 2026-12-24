shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;
// REPAINT TEST (debug only, --repaint): thick, calm goo for the smoky tank (repaint_glass). Same uniforms as vat_liquid, so Scenery drives it.
// vat_liquid overexposes to one flat colour under clear glass; under smoke its quick bubbles and its hard moving edge showed as flicker.
// Opaque, and the mesh itself is pushed down to `level`: a closed disc on top, smooth edges, nothing cut per pixel.
uniform vec4 liquid_color : source_color = vec4(0.2, 0.9, 1.0, 1.0);
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float level = 2.0;
uniform float y_min = 0.9;
uniform float y_max = 4.0;
uniform float agitation = 0.0;
uniform float lab_boost = 0.0;
uniform vec3 ball = vec3(0.0);           // LOW STRUCTURES: T4's ball (radius, lowest, highest point), it hangs above the tanks: it fills on its own scale, never quite empty
varying vec3 lpos;
varying float lvl;
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
varying float cap;
void vertex() {
	cap = smoothstep(0.6, 0.9, NORMAL.y);
	lvl = level;
	bool in_ball = ball.x > 0.0 && length(VERTEX.xz) < ball.x + 0.05;
	if (in_ball) {
		lvl = mix(ball.y, ball.z, mix(0.3, 1.0, clamp((level - y_min) / (y_max - y_min), 0.0, 1.0)));
	}
	float top = lvl + sin(TIME * 0.9) * (0.008 + 0.04 * agitation);
	if (in_ball && VERTEX.y > top) {                      // the surface is as wide as the ball is there
		float h = (top - (ball.y + ball.z) * 0.5) / ((ball.z - ball.y) * 0.5);
		VERTEX.xz *= min(1.0, ball.x * sqrt(max(1.0 - h * h, 0.0)) / max(length(VERTEX.xz), 0.001));
	}
	VERTEX.y = min(VERTEX.y, max(top, y_min + 0.05));
	lpos = VERTEX;
}
void fragment() {
	vec3 c = pow(liquid_color.rgb, vec3(1.0 / 2.2));                               // display values, like the paint
	vec3 light = mix(c, vec3(1.0), 0.45);
	float d = max(lvl - lpos.y, 0.0);
	vec3 body = mix(c, c * 0.70, smoothstep(0.3, 2.2, d));                          // deeper = darker
	vec2 g = vec2((lpos.x + lpos.z) * 2.4, lpos.y * 2.4 - TIME * (0.35 + 1.0 * agitation));      // few, large, slow bubbles
	float rnd = fract(sin(dot(floor(g), vec2(12.9898, 78.233))) * 43758.5453);
	float bub = rnd > 0.78 ? smoothstep(0.30, 0.12, length(fract(g) - 0.5)) * smoothstep(0.1, 0.4, d) : 0.0;
	body = mix(body, light, max(0.45 * bub, 0.8 * smoothstep(0.12, 0.04, d)));      // light line where goo meets glass
	ALBEDO = to_scene(mix(body, mix(c, light, 0.55), step(0.5, cap)));              // the surface: one lighter disc
}
