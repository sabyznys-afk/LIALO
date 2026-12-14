shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float time_sec = 0.0;
uniform vec2 highlight_uv = vec2(0.585, 0.351);
uniform float highlight_strength = 0.0;

varying vec3 v_local_pos;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise3(p);
		p = p * 2.07 + vec3(13.1, 7.7, 5.3);
		a *= 0.5;
	}
	return v;
}

float wrap_lon_diff(float a, float b) {
	return mod(a - b + 540.0, 360.0) - 180.0;
}

float lobe(float lat, float lon, float c_lat, float c_lon, float r_lat, float r_lon) {
	float dy = (lat - c_lat) / r_lat;
	float dx = wrap_lon_diff(lon, c_lon) / r_lon;
	return 1.0 - sqrt(dx * dx + dy * dy);
}

float compute_continent_height(float lat, float lon, vec3 n) {
	float f = -1.0;

	// Africa & Nile / Egypt (antika: 26.8N, 30.8E)
	f = max(f, lobe(lat, lon, 7.0, 20.0, 20.0, 17.0));
	f = max(f, lobe(lat, lon, 14.0, -3.0, 11.0, 16.0));
	f = max(f, lobe(lat, lon, -17.0, 24.0, 18.0, 12.0));
	f = max(f, lobe(lat, lon, 26.5, 30.0, 8.5, 8.5));
	f = max(f, lobe(lat, lon, 9.0, 44.0, 7.5, 7.5));

	// Europe, Italy (rim: 41.9N, 12.5E) & Bohemia (stredovek: 50.1N, 14.4E)
	f = max(f, lobe(lat, lon, 49.5, 13.5, 8.0, 15.0));
	f = max(f, lobe(lat, lon, 40.5, -4.0, 5.2, 6.0));
	f = max(f, lobe(lat, lon, 42.2, 12.6, 5.8, 3.2));
	f = max(f, lobe(lat, lon, 39.2, 15.8, 4.0, 2.6));
	f = max(f, lobe(lat, lon, 62.0, 16.0, 9.0, 9.5));
	f = max(f, lobe(lat, lon, 54.0, -2.5, 4.5, 3.8));
	f = max(f, lobe(lat, lon, 38.5, 22.5, 4.2, 4.0));

	// Eurasia & Asia
	f = max(f, lobe(lat, lon, 39.0, 35.0, 4.5, 9.0));
	f = max(f, lobe(lat, lon, 23.0, 46.0, 9.5, 10.0));
	f = max(f, lobe(lat, lon, 56.0, 72.0, 16.0, 45.0));
	f = max(f, lobe(lat, lon, 36.0, 96.0, 16.0, 28.0));
	f = max(f, lobe(lat, lon, 21.0, 78.0, 11.0, 9.0));
	f = max(f, lobe(lat, lon, 15.0, 103.0, 9.0, 7.0));
	f = max(f, lobe(lat, lon, 36.0, 139.0, 5.5, 3.5));

	// North America & Chicago/Midwest (prohibicia: 41.9N, -87.6E)
	f = max(f, lobe(lat, lon, 44.0, -96.0, 15.0, 22.0));
	f = max(f, lobe(lat, lon, 39.0, -82.0, 10.0, 11.0));
	f = max(f, lobe(lat, lon, 57.0, -104.0, 14.0, 26.0));
	f = max(f, lobe(lat, lon, 63.0, -150.0, 7.0, 14.0));
	f = max(f, lobe(lat, lon, 23.0, -102.0, 8.5, 7.5));

	// Caribbean Islands (objavy: 18.5N, -72.3E) & Central/South America
	f = max(f, lobe(lat, lon, 18.8, -72.5, 3.6, 5.2));
	f = max(f, lobe(lat, lon, 21.5, -79.2, 2.8, 6.2));
	f = max(f, lobe(lat, lon, 13.0, -85.5, 4.8, 4.5));
	f = max(f, lobe(lat, lon, -4.0, -61.0, 15.0, 16.0));
	f = max(f, lobe(lat, lon, -15.0, -52.0, 14.0, 12.0));
	f = max(f, lobe(lat, lon, -34.0, -64.0, 16.0, 8.0));

	// Australia & Antarctica
	f = max(f, lobe(lat, lon, -25.0, 134.0, 10.5, 16.0));
	f = max(f, (-73.0 - lat) / 14.0);

	// Carve Mediterranean, Red Sea, and Gulf of Mexico for crisp geography
	float med_carve = lobe(lat, lon, 35.6, 17.5, 4.2, 16.5);
	float red_carve = lobe(lat, lon, 20.5, 38.5, 8.0, 2.4);
	float gulf_carve = lobe(lat, lon, 24.8, -90.0, 5.2, 7.8);
	f = min(f, -med_carve * 0.85);
	f = min(f, -red_carve * 0.85);
	f = min(f, -gulf_carve * 0.85);

	// Woodcut coastline organic perturbation
	float coast_noise = (fbm3(n * 5.2) - 0.5) * 0.28 + (fbm3(n * 14.0) - 0.5) * 0.09;
	return f + coast_noise;
}

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 n = normalize(v_local_pos);
	float lat_deg = degrees(asin(clamp(n.y, -1.0, 1.0)));
	float lon_deg = degrees(atan(n.x, n.z));
	vec2 frag_uv = vec2((lon_deg + 180.0) / 360.0, (90.0 - lat_deg) / 180.0);

	float h = compute_continent_height(lat_deg, lon_deg, n);
	float land_mask = smoothstep(-0.015, 0.02, h);

	// Bathymetry & Ocean woodcut wave stipple
	float ocean_depth = clamp(-h * 1.4, 0.0, 1.0);
	vec3 ocean_shallow = vec3(0.165, 0.305, 0.355);
	vec3 ocean_deep = vec3(0.075, 0.145, 0.195);
	vec3 ocean_col = mix(ocean_shallow, ocean_deep, smoothstep(0.0, 0.85, ocean_depth));
	float wave_stipple = sin(lat_deg * 5.2 + fbm3(n * 16.0) * 6.0 + time_sec * 0.35) * 0.5 + 0.5;
	ocean_col *= mix(0.94, 1.04, wave_stipple * 0.5);

	// Land parchment / olive / ochre elevation relief
	float elev = clamp(h * 1.65 + (fbm3(n * 9.5) - 0.5) * 0.25, 0.0, 1.0);
	vec3 land_low = vec3(0.84, 0.74, 0.54);
	vec3 land_mid = vec3(0.67, 0.59, 0.39);
	vec3 land_high = vec3(0.49, 0.36, 0.23);
	vec3 land_col = mix(land_low, land_mid, smoothstep(0.12, 0.52, elev));
	land_col = mix(land_col, land_high, smoothstep(0.55, 0.92, elev));

	// Polar parchment ice
	float polar = smoothstep(66.0, 77.0, abs(lat_deg));
	land_col = mix(land_col, vec3(0.90, 0.86, 0.76), polar * 0.82);

	// Subtle woodcut cross-hatching on highland relief
	float hatch_a = abs(sin((lat_deg + lon_deg) * 3.8));
	float hatch_b = abs(sin((lat_deg - lon_deg) * 3.8));
	float hatch = smoothstep(0.86, 0.98, max(hatch_a, hatch_b));
	land_col = mix(land_col, vec3(0.14, 0.09, 0.05), hatch * smoothstep(0.38, 0.85, elev) * 0.28);

	vec3 base_col = mix(ocean_col, land_col, land_mask);

	// Crisp woodcut ink coastline (#120D08)
	float coast_ink = 1.0 - smoothstep(0.0, 0.026, abs(h));
	base_col = mix(base_col, vec3(0.071, 0.051, 0.031), coast_ink * 0.92);

	// Cartographic graticule lines (15 deg lat, 30 deg lon)
	float lat_grid = 1.0 - smoothstep(0.0, 0.42, abs(mod(lat_deg + 7.5, 15.0) - 7.5));
	float lon_grid = 1.0 - smoothstep(0.0, 0.55, abs(mod(lon_deg + 15.0, 30.0) - 15.0));
	float eq_line = 1.0 - smoothstep(0.0, 0.65, abs(lat_deg));
	float grid_alpha = max(lat_grid, lon_grid) * 0.16 + eq_line * 0.22;
	base_col = mix(base_col, vec3(0.84, 0.66, 0.28), grid_alpha * (1.0 - land_mask * 0.45));

	// Astrolabe highlight pulse around selected era
	if (highlight_strength > 0.001) {
		float d_lon = wrap_lon_diff(lon_deg, highlight_uv.x * 360.0 - 180.0);
		float d_lat = lat_deg - (90.0 - highlight_uv.y * 180.0);
		float dist_deg = sqrt(d_lon * d_lon * cos(radians(lat_deg)) * cos(radians(lat_deg)) + d_lat * d_lat);
		float ring = 1.0 - smoothstep(0.0, 1.4, abs(dist_deg - (6.5 + 1.2 * sin(time_sec * 3.0))));
		float glow = exp(-dist_deg * 0.16);
		base_col += vec3(0.98, 0.80, 0.34) * (ring * 0.75 + glow * 0.22) * highlight_strength;
	}

	// Warm Renaissance candlelight terminator & ambient readability
	float sun_ndotl = clamp(dot(normalize(NORMAL), normalize(sun_dir)), -1.0, 1.0);
	float twilight = smoothstep(-0.35, 0.45, sun_ndotl);

	ALBEDO = base_col;
	ROUGHNESS = mix(0.36, 0.84, land_mask);
	METALLIC = 0.04;
	SPECULAR = mix(0.58, 0.18, land_mask);
	EMISSION = base_col * mix(0.14, 0.26, twilight);
}
