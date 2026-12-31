shader_type spatial;
// Traffic light lenses. Vertex red picks the lamp (0 red, 1 amber, 2 green). The instance state holds the lit lamps.
instance uniform float state = 0.0;
varying flat float lamp;
void vertex() { lamp = floor(COLOR.r * 4.0); }
void fragment() {
	vec3 c = lamp < 0.5 ? vec3(1.0, 0.05, 0.02) : (lamp < 1.5 ? vec3(1.0, 0.42, 0.02) : vec3(0.05, 1.0, 0.45));
	float on = lamp < 0.5 ? step(0.5, mod(state, 2.0)) : (lamp < 1.5 ? step(1.5, mod(state, 4.0)) : step(3.5, state));
	ALBEDO = c * 0.05;
	EMISSION = c * on * 3.2;
	ROUGHNESS = 0.3;
}
