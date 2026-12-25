shader_type canvas_item;
// VERSUS ROOM units (scripts/versus_room.gd): the painted goo moves to the player's colour exactly as in unit_face.gdshader, except where
// `keep` is white (eyes, glass, gear, crest). The head rises and sinks with the breath, the feet stay.
uniform sampler2D keep : filter_linear_mipmap, repeat_disable;
uniform float tint = 0.0;
uniform float hue_from = 0.0;
uniform float hue_to = 0.0;
uniform float sat = 1.0;
uniform float lift = 1.0;
uniform float phase = 0.0;
uniform float rise = 0.0;

void vertex() {
	VERTEX.y -= (1.0 - UV.y) * rise * sin(TIME * 2.1 + phase);
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-6)), d / (q.x + 1.0e-6), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	if (tint > 0.5) {
		vec3 h = rgb2hsv(COLOR.rgb);
		float d = fract(h.x - hue_from + 0.5) - 0.5;
		h.x = fract(hue_to + clamp(d, -0.09, 0.09) * 0.55 + 1.0);
		h.z = mix(h.z, pow(h.z, lift), smoothstep(0.25, 0.6, h.y));
		h.y = min(h.y * sat, 0.97);
		COLOR.rgb = mix(hsv2rgb(h), COLOR.rgb, texture(keep, UV).r);
	}
}
