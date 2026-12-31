shader_type spatial;
render_mode diffuse_burley;
#include "common.gdshaderinc"
// Every large surface of the district. Textures are projected in world space, so nothing stretches.
uniform sampler2D tex_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_arm : filter_linear_mipmap, repeat_enable;
uniform float size = 2.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float saturation = 1.0;
uniform float normal_k = 1.0;
uniform float rough_mul = 1.0;
uniform float puddles = 0.0;
uniform float porous = 1.0;
uniform float macro = 0.35;
uniform float metal_k = 0.0;
uniform vec2 joint = vec2(0.0);      // slab or ashlar block size, 0 = none
uniform float joint_w = 0.006;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn), t, b;
	vec2 uv;
	vec3 an = abs(n);
	if (an.y > 0.62) { uv = wp.xz; t = vec3(1, 0, 0); b = vec3(0, 0, -1) * sign(n.y); }
	else if (an.x > an.z) { uv = vec2(-wp.z * sign(n.x), -wp.y); t = vec3(0, 0, -sign(n.x)); b = vec3(0, 1, 0); }
	else { uv = vec2(wp.x * sign(n.z), -wp.y); t = vec3(sign(n.z), 0, 0); b = vec3(0, 1, 0); }
	t = normalize(t - n * dot(t, n)); b = normalize(b - n * dot(b, n));
	vec2 u = uv / size;
	vec3 al = texture(tex_d, u).rgb;
	vec3 arm = texture(tex_arm, u).rgb;
	vec3 nm = texture(tex_n, u).xyz * 2.0 - 1.0;
	float big = vnoise(uv * 0.23) * 0.6 + vnoise(uv * 0.071 + 9.0) * 0.4;
	al = mix(vec3(dot(al, vec3(0.3, 0.6, 0.1))), al, saturation) * tint * COLOR.rgb * (1.0 + (big - 0.5) * macro);
	float ro = arm.g * rough_mul;
	if (joint.x > 0.0) {
		vec2 g = uv / joint;
		float row = floor(g.y);
		g.x += fract(row * 0.5) + h21(vec2(row, 3.0)) * 0.16;
		vec2 c = floor(g), e = (0.5 - abs(fract(g) - 0.5)) * joint;
		vec2 fw = fwidth(uv) + 0.0004;
		float near = 1.0 - smoothstep(0.06, 0.35, max(fw.x, fw.y) / min(joint.x, joint.y));
		float gap = max(1.0 - smoothstep(joint_w, joint_w + fw.x * 1.2, e.x), 1.0 - smoothstep(joint_w, joint_w + fw.y * 1.2, e.y));
		al *= 1.0 + (h21(c + 11.0) - 0.5) * 0.17;
		al *= mix(1.0, 0.48, gap * near);
		ro = clamp(ro + (h21(c) - 0.5) * 0.12, 0.05, 1.0);
		vec2 bev = (1.0 - smoothstep(joint_w, joint_w * 3.0, e)) * (step(0.5, fract(g)) * 2.0 - 1.0);
		nm.xy += vec2(bev.x, -bev.y) * 0.45 * near;
	}
	// rain
	float up = smoothstep(0.55, 0.9, n.y);
	float w = wetness * mix(0.45 * smoothstep(3.0, 0.0, wp.y - 3.0) + 0.2, 1.0, up) * open_sky(wp);
	float low = vnoise(wp.xz * 0.42) * 0.62 + vnoise(wp.xz * 1.3 + 4.0) * 0.26 + (1.0 - arm.r) * 0.12;
	float pd = up * puddles * smoothstep(0.62 - wetness * 0.17, 0.70 - wetness * 0.12, low) * smoothstep(0.25, 0.75, w);
	al *= mix(1.0, 0.52, w * porous);
	ro = mix(ro, max(ro * 0.42, 0.16), w);
	ro = mix(ro, 0.03, pd);
	al *= mix(1.0, 0.72, pd);
	nm.xy *= normal_k * mix(1.0, 0.55, w) * (1.0 - pd);
	if (rain > 0.01 && up > 0.5 && -VERTEX.z < 28.0) nm.xy += ripples(wp.xz, TIME) * rain * w * (0.12 + pd * 0.3);
	vec3 wnn = normalize(t * nm.x + b * nm.y + n * max(nm.z, 0.2));
	NORMAL = normalize((VIEW_MATRIX * vec4(wnn, 0.0)).xyz);
	ALBEDO = al;
	ROUGHNESS = ro;
	METALLIC = metal_k * arm.b;
	SPECULAR = mix(0.4, 0.62, w);
	AO = mix(arm.r, 1.0, 0.3);
	AO_LIGHT_AFFECT = 0.25;
	// floodlights: the palace and clock tower, the column and gallery, the riverside hall
	if (night > 0.4 && n.y < 0.5) {
		float far_bank = step(wp.z, -146.0) * step(wp.x, -120.0) * exp(-max(wp.y - 6.0, 0.0) / 62.0) * smoothstep(3.0, 9.0, wp.y) * 1.7;
		float square = step(-128.0, wp.x) * step(wp.x, -32.0) * step(92.0, wp.z) * step(wp.z, 160.0) * exp(-max(wp.y - 5.0, 0.0) / 14.0) * smoothstep(3.0, 5.0, wp.y) * 0.75;
		float bay = abs(fract(wp.x / 7.0) - 0.5) * 2.0;
		float hall = step(-168.0, wp.x) * step(wp.x, -70.0) * step(43.0, wp.z) * step(wp.z, 60.0) * exp(-max(wp.y - 1.0, 0.0) / 6.0) * exp(-bay * bay * 3.0) * 1.1;
		EMISSION = al * vec3(1.0, 0.62, 0.30) * smoothstep(0.4, 1.0, night) * (far_bank + square + hall) * (0.55 + 0.45 * abs(n.x + n.z));
	}
}
