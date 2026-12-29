shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// LAST STAND lift-off (DepartFx.flame): the thrust under a climbing platform, on a card that turns to the camera round its own height.
// White-hot core, the seat's neon round it, soft edges, tongues running down it. UV.y 0 = at the platform .. 1 = the tip.
uniform vec4 col : source_color = vec4(1.0);
uniform float calm = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 to_cam = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec2 d = normalize(to_cam.xz);
	VERTEX = vec3(d.y * VERTEX.x, VERTEX.y, -d.x * VERTEX.x);
}

void fragment() {
	float y = UV.y;
	float t = TIME * (1.0 - calm);
	float n = noise(vec2(UV.x * 5.0, y * 5.0 - t * 9.0)) * 0.65 + noise(vec2(UV.x * 11.0, y * 11.0 - t * 15.0)) * 0.35;
	float x = abs(UV.x - 0.5) * 2.0;
	float w = mix(0.62, 0.16, pow(y, 0.8)) * (0.80 + 0.40 * n);
	float body = exp(-pow(x / w, 2.0) * 1.8) * smoothstep(1.0, 0.25, y + (n - 0.5) * 0.45) * (1.0 - smoothstep(0.75, 1.0, x));
	float core = exp(-pow(x / (w * 0.42), 2.0) * 1.8) * smoothstep(0.75, 0.0, y + (n - 0.5) * 0.3);
	ALBEDO = col.rgb * body * 0.85 + vec3(1.0, 0.92, 0.80) * core * 1.1;
}
