shader_type spatial;
#include "common.gdshaderinc"
// One draw call per vehicle. The second UV channel holds the finish of each face, see tools/blender/vehicles.py.
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 axle = vec3(-1.3, 1.3, 0.32);   // front z, rear z, wheel radius
instance uniform vec4 paint : source_color = vec4(0.5, 0.02, 0.02, 1.0);
instance uniform float spin = 0.0;
instance uniform float steer = 0.0;
instance uniform float brake = 0.0;
instance uniform float blink = 0.0;          // -1 left, 1 right, 2 beacons
varying flat float cls;
varying vec3 wp;
varying vec3 lp;
varying vec3 wn;
void vertex() {
	cls = floor(UV2.x * 16.0);
	lp = VERTEX;
	if (cls > 6.5 && cls < 8.5) {
		bool f = abs(VERTEX.z - axle.x) < abs(VERTEX.z - axle.y);
		vec3 c = vec3(0.0, axle.z, f ? axle.x : axle.y);
		float a = -spin / axle.z, ca = cos(a), sa = sin(a);
		mat3 r = mat3(vec3(1, 0, 0), vec3(0, ca, sa), vec3(0, -sa, ca));
		VERTEX = r * (VERTEX - c);
		NORMAL = r * NORMAL;
		if (f) {
			float cx = sign(lp.x) * step(0.3, abs(lp.x)) * (abs(lp.x) - 0.1);
			float cs = cos(-steer), ss = sin(-steer);
			mat3 y = mat3(vec3(cs, 0, -ss), vec3(0, 1, 0), vec3(ss, 0, cs));
			VERTEX.x -= cx;
			VERTEX = y * VERTEX;
			VERTEX.x += cx;
			NORMAL = y * NORMAL;
		}
		VERTEX += c;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = mat3(MODEL_MATRIX) * NORMAL;
}
void fragment() {
	int c = int(cls + 0.5);
	vec3 al = vec3(0.02);
	float ro = 0.5, me = 0.0, sp = 0.5;
	float dirt = vnoise(lp.zy * 3.0 + lp.x) * 0.6 + vnoise(lp.zy * 14.0) * 0.4;
	float low = smoothstep(0.9, 0.25, lp.y);
	if (c == 0) {
		al = paint.rgb * COLOR.rgb;
		ro = 0.24 + 0.22 * low * dirt;
		CLEARCOAT = 0.9;
		CLEARCOAT_ROUGHNESS = 0.05 + 0.2 * low * dirt;
		al = mix(al, vec3(0.10, 0.09, 0.075), low * dirt * 0.55);
	} else if (c == 1) {
		al = vec3(0.012, 0.016, 0.018);
		ro = 0.04;
		sp = 0.9;
		// a hint of seats and pillars behind the glass
		vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
		float s = vnoise(lp.zy * vec2(2.2, 3.0) + v.xz * 1.3);
		al += vec3(0.02) * smoothstep(0.4, 0.7, s);
		if (lp.y > 1.0 && paint.a > 0.75) {
			// lit deck of a bus: pale ceiling, rows of seats, some heads. The ray goes a little way inside.
			vec3 lv = normalize(inverse(mat3(MODEL_MATRIX)) * v);
			float deck = step(2.4, lp.y);
			float dz = lp.z + lv.z / max(abs(lv.x), 0.35) * 0.7, dy = lp.y + lv.y / max(abs(lv.x), 0.35) * 0.7;
			float h = (dy - mix(1.19, 2.70, deck)) / mix(0.88, 1.08, deck);
			float row = dz / 0.82, k = floor(row), f = fract(row) - 0.5;
			float who = fract(sin(k * 12.9 + deck * 7.7 + floor(paint.a * 57.0)) * 437.5);
			vec3 room = mix(vec3(0.62, 0.50, 0.36), vec3(1.0, 0.86, 0.64), smoothstep(0.35, 1.0, h));
			room = mix(room, vec3(0.16, 0.05, 0.05), step(h, 0.34) * step(abs(f), 0.36));
			float head = length(vec2(f * 0.82, (h - 0.50) * 0.95)) - 0.115;
			float body = max(abs(f) * 0.82 - 0.20, h - 0.42);
			room = mix(room, vec3(0.10, 0.07, 0.06), step(0.45, who) * step(min(head, body), 0.0));
			float cab = smoothstep(0.5, 0.9, abs(normalize(inverse(mat3(MODEL_MATRIX)) * wn).z));
			EMISSION = room * (0.03 + 0.42 * smoothstep(0.1, 1.0, night)) * mix(1.0, mix(0.12, 0.35, deck), cab) * smoothstep(0.76, 1.0, paint.a);
		}
	} else if (c == 2) { al = vec3(0.018) + 0.03 * low * dirt; ro = 0.55; }
	else if (c == 3) { al = vec3(0.82); ro = 0.12; me = 1.0; }
	else if (c == 4) {
		float g = 0.5 + 0.5 * sin(lp.x * 120.0) * sin(lp.y * 120.0);
		al = vec3(0.55, 0.57, 0.6) * (0.5 + 0.5 * g); ro = 0.08; sp = 0.9;
		EMISSION = vec3(1.0, 0.93, 0.80) * (0.35 + 5.0 * smoothstep(0.1, 0.5, night)) * (0.6 + 0.4 * g);
	} else if (c == 5) {
		al = vec3(0.32, 0.01, 0.01); ro = 0.1;
		EMISSION = vec3(1.0, 0.03, 0.015) * (0.06 + 0.8 * smoothstep(0.1, 0.5, night) + brake * 2.6);
	} else if (c == 6) {
		al = vec3(0.5, 0.17, 0.01); ro = 0.12;
		float on = step(0.5, fract(TIME * 1.4)) * step(0.5, abs(blink)) * step(0.0, lp.x * blink);
		EMISSION = vec3(1.0, 0.36, 0.02) * on * 3.5;
	} else if (c == 7) { al = vec3(0.022) + 0.025 * dirt; ro = 0.85; }
	else if (c == 8) { al = vec3(0.50, 0.51, 0.53) * (1.0 - 0.4 * dirt); ro = 0.32; me = 0.85; }
	else if (c == 9) { al = texture(atlas, UV).rgb; ro = 0.35; EMISSION = al * night * (UV.y < 0.125 && UV.x < 0.5 ? 2.2 : 0.25); if (UV.x > 0.25 && UV.x < 0.5 && UV.y > 0.375 && UV.y < 0.4376) EMISSION = al * (0.5 + night * 1.6); }
	else if (c == 10) { al = COLOR.rgb; ro = 0.55; }
	else if (c == 11) { al = COLOR.rgb; ro = 0.8; EMISSION = COLOR.rgb * night * 1.5; }
	else if (c == 12) {
		al = vec3(0.01, 0.05, 0.4); ro = 0.1;
		EMISSION = vec3(0.05, 0.25, 1.0) * step(1.5, blink) * step(0.5, fract(TIME * 2.3 + step(0.0, lp.x) * 0.5)) * step(0.4, fract(TIME * 9.0)) * 9.0;
	}
	float w = wetness * open_sky(wp);
	ro = mix(ro, min(ro, 0.12 + 0.1 * dirt), w * (1.0 - me));
	ALBEDO = al; ROUGHNESS = ro; METALLIC = me; SPECULAR = sp;
}
