shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

uniform float time_sec = 0.0;

varying vec3 v_dir;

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

void vertex() {
	v_dir = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(v_dir);
	vec3 deep_navy = vec3(0.014, 0.019, 0.036);
	vec3 warm_void = vec3(0.034, 0.025, 0.020);
	vec3 base = mix(deep_navy, warm_void, smoothstep(-0.6, 0.6, d.y) * 0.45);

	// Subtle oblique galactic / celestial nebula band (restrained, non-neon)
	float galactic_plane = exp(-pow((d.y * 0.65 + d.x * 0.48 - d.z * 0.30) * 3.8, 2.0));
	float neb_n = noise3(d * 6.0) * 0.65 + noise3(d * 13.0) * 0.35;
	base += vec3(0.055, 0.048, 0.068) * galactic_plane * smoothstep(0.35, 0.82, neb_n);
	base += vec3(0.042, 0.034, 0.022) * galactic_plane * smoothstep(0.50, 0.90, neb_n) * 0.6;

	// Faint Renaissance celestial armillary graticule in deep space
	float lat = degrees(asin(clamp(d.y, -1.0, 1.0)));
	float lon = degrees(atan(d.x, d.z));
	float cel_eq = 1.0 - smoothstep(0.0, 0.25, abs(lat));
	float cel_mer = 1.0 - smoothstep(0.0, 0.22, abs(mod(lon + 22.5, 45.0) - 22.5));
	base += vec3(0.32, 0.25, 0.12) * max(cel_eq * 0.07, cel_mer * 0.04);

	// Subtle crisp distant pinprick star dust
	float star_cell = hash31(floor(d * 190.0));
	float star_pt = smoothstep(0.9965, 0.9998, star_cell);
	float twinkle = 0.85 + 0.15 * sin(time_sec * 1.4 + star_cell * 60.0);
	base += vec3(0.95, 0.88, 0.72) * star_pt * 0.55 * twinkle;

	ALBEDO = base;
}
