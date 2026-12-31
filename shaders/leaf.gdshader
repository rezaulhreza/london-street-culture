shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_lambert_wrap;
#include "common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform float wind = 0.05;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.7 + w.x * 0.6 + w.z * 0.5) + 0.5 * sin(TIME * 4.1 + w.x * 2.3 + w.y * 1.9);
	VERTEX += vec3(s, 0.35 * s, 0.7 * s) * wind * COLOR.a;
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALBEDO = c.rgb * tint * COLOR.rgb * vec3(0.62, 0.60, 0.50);
	ROUGHNESS = mix(0.6, 0.3, wetness);
	SPECULAR = 0.3;
	ALBEDO *= mix(vec3(1.0), vec3(0.62, 0.55, 0.60), smoothstep(0.5, 1.0, night));
	BACKLIGHT = vec3(0.16, 0.17, 0.03) * COLOR.rgb * (1.0 - 0.7 * smoothstep(0.5, 1.0, night));
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
