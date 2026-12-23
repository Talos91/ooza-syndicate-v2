shader_type spatial;
render_mode unshaded, cull_disabled;
// PAINTED-MODEL TRIAL C for units (2026-12-23, debug only: --painted=C). One camera-facing quad per unit showing one of N
// painted directions (rendered at the play pitch), picked from the angle between the unit's heading and the camera. Colour
// strip + neon mask strip (R); the body is hue-shifted to the seat colour like creature.gdshader, the neon takes tint_color.

uniform sampler2D sprites : source_color, filter_linear_mipmap;
uniform sampler2D sprites_mask : filter_linear_mipmap;
uniform float frames = 8.0;
uniform float half_size = 1.065;           // half the sprite frame, in model units (build_candidates: bounding radius x 1.12)
uniform float centre_h = 0.95;             // the frame centre's height above the feet, model units
uniform float hue_shift = 0.0;
uniform vec3 accent : source_color = vec3(1.0);
uniform float rim_gain = 0.8;
uniform float self_glow = 0.0;
uniform vec3 tint_color : source_color = vec3(1.0);
uniform float tint_mix = 0.9;
uniform float tint_glow = 1.0;             // > 0 marks a v4 unit for Mats.is_v4
uniform float albedo_gain = 1.0;
varying float frame;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void vertex() {
	vec3 fwd = MODEL_MATRIX[2].xyz;
	vec3 to_cam = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec2 f = normalize(fwd.xz);
	vec2 c = normalize(to_cam.xz);
	float th = atan(c.y * f.x - c.x * f.y, dot(c, f));        // f = Ry(th) c
	frame = mod(round(th / (6.2831853 / frames)) + frames, frames);
	float sc = length(MODEL_MATRIX[1].xyz);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 centre = MODEL_MATRIX[3].xyz + vec3(0.0, centre_h * sc, 0.0);
	vec3 w = centre + (right * VERTEX.x + up * VERTEX.y) * half_size * sc;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}

void fragment() {
	vec2 uv = vec2((floor(frame + 0.5) + UV.x) / frames, UV.y);
	vec4 ink = texture(sprites, uv);
	if (ink.a < 0.5) {
		discard;
	}
	float tm = texture(sprites_mask, uv).r;
	vec3 hsv = rgb2hsv(ink.rgb);                // Blender writes straight (not premultiplied) alpha
	hsv.x = fract(hsv.x + hue_shift);
	vec3 col = hsv2rgb(hsv) * albedo_gain;
	col = mix(col, tint_color * 1.15, tm * tint_mix);
	ALBEDO = col;
}
