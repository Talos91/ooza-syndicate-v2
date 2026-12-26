shader_type spatial;
// UNITS IN / OUT: a six-bladed iris drawn on a flat disc (the stand-in until the shared Iris.glb is in): `open` 0 = shut, 1 = wide.
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float open = 0.0;
uniform vec3 blade : source_color = vec3(0.17, 0.18, 0.20);
uniform vec3 edge : source_color = vec3(0.42, 0.45, 0.48);
uniform vec3 glow : source_color = vec3(0.5, 0.8, 0.2);
varying vec2 p;

void vertex() {
	p = VERTEX.xz;
}

void fragment() {
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	// the hole is a hexagon that turns as it widens; each blade's edge is one of its sides, drawn on past the corner (the spiral)
	float turn = open * 1.05;
	float a = atan(p.y, p.x) - turn;
	float s = 1.0471976;
	float hole = open * 0.88;
	float k = floor(a / s + 0.5);
	float d = r * cos(a - k * s);
	if (d < hole) {
		float deep = clamp(1.0 - r / max(hole, 0.01), 0.0, 1.0);
		ALBEDO = mix(glow * 0.85, vec3(0.015, 0.02, 0.02), smoothstep(0.0, 0.55, deep));
	} else {
		float t = r * sin(a - k * s);
		float line = smoothstep(0.05, 0.0, abs(t - (d - hole) * 0.577 - hole * 0.577));
		float lip = smoothstep(0.07, 0.0, d - hole);
		vec3 c = blade * (0.8 + 0.4 * fract(k * 0.37 + 0.2));
		ALBEDO = mix(c, edge, max(line * 0.8, lip * 0.7));
	}
	if (r > 0.92) {
		ALBEDO = edge * 0.7;
	}
}
