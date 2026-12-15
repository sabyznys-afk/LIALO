shader_type spatial;
render_mode unshaded, cull_back;

uniform float time_sec = 0.0;
uniform float motion_enabled = 1.0;

varying vec3 v_seed_pos;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	v_seed_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	float h = hash31(floor(v_seed_pos * 10.0));
	float speed = 1.1 + h * 2.4;
	float phase = h * 62.8318;
	float twinkle = mix(1.0, 0.72 + 0.28 * sin(time_sec * speed + phase), motion_enabled);
	float bright_peak = smoothstep(0.90, 1.0, h) * 0.55;
	ALBEDO = COLOR.rgb * twinkle * (1.0 + bright_peak);
}
