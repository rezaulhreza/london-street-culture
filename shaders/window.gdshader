shader_type spatial;
#include "common.gdshaderinc"
// Sash windows and office glazing. UV counts window units, the vertex colour holds three random numbers.
uniform int kind = 0;      // 0 sash or office, 1 gothic, 2 shop front
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
float bar(float x, float c, float w) { float f = fwidth(x) + 0.0005; return 1.0 - smoothstep(w - f, w + f, abs(x - c)); }
void fragment() {
	vec3 n = normalize(wn);
	vec3 t = normalize(cross(vec3(0, 1, 0), n));
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 lv = vec3(dot(v, t), v.y, -dot(v, n));   // x right, y up, z into the room
	lv.z = max(lv.z, 0.05);
	vec2 uv = vec2(UV.x, UV.y);
	vec3 rnd = COLOR.rgb;
	vec3 frame_c = vec3(0.72, 0.71, 0.67);
	float fr = 0.0;
	vec3 room = vec3(0.0);
	vec3 glow = vec3(0.0);
	float gloss = 0.05;
	if (kind == 2) {
		// shop interior: a shallow box with lit shelves
		vec2 p0 = uv;
		float depth = 2.6;
		vec3 q = vec3(p0, 0.0);
		float tz = depth / lv.z;
		float ty = lv.y > 0.0 ? (2.9 - q.y) / lv.y : (-0.6 - q.y) / min(lv.y, -0.001);
		float tm = min(tz, ty);
		vec3 h = q + lv * tm;
		vec3 pal = vec3(0.12, 0.10, 0.08) + 0.42 * cos(6.283 * (rnd.x * 5.0 + vec3(0.0, 0.33, 0.6)));
		vec3 wall = mix(vec3(0.55, 0.5, 0.42), pal, 0.35);
		if (tz < ty) {
			vec2 g = vec2(h.x * 2.6, h.y * 2.4);
			vec2 c = floor(vec2(h.x * 7.0, h.y * 2.4));
			float r = h21(c + rnd.z * 40.0);
			vec3 goods = mix(vec3(0.5, 0.42, 0.33), 0.5 + 0.5 * cos(6.283 * (r * 3.0 + rnd.x * 9.0 + vec3(0.0, 0.2, 0.45))), 0.45) * (0.25 + 0.75 * h21(c + 8.0));
			float sh = step(0.12, fract(g.y)) * step(fract(g.y), 0.30 + 0.55 * h21(c + 3.0)) * step(0.08, fract(h.x * 7.0));
			room = mix(wall * 0.55, goods * 0.5, sh * step(h.y, 2.3));
			room = mix(room, vec3(0.12), step(fract(g.y), 0.07));
		} else if (lv.y > 0.0) {
			vec2 c = abs(fract(vec2(h.x * 0.7, h.z * 0.9)) - 0.5);
			room = vec3(0.35) + vec3(2.6, 2.2, 1.6) * step(max(c.x, c.y), 0.13);
		} else room = vec3(0.22, 0.17, 0.12);
		room *= mix(1.0, 0.55, clamp(tm / 4.0, 0.0, 1.0));
		// display plinths close to the glass
		float tp = 0.5 / lv.z; vec3 hp = q + lv * tp;
		float cx = floor(hp.x * 1.35); float hh = 0.35 + 0.75 * h21(vec2(cx, rnd.z * 9.0));
		float inx = abs(fract(hp.x * 1.35) - 0.5);
		if (hp.y < hh && inx < 0.33) room = mix(vec3(0.40, 0.36, 0.30), max(pal, vec3(0.03)), step(hh - 0.36, hp.y)) * (0.55 + 0.3 * hp.y);
		float open_ = step(0.12, fract(rnd.z * 7.7));
		glow = room * vec3(1.0, 0.86, 0.66) * mix(0.30, 1.7, night) * mix(0.12, 1.0, open_);
		room *= 0.25;
	} else {
		vec2 cell = floor(uv), f = fract(uv);
		bool office = rnd.b > 0.995 || kind == 1;
		float r1 = h21(cell + floor(rnd.rg * 97.0)), r2 = h21(cell + rnd.gb * 41.0 + 5.0);
		if (kind == 1) {
			f = fract(vec2(uv.x * 2.0, uv.y));
			float arch = 1.0 - pow(abs(f.x - 0.5) * 2.0, 2.0) * 0.28;
			fr = max(max(bar(f.x, 0.0, 0.10), bar(f.x, 1.0, 0.10)), step(arch, f.y));
			fr = max(fr, bar(f.y, 0.03, 0.05));
			frame_c = vec3(0.42, 0.34, 0.2);
		} else if (office) { fr = max(bar(f.x, 0.0, 0.015), bar(f.x, 1.0, 0.015)); frame_c = vec3(0.05); }
		else {
			fr = max(max(bar(f.x, 0.0, 0.075), bar(f.x, 1.0, 0.075)), max(bar(f.y, 0.0, 0.05), bar(f.y, 1.0, 0.045)));
			fr = max(fr, max(bar(f.y, 0.5, 0.022), bar(f.x, 0.5, 0.014)));
			if (rnd.r > 0.5) fr = max(fr, max(bar(f.y, 0.25, 0.009), bar(f.y, 0.75, 0.009)));
		}
		// room behind the glass
		vec3 q = vec3((f - 0.5) * vec2(1.6, 2.0), 0.0);
		float tz = 2.4 / lv.z, tx = ((lv.x > 0.0 ? 1.7 : -1.7) - q.x) / (abs(lv.x) < 0.001 ? 0.001 : lv.x), ty = ((lv.y > 0.0 ? 1.25 : -1.5) - q.y) / (abs(lv.y) < 0.001 ? 0.001 : lv.y);
		float tm = min(tz, min(tx, ty));
		vec3 h = q + lv * tm;
		vec3 wall = mix(vec3(0.42, 0.36, 0.28), vec3(0.3, 0.36, 0.38), r2);
		room = wall * (tm == ty ? (lv.y > 0.0 ? 1.0 : 0.35) : 0.7) * (1.0 - 0.18 * tm);
		if (tm == tz && abs(h.x - (r1 - 0.5)) < 0.45 && abs(h.y - 0.1) < 0.3) room *= 0.35;
		float lit = step(office ? 0.52 : 0.58, r1);
		vec3 warm = mix(vec3(1.0, 0.62, 0.30), office ? vec3(0.85, 0.93, 1.0) : vec3(1.0, 0.78, 0.5), r2);
		float curtain = office ? 0.0 : step(0.35, rnd.b) * smoothstep(0.17 + 0.16 * r2, 0.16 + 0.16 * r2, min(f.x, 1.0 - f.x));
		float blind = (office || r2 < 0.55) ? 0.0 : step(1.0 - (r2 - 0.5) * 0.9, f.y);
		float cloth = max(curtain, blind);
		vec3 cc = mix(vec3(0.62, 0.58, 0.5), vec3(0.45, 0.28, 0.22), step(0.8, r1)) * (0.75 + 0.25 * sin(f.x * 90.0) * (1.0 - blind));
		glow = mix(room, cc * 0.5, cloth) * warm * lit * (2.3 * night * night + 0.4 * night * (1.0 - night) + 0.05);
		room = mix(room * 0.07, cc * 0.42, cloth);
	}
	float w = vnoise(wp.xz * 0.6 + wp.y * 0.8);
	vec3 bend = (vec3(vnoise(wp.xy * 0.9 + wp.z), vnoise(wp.yz * 0.8 + 3.0), vnoise(wp.zx * 0.9)) - 0.5) * 0.035;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bend * (1.0 - fr)), 0.0)).xyz);
	ALBEDO = mix(room, frame_c, fr);
	EMISSION = glow * (1.0 - fr);
	ROUGHNESS = mix(gloss + w * 0.04, 0.55, fr);
	SPECULAR = mix(0.95, 0.4, fr);
	METALLIC = 0.0;
}
