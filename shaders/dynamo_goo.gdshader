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
uniform float foot = 0.0;                // the laser's pool: its tower's radius in goo radii (0 = no tower: calm goo)
uniform float charge = 1.0;              // the laser: 0 empty .. 1 ready, from the match's own recharge time (Family.laser)
uniform float flash = 0.0;               // the laser fires: its crystal burns white
varying float tag;                       // which light between the laser's coils (UV.x = 300 + n); 100 = its crystal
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
	tag = UV.x - 300.0;
	gun = UV.x > 390.0 ? 4.0 : UV.x > 290.0 ? 3.0 : UV.x > 190.0 ? 2.0 : UV.x > 90.0 ? 1.0 : 0.0;
	bool still = tall < 1.0;                                                        // a crystal or the bowl's goo: always whole
	top = still ? max(UV.x, UV.y) + (tall < -5.0 ? 9.0 : 0.0) : mix(UV.x, UV.y, f) + sin(TIME * 0.9 + UV.y) * (0.008 + 0.04 * agitation) * (1.0 - f * 0.8);
	cap = smoothstep(0.6, 0.9, NORMAL.y);
	if (gun > 0.5) {
		low = UV.x - 100.0;
		top = UV.y - 100.0;
	} else {
		VERTEX.y = min(VERTEX.y, top);
	}
	if (gun > 3.5) {
		VERTEX.y += 0.05 * sin(TIME * 1.7);                                          // the crystal floats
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
	if (gun > 3.5) {                                                                // the laser's crystal: cut faces, a bright core
		float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
		float side = 0.5 + 0.5 * normalize(NORMAL).x;
		float on = clamp(0.30 * charge + 0.70 * smoothstep(0.96, 1.0, charge) + flash, 0.0, 1.0);
		body = mix(full * 0.30, mix(full, c, 0.7), clamp(0.15 + 0.55 * face - 0.35 * side + 0.45 * on, 0.0, 1.0));
		body = mix(body, light, (0.25 + 0.60 * on) * smoothstep(0.30, 0.95, face));
		body = mix(body, vec3(1.0), clamp(0.65 * on * smoothstep(0.55, 1.0, face) + flash * 0.9, 0.0, 1.0));
	} else if (gun > 2.5) {                                                          // the light between the coils: fills from the lowest up, all of it alive when ready
		float lit = smoothstep(tag * 0.25, tag * 0.25 + 0.18, charge);
		float ready = smoothstep(0.96, 1.0, charge);
		float face = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
		float beat = 0.5 + 0.5 * sin(TIME * 5.0 - tag * 1.3);
		vec3 hot = mix(c, vec3(1.0), 0.16 + ready * (0.06 + 0.26 * beat) + 0.40 * lit * (1.0 - smoothstep(tag * 0.25 + 0.18, tag * 0.25 + 0.40, charge)));      // (the newest one burns brightest)
		body = mix(full * 0.13, hot, lit) * mix(0.72, 1.0, smoothstep(0.1, 0.7, face));
	} else if (gun > 1.5) {                                                                // a ball of goo: dark rim, bright middle, a glint up left, light welling inside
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
		if (foot > 0.0) {                                                            // the laser's pool: the goo is drawn to the tower in slow swirls
			float a = atan(at.y, at.x);
			float turn = sin(a * 3.0 + r * 15.0 + TIME * 0.75 + 0.7 * sin(a * 2.0 - TIME * 0.25));
			body = mix(full, c, 0.62) * 0.90;
			body = mix(body, full * 0.55, 0.55 * smoothstep(0.15, 0.95, -turn));
			body = mix(body, light, 0.55 * smoothstep(0.62, 0.97, turn));
			float b = 0.0;
			for (int i = 0; i < 7; i++) {
				float k = float(i);
				float go = fract(TIME * (0.045 + 0.008 * k) + k * 0.37);
				float rr = mix(0.92, foot + 0.09, go);
				float aa = k * 2.4 + 0.3 + go * 1.1;
				vec2 q = (at - rr * vec2(cos(aa), sin(aa))) * wide;
				b = max(b, bubble(vec2(q.x, -q.y), 0.17 - 0.014 * k) * smoothstep(0.0, 0.10, go) * smoothstep(1.0, 0.90, go));
			}
			body = mix(body, light, 0.85 * b);
			float metal = max(smoothstep(0.90, 0.985, r), smoothstep(foot + 0.075, foot + 0.012, r));      // dark where it meets the rim and the foot
			body = mix(body, full * 0.26, 0.92 * metal);
		}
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
