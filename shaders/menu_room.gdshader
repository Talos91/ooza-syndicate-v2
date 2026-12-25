shader_type canvas_item;
// MENU ROOMS (scripts/menu_room.gd): the painted room. fx.r = goo: the picture drifts slowly there (two copies half a cycle apart, faded into
// each other, so it never jumps). fx.g = lights that breathe. `haze`: fx.r is a soft green mist instead (the pages). dim / sat: DEFEAT.
uniform sampler2D fx : filter_linear, repeat_disable;
uniform float speed = 1.0;                        // 0 = reduced motion
uniform float far = 0.3;                          // where the goo begins (UV.y): it flows faster nearer to you
uniform float calm = 1.0;                         // the goo's lines near the bottom, behind the keys
uniform float haze = 0.0;
uniform float dim = 1.0;
uniform float sat = 1.0;

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	vec2 m = texture(fx, UV).rg;
	float t = TIME * speed;
	if (haze > 0.0) {
		c += vec3(0.16, 0.42, 0.06) * m.r * haze * (0.5 + 0.5 * sin(t * 0.8 + UV.x * 5.0));
	} else if (m.r > 0.01) {
		float d = clamp((UV.y - far) / (1.0 - far), 0.0, 1.0);
		vec2 dir = vec2(sin(UV.y * 26.0 + UV.x * 7.0) * 0.7, 0.30 + 0.5 * d) * (0.005 + 0.020 * d) * m.r;
		float p = fract(t / 9.0);
		float q = fract(p + 0.5);
		c = mix(texture(TEXTURE, UV - dir * (p - 0.5)).rgb, texture(TEXTURE, UV - dir * (q - 0.5)).rgb, abs(p - 0.5) * 2.0);
		c *= 1.0 + 0.16 * m.r * sin(UV.y * 40.0 - t * 1.1 + sin(UV.x * 9.0 + t * 0.23) * 2.0);
		c *= mix(1.0, calm, m.r * smoothstep(0.05, 0.6, d));
	}
	c *= 1.0 + 0.38 * m.g * sin(t * 1.7 + UV.x * 14.0);
	c = mix(vec3(dot(c, vec3(0.333))), c, sat) * dim;
	COLOR = vec4(c, 1.0);
}
