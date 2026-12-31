shader_type spatial;
// Rider clothes: weave, folds and a tint chosen in the wardrobe.
uniform vec3 tint : source_color = vec3(0.2);
uniform vec3 accent : source_color = vec3(0.8);
uniform float weave = 260.0;
uniform float rough = 0.85;
uniform int print_kind = 0;      // 1 chest band, 2 split colour
uniform float slim = 0.0;        // tightens wide trousers around the thigh
varying vec3 lp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { lp = VERTEX; VERTEX -= NORMAL * slim * smoothstep(0.30, 0.55, lp.y) * smoothstep(1.0, 0.85, lp.y); }
void fragment() {
	vec2 q = vec2(lp.x + lp.z, lp.y);
	float w = 0.5 + 0.5 * sin(q.x * weave) * sin(q.y * weave);
	float f = n2(q * vec2(14.0, 9.0)) * 0.6 + n2(q * 41.0) * 0.4;
	vec3 c = tint;
	if (print_kind == 1) c = mix(c, accent, smoothstep(0.002, 0.0, abs(lp.y - 1.30) - 0.035));
	if (print_kind == 2) c = mix(c, accent, step(lp.y, 1.22));
	ALBEDO = c * (0.80 + 0.12 * w * smoothstep(3.0, 1.0, -VERTEX.z * 0.4) + 0.22 * (f - 0.5) + 0.08);
	ROUGHNESS = rough;
	SPECULAR = 0.25;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
