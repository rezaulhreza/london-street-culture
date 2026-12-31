shader_type spatial;
#include "common.gdshaderinc"
// Painted metal, timber and other plain finishes with light wear.
uniform vec3 tint : source_color = vec3(1.0);
uniform float rough = 0.5;
uniform float metal = 0.0;
uniform float grime = 0.25;
uniform float emit = 0.0;
uniform float emit_night = 0.0;
uniform float stripes = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; }
void fragment() {
	float n = vnoise(wp.xz * 2.1 + wp.y * 1.7) * 0.6 + vnoise(vec2(wp.x + wp.z, wp.y) * 9.0) * 0.4;
	vec3 al = tint * COLOR.rgb;
	if (stripes > 0.5) al = mix(al, vec3(0.75, 0.72, 0.65), step(0.5, fract(UV.x * 1.6)));
	al *= 1.0 - grime * n;
	float w = wetness * open_sky(wp) * mix(0.4, 1.0, clamp(wn.y, 0.0, 1.0));
	ALBEDO = al * mix(1.0, 0.8, w * (1.0 - metal));
	ROUGHNESS = mix(clamp(rough + (n - 0.5) * 0.25, 0.05, 1.0), 0.14, w * 0.75);
	METALLIC = metal;
	EMISSION = tint * COLOR.rgb * (emit + emit_night * night);
	// the big wheel is lit in red after dark
	if (night > 0.4 && wp.y > 3.0 && wp.z < 0.0 && abs(wp.x + 135.0) < 44.0 && tint.r > 0.6) EMISSION += vec3(0.62, 0.012, 0.055) * (0.45 + 0.55 * abs(normalize(wn).z)) * smoothstep(0.4, 1.0, night) * (0.22 + 0.75 * smoothstep(20.0, 36.0, length(wp.xy - vec2(-135.0, 41.0))));
}
