global uniform float wetness;
global uniform float rain;
global uniform float night;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 h22(vec2 p) { float n = h21(p); return vec2(n, h21(p + n + 7.1)); }
float vnoise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
// 1 where rain can fall. The undercroft and the bridge arch stay dry.
float open_sky(vec3 p) {
	vec3 a = smoothstep(vec3(9.0, -9.0, 6.6), vec3(11.5, -8.0, 9.8), p) * (1.0 - smoothstep(vec3(101.0, 3.6, 39.5), vec3(103.0, 3.7, 40.5), p));
	vec3 b = smoothstep(vec3(-210.0, -9.0, -21.5), vec3(-208.0, -8.0, -18.5), p) * (1.0 - smoothstep(vec3(-192.0, 5.6, 2.5), vec3(-190.0, 5.7, 5.0), p));
	return (1.0 - a.x * a.y * a.z) * (1.0 - b.x * b.y * b.z);
}
// Expanding rings from rain drops. Returns a tilt of the surface normal.
vec2 ripples(vec2 p, float t) {
	vec2 o = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (k == 0 ? 5.0 : 7.3) + float(k) * 3.7;
		vec2 c = floor(q);
		vec2 r = h22(c);
		float ph = fract(t * 1.3 + r.x * 7.0);
		vec2 d = fract(q) - 0.5 - (r - 0.5) * 0.4;
		float l = length(d);
		float w = sin((l - ph * 0.45) * 60.0) * smoothstep(0.09, 0.0, abs(l - ph * 0.45)) * (1.0 - ph);
		o += d / max(l, 0.02) * w * step(l, 0.45);
	}
	return o;
}
