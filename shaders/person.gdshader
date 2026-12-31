shader_type spatial;
render_mode cull_disabled;
#include "common.gdshaderinc"
// People. Skinning reads the baked poses. INSTANCE_CUSTOM: row A, row B, blend, tint seed. COLOR.r: head turn.
uniform sampler2D anim : filter_nearest;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap;
uniform int lod = 0;
uniform vec3 head_rest = vec3(0.0, 1.5, 0.0);
varying flat float seed;
varying flat float shown;
mat4 bone(int b, int row) {
	vec4 x = texelFetch(anim, ivec2(b * 3, row), 0), y = texelFetch(anim, ivec2(b * 3 + 1, row), 0), z = texelFetch(anim, ivec2(b * 3 + 2, row), 0);
	return transpose(mat4(x, y, z, vec4(0, 0, 0, 1)));
}
mat4 pose_row(ivec4 b, vec4 w, float row) {
	int r = int(row);
	mat4 m = bone(b.x, r) * w.x + bone(b.y, r) * w.y;
	if (lod < 2) m += bone(b.z, r) * w.z + bone(b.w, r) * w.w;
	if (lod == 0) {
		float f = fract(row);
		mat4 n = bone(b.x, r + 1) * w.x + bone(b.y, r + 1) * w.y + bone(b.z, r + 1) * w.z + bone(b.w, r + 1) * w.w;
		m = m * (1.0 - f) + n * f;
	}
	return m;
}
void vertex() {
	ivec4 b = ivec4(CUSTOM0 + 0.5);
	vec4 w = CUSTOM1;
	if (lod == 2) w = vec4(w.xy / max(w.x + w.y, 0.001), 0.0, 0.0);
	mat4 m = pose_row(b, w, INSTANCE_CUSTOM.x);
	if (INSTANCE_CUSTOM.z > 0.01) m = m * (1.0 - INSTANCE_CUSTOM.z) + pose_row(b, w, INSTANCE_CUSTOM.y) * INSTANCE_CUSTOM.z;
	VERTEX = (m * vec4(VERTEX, 1.0)).xyz;
	NORMAL = normalize(mat3(m) * NORMAL);
	TANGENT = normalize(mat3(m) * TANGENT);
	if (lod < 2) {
		float hw = dot(w, vec4(equal(b, ivec4(4)))) + 0.4 * dot(w, vec4(equal(b, ivec4(3))));
		float a = (COLOR.r * 2.0 - 1.0) * 1.3 * hw;
		vec3 p = (bone(4, int(INSTANCE_CUSTOM.x)) * vec4(head_rest, 1.0)).xyz;
		float c = cos(a), s = sin(a);
		mat3 ry = mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c));
		VERTEX = mix(VERTEX, ry * (VERTEX - p) + p, step(0.001, hw));
		NORMAL = mix(NORMAL, ry * NORMAL, step(0.001, hw));
	}
	seed = INSTANCE_CUSTOM.w;
	shown = COLOR.g;
}
void fragment() {
	if (shown < 0.99 && shown < fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.00584))))) discard;
	vec4 c = texture(tex, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	// clothes are in one quarter of the atlas and take a tint, so few models look like many people
	if (UV.x > 0.5 && UV.y < 0.5) {
		const vec3 pal[10] = { vec3(0.055, 0.075, 0.13), vec3(0.09, 0.09, 0.095), vec3(0.24, 0.045, 0.05), vec3(0.14, 0.15, 0.08), vec3(0.42, 0.34, 0.23), vec3(0.45, 0.27, 0.05), vec3(0.05, 0.17, 0.18), vec3(0.55, 0.54, 0.50), vec3(0.10, 0.17, 0.30), vec3(0.20, 0.13, 0.09) };
		int k = int(fract(seed * 7.77) * 10.0);
		float l = dot(c.rgb, vec3(0.33));
		c.rgb = mix(c.rgb, pal[k] * (0.35 + l * 1.5), 0.85 * step(0.25, fract(seed * 3.1)));
	}
	ALBEDO = c.rgb;
	if (lod == 0) NORMAL_MAP = texture(tex_n, UV).rgb;
	ROUGHNESS = mix(0.78, 0.5, wetness * 0.6);
	SPECULAR = 0.35;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
