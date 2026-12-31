shader_type spatial;
#include "common.gdshaderinc"
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 deep : source_color = vec3(0.10, 0.105, 0.075);
uniform float chop = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz;
	float t = TIME;
	vec3 a = texture(nrm, p / 13.0 + vec2(t * 0.022, t * 0.006)).xyz * 2.0 - 1.0;
	vec3 b = texture(nrm, p / 5.3 + vec2(-t * 0.018, t * 0.03)).xyz * 2.0 - 1.0;
	vec3 c = texture(nrm, p.yx / 47.0 + vec2(t * 0.007, -t * 0.004)).xyz * 2.0 - 1.0;
	float far = clamp(-VERTEX.z / 160.0, 0.0, 1.0);
	vec2 s = (a.xy * 0.5 + b.xy * 0.35 + c.xy * 0.8) * mix(0.20, 0.07, far) * chop;
	if (rain > 0.01 && -VERTEX.z < 40.0) s += ripples(p * 0.7, t) * rain * 0.25;
	vec3 n = normalize(vec3(s.x, 1.0, -s.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = deep * (1.0 - 0.7 * night);
	ROUGHNESS = mix(0.06, 0.16, far);
	SPECULAR = 0.6;
}
