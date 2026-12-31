shader_type spatial;
render_mode depth_draw_opaque, cull_back;
#include "common.gdshaderinc"
// Signs, road words and graffiti.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int kind = 0;     // 0 opaque sign, 1 mask in red, 2 colour with alpha
uniform float emit_night = 0.0;
uniform float rough = 0.55;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec4 c = texture(tex, UV);
	float w = wetness * open_sky(wp);
	if (kind == 1) { ALPHA = c.r * 0.86; c.rgb = vec3(0.74, 0.74, 0.70); }
	if (kind == 2) { ALPHA = c.a * 0.96; }
	ALBEDO = c.rgb * COLOR.rgb;
	ROUGHNESS = mix(rough, 0.2, w * 0.7);
	EMISSION = c.rgb * emit_night * night;
}
