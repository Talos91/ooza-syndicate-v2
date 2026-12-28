shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;
// DYNAMO VAT (trial): dark and deep at the bottom, bright towards the top, a bright ring round the surface, a few big bubbles (Astra's round 7). UV2 = place in the tank, 1 = the wall. Same uniforms as vat_liquid, so Scenery drives it. UV = lowest and highest point of the goo in this tank: every tank fills on its own scale.
// Opaque; the mesh is pushed down to the level (build.py cut it along level planes), so the surface closes the tank at any height.
uniform vec4 liquid_color : source_color = vec4(0.2, 0.9, 1.0, 1.0);
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float level = 1.0;
uniform float y_min = 0.0;
uniform float y_max = 1.0;
uniform float agitation = 0.0;
uniform float lab_boost = 0.0;
uniform float wide = 1.015;              // the goo's radius in a tank (tools/dynamo/build.py)
uniform float least = 0.12;              // an almost empty tank still shows whose it is
varying vec3 lpos;
varying float top;
varying float cap;
varying float tall;
varying float low;                       // the tank's floor
varying vec2 at;
varying vec3 right;                      // the camera's right and up, in the tank's own space
varying vec3 up;
varying float gem;                       // the laser's cut diamond: UV.y = UV.x - 10 - how bright this corner is (tools/family/resize.py)
varying float gun;                       // the goo cannon (tools/dynamo/build.py): 1 = goo in its barrel (UV = 100 + from / to), 2 = a round piece (UV = 200)
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
	float f = mix(least, 1.0, clamp((level - y_min) / max(y_max - y_min, 0.001), 0.0, 1.0));
	tall = UV.y - UV.x;
	low = UV.x;
	at = UV2;
	right = normalize(transpose(mat3(MODELVIEW_MATRIX)) * vec3(1.0, 0.0, 0.0));
	up = normalize(transpose(mat3(MODELVIEW_MATRIX)) * vec3(0.0, 1.0, 0.0));
	gem = -10.0 - tall;
	gun = UV.x > 190.0 ? 2.0 : UV.x > 90.0 ? 1.0 : 0.0;
	bool still = tall < 1.0;                                                        // a crystal or the bowl's goo: always whole
	top = still ? max(UV.x, UV.y) + (tall < -5.0 ? 9.0 : 0.0) : mix(UV.x, UV.y, f) + sin(TIME * 0.9 + UV.y) * (0.008 + 0.04 * agitation) * (1.0 - f * 0.8);
	cap = smoothstep(0.6, 0.9, NORMAL.y);
	if (gun > 0.5) {
		low = UV.x - 100.0;
		top = UV.y - 100.0;
	} else {
		VERTEX.y = min(VERTEX.y, top);
	}
	lpos = VERTEX;
}
float bubble(vec2 q, float r) {                                                       // a ring, brighter below left, with a small glint
	q /= r;
	float l = length(q);
	float px = fwidth(l) + 0.02;
	float disc = 1.0 - smoothstep(1.0 - px, 1.0 + px, l);
	return disc * clamp(0.16 + 0.75 * smoothstep(0.55, 1.0, l) + 0.9 * smoothstep(0.30, 0.12, length(q - vec2(-0.35, 0.38))), 0.0, 1.0);
}
void fragment() {
	vec3 c = pow(liquid_color.rgb, vec3(1.0 / 2.2));                               // display values, like the paint
	float most = max(c.r, max(c.g, c.b));
	vec3 full = most * pow(c / max(most, 0.01), vec3(2.1));                         // the same colour, stronger
	vec3 light = mix(c, vec3(1.0), 0.55);
	vec3 body;
	if (gun > 1.5) {                                                                // a ball of goo: dark rim, bright middle, a glint up left, light welling inside
		vec3 n = normalize(NORMAL);
		float face = clamp(dot(n, VIEW), 0.0, 1.0);
		body = mix(full * 0.42, mix(full, c, 0.6), smoothstep(0.10, 0.85, face));
		body = mix(body, light, 0.30 * (0.5 + 0.5 * sin(TIME * 2.4)) * smoothstep(0.55, 1.0, face));
		body = mix(body, vec3(1.0), 0.85 * smoothstep(0.24, 0.13, length(n.xy - vec2(-0.34, 0.44))));
	} else if (gun > 0.5 && cap < 0.5) {                                             // goo in the barrel: light runs through it to the muzzle
		vec3 n = normalize(NORMAL);
		float face = clamp(dot(n, VIEW), 0.0, 1.0);
		body = mix(full * 0.38, mix(full, c, 0.35) * 0.92, smoothstep(0.05, 0.75, face));
		float run = fract((lpos.y - low) * 0.75 - TIME * 0.65);
		body = mix(body, light, 0.65 * smoothstep(0.45, 0.88, run) * smoothstep(1.0, 0.90, run));
		body = mix(body, light, 0.55 * smoothstep(0.10, 0.05, abs(n.x + 0.42)) * step(0.0, n.y));      // the glass's streak
	} else
	if (tall < -5.0) {                                                              // the laser's cut diamond, as on the family
		float b = clamp(gem, 0.0, 1.0);
		body = b < 0.5 ? mix(c * 0.30, c, b * 2.0) : mix(c, vec3(1.0), (b - 0.5) * 1.7);
	} else
	if (cap > 0.5) {
		float r = length(at);
		float ring = smoothstep(0.86, 0.95, r);
		float wave = smoothstep(0.10, 0.0, abs(length(at - vec2(0.10, 0.12)) - 0.42 - 0.04 * sin(TIME * 0.8))) * 0.35;
		body = mix(mix(full, c, 0.85), light, clamp(max(ring, wave), 0.0, 1.0));
	} else {
		float h = clamp((lpos.y - low) / max(top - low, 0.05), 0.0, 1.0);
		body = mix(full * 0.34, full * 0.50, smoothstep(0.0, 0.5, h));
		body = mix(body, mix(full, c, 0.2) * 0.80, smoothstep(0.35, 1.0, h));
		float round_ = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
		body *= mix(0.78, 1.0, smoothstep(0.05, 0.55, round_));                       // darker towards the outline: it is round
		float d = top - lpos.y;
		body = mix(body, light, 0.9 * smoothstep(0.09, 0.05, d));
		body = mix(body, mix(full, c, 0.5), 0.6 * smoothstep(0.14, 0.04, lpos.y - low));  // light gathers on the floor's edge
		float s = (1.0 + 0.6 * agitation) * TIME;
		vec2 mid = lpos.xz - at * wide;
		float deep = max(top - low, 0.05);
		float front = step(0.0, at.y);
		float b = 0.0;
		for (int i = 0; i < 4; i++) {
			float k = float(i);
			float go = fract(s * (0.035 + 0.012 * k) + k * 0.29 + 0.18);
			float r = (0.27 - 0.058 * k) * sqrt(wide / 1.015);
			vec2 q = vec2((k == 0.0 ? -0.10 : k == 1.0 ? 0.47 : k == 2.0 ? -0.60 : 0.21) * wide / 1.015 + 0.03 * sin(s * 0.7 + k * 2.0), low + go * deep);
			vec3 on = vec3(mid.x + q.x, q.y, mid.y + sqrt(max(wide * wide - q.x * q.x, 0.0)));        // on the front wall; drawn round as the camera sees it
			vec2 seen = vec2(dot(lpos - on, right), dot(lpos - on, up));
			b = max(b, bubble(seen, r) * smoothstep(0.0, 0.12, go) * smoothstep(1.0, 0.86, go));
		}
		body = mix(body, light, 0.75 * b * front);
	}
	ALBEDO = to_scene(body);
}
