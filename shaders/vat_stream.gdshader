shader_type canvas_item;
// The goo pouring into the ARMIES window (VatWindow): UV.x = across the stream (0 = its free edge), UV.y = along its fall.
// TEXTURE = the stream's own colours without its lights (vat-flow-<army>); streaks = its painted lights, seamless, moved along the fall.
uniform sampler2D streaks : repeat_enable, filter_linear;
uniform float speed = 0.36;           // falls per second; 0 = still
uniform float sway = 1.6;             // px, the free edge breathes

void vertex() {
	float t = TIME * speed;
	VERTEX.x += sway * (1.0 - UV.x) * smoothstep(0.12, 0.5, UV.y) * (sin(t * 9.0 - UV.y * 11.0) + 0.6 * sin(t * 15.0 - UV.y * 19.0)) * step(0.001, speed);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float t = TIME * speed;
	float w = 0.02 * sin(UV.y * 9.0 - t * 7.0);
	float a = texture(streaks, vec2(clamp(UV.x + w, 0.01, 0.99), UV.y * 1.3333 - t)).r;
	float b = texture(streaks, vec2(clamp(1.0 - UV.x - w, 0.01, 0.99), UV.y * 1.3333 - t * 1.37 + 0.41)).r;
	float l = (a * 0.68 + b * 0.32) * 2.55;               // 1 = no light of its own
	vec3 rgb = c.rgb * mix(1.0, l, 0.95);
	rgb += vec3(0.75) * smoothstep(1.35, 2.1, l);         // the brightest go white, as painted
	float e = clamp(UV.x / max(fwidth(UV.x) * 1.6, 0.0001), 0.0, 1.0);      // the free edge: soft over a pixel and a half at any size
	COLOR = vec4(min(rgb, vec3(1.0)), texture(TEXTURE, vec2(0.5, UV.y)).a * e);
}
