shader_type spatial;
render_mode unshaded, cull_back;
// RELAYS IN THE DYNAMO STYLE: the painted sheet (light IN the paint, as dynamo_body) and the rotor clamps' claws (UV2.x = 1 left / 2 right) that turn outwards round their pin.
uniform sampler2D paint : filter_linear_mipmap;
uniform vec4 tone = vec4(0.1, 0.45, 0.0, 0.29);
uniform float open = 0.0;                                 // 0 shut .. 1 wide
uniform vec2 pin = vec2(2.93, -0.12);                     // z, y
varying vec3 nrm;
vec3 to_scene(vec3 c) { c = clamp(c, 0.0, 1.0); vec3 q = c * c; return tone.x + tone.y * c + tone.z * q + tone.w * q * q * q; }
void vertex() {
	nrm = NORMAL;
	float side = UV2.x > 1.5 ? 1.0 : (UV2.x > 0.5 ? -1.0 : 0.0);
	if (side != 0.0) {
		float a = side * open * 1.05;
		vec2 q = VERTEX.zy - vec2(side * pin.x, pin.y);
		VERTEX.zy = vec2(side * pin.x, pin.y) + vec2(q.x * cos(a) + q.y * sin(a), q.y * cos(a) - q.x * sin(a));
	}
}
void fragment() {
	vec3 c = texture(paint, UV).rgb;
	float bronze = smoothstep(0.50, 0.62, (c.r - c.b) / max(c.r, 0.05)) * smoothstep(0.22, 0.50, c.r);
	float a = max(dot(normalize(nrm), vec3(-0.288, 0.835, 0.470)), 0.0);
	c = mix(c, c * vec3(0.74, 0.68, 0.62), bronze);                                  // as deep as the vats' wings: these parts lie flat and open to the light
	c = mix(c, vec3(0.99, 0.76, 0.36), bronze * 0.26 * pow(a, 9.0));
	c = mix(c, vec3(1.0, 0.94, 0.72), bronze * smoothstep(0.97, 0.999, a) * 0.45);
	ALBEDO = to_scene(c);
}
