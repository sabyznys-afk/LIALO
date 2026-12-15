shader_type spatial;
render_mode unshaded, cull_back;

uniform float time_sec = 0.0;
uniform float solar_activity = 1.0;
uniform float hdr_intensity = 1.65;

varying vec3 v_local_pos;
varying vec3 v_local_norm;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise3(p);
		p = p * 2.15 + vec3(1.7, 3.1, 2.3);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_local_pos = normalize(VERTEX);
	v_local_norm = normalize(NORMAL);
}

void fragment() {
	vec3 p = normalize(v_local_pos);
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);

	// Boiling solar granulation & convective cells
	float gran_a = fbm(p * 6.5 + vec3(time_sec * 0.06, -time_sec * 0.04, 0.0));
	float gran_b = fbm(p * 14.0 - vec3(0.0, time_sec * 0.08, time_sec * 0.05));
	float plasma = clamp(gran_a * 0.62 + gran_b * 0.38, 0.0, 1.0);
	float sunspot = smoothstep(0.24, 0.14, gran_a) * 0.35;

	vec3 col_core = vec3(1.0, 0.96, 0.84);
	vec3 col_mid = vec3(1.0, 0.78, 0.34);
	vec3 col_limb = vec3(0.94, 0.44, 0.14);

	float limb_t = pow(ndotv, 0.58);
	vec3 photosphere = mix(col_limb, col_mid, smoothstep(0.0, 0.55, limb_t));
	photosphere = mix(photosphere, col_core, smoothstep(0.45, 1.0, limb_t) * (0.65 + 0.35 * plasma));
	photosphere *= (0.86 + 0.30 * plasma) * (1.0 - sunspot);

	// Bright chromospheric rim glow
	float rim = pow(1.0 - ndotv, 2.8) * 0.45;
	photosphere += vec3(1.0, 0.66, 0.24) * rim;

	ALBEDO = photosphere * hdr_intensity * solar_activity;
}
