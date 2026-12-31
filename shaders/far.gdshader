shader_type spatial;
#include "common.gdshaderinc"
// Distant blocks with a simple window grid.
uniform vec3 wall : source_color = vec3(0.5);
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	vec2 uv = abs(wn.x) > 0.5 ? wp.zy : wp.xy;
	vec2 g = uv / vec2(2.6, 3.4);
	vec2 f = fract(g);
	float fw = clamp(fwidth(g.x) * 1.5, 0.0, 1.0);
	float win = step(0.25, f.x) * step(f.x, 0.75) * step(0.25, f.y) * step(f.y, 0.8) * step(abs(wn.y), 0.5);
	win = mix(win, 0.28, fw);
	float r = h21(floor(g));
	ALBEDO = mix(wall * (0.8 + 0.3 * vnoise(uv * 0.1)), vec3(0.05, 0.065, 0.08), win);
	ROUGHNESS = mix(0.8, 0.15, win);
	EMISSION = vec3(1.0, 0.72, 0.42) * win * mix(step(0.62, r), 0.3, fw) * night * 0.9;
}
