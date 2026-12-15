shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

uniform float time_sec = 0.0;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float nebula_drift = 0.015;
uniform float solar_activity = 1.0;
uniform sampler2D space_nebula_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float space_nebula_enabled = 0.0;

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
	vec3 deep_navy = vec3(0.012, 0.018, 0.036);
	vec3 warm_void = vec3(0.036, 0.026, 0.022);
	vec3 base = mix(deep_navy, warm_void, smoothstep(-0.6, 0.6, d.y) * 0.45);

	// 3. Animated Galactic Nebula Plane (subtle cosmos indigo + slate teal + antique gold)
	float c_dr = cos(time_sec * nebula_drift);
	float s_dr = sin(time_sec * nebula_drift);
	vec3 neb_d = vec3(d.x * c_dr - d.z * s_dr, d.y, d.x * s_dr + d.z * c_dr);
	float galactic_plane = exp(-pow((d.y * 0.62 + d.x * 0.46 - d.z * 0.34) * 3.4, 2.0));
	float neb_a = noise3(neb_d * 5.2 + vec3(time_sec * 0.008, 0.0, -time_sec * 0.005));
	float neb_b = noise3(neb_d * 11.5 - vec3(0.0, time_sec * 0.011, 0.0));
	float neb_n = neb_a * 0.65 + neb_b * 0.35;
	base += vec3(0.052, 0.058, 0.088) * galactic_plane * smoothstep(0.32, 0.80, neb_n);
	base += vec3(0.048, 0.038, 0.022) * galactic_plane * smoothstep(0.50, 0.88, neb_n) * 0.68;
	if (space_nebula_enabled > 0.5) {
		float sky_lat = degrees(asin(clamp(d.y, -1.0, 1.0)));
		float sky_lon = degrees(atan(d.x, d.z));
		vec2 sky_uv = vec2(fract((sky_lon + 180.0) / 360.0 + time_sec * nebula_drift * 0.04), clamp((90.0 - sky_lat) / 180.0, 0.005, 0.995));
		vec3 k_neb = texture(space_nebula_tex, sky_uv).rgb;
		base += k_neb * 0.48;
	}

	// 9. Subtle Distant Solar Corona Glow & Activity Variation aligned to sun_dir
	float sun_align = max(0.0, dot(d, normalize(sun_dir)));
	float corona = pow(sun_align, 26.0) * 0.34 + pow(sun_align, 180.0) * 0.85;
	base += vec3(0.98, 0.80, 0.44) * corona * solar_activity * 0.32;

	// Faint Renaissance celestial armillary graticule arcs in deep space
	float lat = degrees(asin(clamp(d.y, -1.0, 1.0)));
	float lon = degrees(atan(d.x, d.z));
	float cel_eq = 1.0 - smoothstep(0.0, 0.24, abs(lat));
	float cel_mer = 1.0 - smoothstep(0.0, 0.20, abs(mod(lon + 22.5, 45.0) - 22.5));
	base += vec3(0.32, 0.25, 0.12) * max(cel_eq * 0.075, cel_mer * 0.042);

	// 2. Crisp distant twinkling pinprick star dust
	float star_cell = hash31(floor(d * 210.0));
	float star_pt = smoothstep(0.9962, 0.9998, star_cell);
	float twinkle = 0.80 + 0.20 * sin(time_sec * 1.55 + star_cell * 64.0);
	base += vec3(0.96, 0.90, 0.76) * star_pt * 0.62 * twinkle;

	ALBEDO = base;
}
