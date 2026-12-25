shader_type canvas_item;
// LIVING UNIT PORTRAITS (scripts/unit_face.gd): one atlas, one draw call per portrait. The left half of the atlas is goo and gear (hue moved
// to the player's colour; grey metal has no hue to move), the right half (eyes, glow, sweat) is never tinted. Clipped to the frame's window.
uniform vec4 win = vec4(0.0, 0.0, 1.0, 1.0);      // the window: centre, half size (local px)
uniform float rad = 4.0;
uniform float tint = 0.0;
uniform float split = 0.5;                        // where the untinted strip starts
uniform float hue_from = 0.0;                     // the painted goo's hue
uniform float hue_to = 0.0;
uniform float sat = 1.0;
uniform float lift = 1.0;                         // power on the brightness: BLOOM's green is painted dark, green hides it, red does not
varying vec2 at;

void vertex() {
	at = VERTEX;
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
	vec4 c = COLOR;
	if (tint > 0.5 && UV.x < split) {
		vec3 h = rgb2hsv(c.rgb);
		float d = fract(h.x - hue_from + 0.5) - 0.5;
		h.x = fract(hue_to + clamp(d, -0.09, 0.09) * 0.55 + 1.0);
		h.z = mix(h.z, pow(h.z, lift), smoothstep(0.25, 0.6, h.y));     // goo only, not the grey gear
		h.y = min(h.y * sat, 0.97);
		c.rgb = hsv2rgb(h);
	}
	vec2 q = abs(at - win.xy) - win.zw + rad;
	float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - rad;
	c.a *= clamp(0.5 - sd, 0.0, 1.0);
	COLOR = c;
}
