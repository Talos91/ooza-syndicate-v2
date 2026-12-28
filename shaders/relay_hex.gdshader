shader_type spatial;
render_mode unshaded, cull_back;
// A SWITCH'S BRIDGE GOING TO PIECES (or being built): one draw for all its hexagons. INSTANCE_CUSTOM = place along the bridge from the relay 0..1, chance, chance 2.
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float share = 0.0;                                // how much of the move is done 0..1
uniform float coming = 0.0;                               // 0 = it goes, 1 = it is built
uniform vec3 glow = vec3(1.0, 0.72, 0.10);
varying float hot;
varying float white;
varying vec3 at;
varying vec3 nrm;
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
	const float W = 0.30;                                 // the wave's width
	float g = clamp((share * (1.0 + W + 0.08) - INSTANCE_CUSTOM.x - 0.08 * INSTANCE_CUSTOM.y) / W, 0.0, 1.0);
	g = mix(g, 1.0 - g, coming);                           // 0 = in its place, 1 = gone
	at = VERTEX;
	nrm = NORMAL;
	float ahead = share * (1.0 + W + 0.08) - INSTANCE_CUSTOM.x - 0.08 * INSTANCE_CUSTOM.y;     // > 0: the wave is here
	hot = max(smoothstep(-0.10, 0.02, ahead) * 0.8, step(0.0, ahead)) * step(0.001, share) * (1.0 - step(W, ahead) * coming);
	white = smoothstep(-0.05, 0.03, ahead) * (1.0 - smoothstep(0.10, 0.26, ahead)) * step(0.001, share);
	float k = 1.0 - smoothstep(0.35, 1.0, g);
	float a = (INSTANCE_CUSTOM.y - 0.5) * 5.0 * g * g;
	float b = (INSTANCE_CUSTOM.z - 0.5) * 4.0 * g * g;
	vec3 p = VERTEX * k;
	p.yz = vec2(p.y * cos(a) - p.z * sin(a), p.y * sin(a) + p.z * cos(a));
	p.xy = vec2(p.x * cos(b) - p.y * sin(b), p.x * sin(b) + p.y * cos(b));
	p.y += 0.55 * smoothstep(0.0, 0.3, g) - 3.4 * g * g;
	VERTEX = p;
}
void fragment() {
	float r = length(at.xz) / 0.62;
	float rim = smoothstep(0.74, 0.86, r);
	float up = step(0.5, nrm.y);
	vec3 c = mix(vec3(0.075, 0.085, 0.105), mix(vec3(0.20, 0.225, 0.265), vec3(0.34, 0.38, 0.44), rim), up);
	c = mix(c, glow, hot * mix(0.75, max(rim, 0.70), up));
	c = mix(c, vec3(1.0, 0.97, 0.80), white * mix(0.5, 0.85, up));
	ALBEDO = to_scene(c) * (1.0 + 0.6 * white);
}
