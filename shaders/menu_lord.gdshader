shader_type canvas_item;
// MENU ROOMS: the overlord breathes. On the sofa (feed 0) his cut rises and sinks from its lower edge; on his screen (feed 1) the picture does,
// with a slow bright band and fine lines.
uniform float rise = 0.0;                         // px
uniform float feed = 0.0;
uniform float speed = 1.0;

void vertex() {
	VERTEX.y -= (1.0 - UV.y) * rise * (0.5 + 0.5 * sin(TIME * 1.4 * speed)) * (1.0 - feed);
}

void fragment() {
	if (feed > 0.5) {
		float a = COLOR.a;                                 // (one mood fades in over the other)
		vec2 uv = UV;
		uv.y = 1.0 - (1.0 - uv.y) * (1.0 + 0.012 * sin(TIME * 1.3 * speed) - 0.012);
		vec3 c = texture(TEXTURE, clamp(uv, vec2(0.002), vec2(0.998))).rgb;
		float band = fract(UV.y * 0.7 - TIME * 0.09 * speed);
		c += vec3(0.035, 0.05, 0.05) * smoothstep(0.06, 0.0, abs(band - 0.5));
		COLOR = vec4(c * (1.10 - 0.08 * step(0.5, fract(UV.y * 55.0))), 1.0);
		vec2 e = pow(abs(UV * 2.0 - 1.0), vec2(6.0));      // the frame's round corners: nothing sticks out behind them
		COLOR.a = a * smoothstep(1.03, 0.97, e.x + e.y);
	}
}
