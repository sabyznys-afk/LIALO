shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mask_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float time_sec = 0.0;
uniform vec2 highlight_uv = vec2(0.585, 0.351);
uniform float highlight_strength = 0.0;

varying vec3 v_local_pos;

float wrap_lon_diff(float a, float b) {
	return mod(a - b + 540.0, 360.0) - 180.0;
}

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 n = normalize(v_local_pos);
	float lat_deg = degrees(asin(clamp(n.y, -1.0, 1.0)));
	float lon_deg = degrees(atan(n.x, n.z));
	vec2 frag_uv = vec2(fract((lon_deg + 180.0) / 360.0), clamp((90.0 - lat_deg) / 180.0, 0.001, 0.999));

	// Seam-free wrapped derivatives across +/-180 deg antimeridian
	vec2 uv_dx = dFdx(frag_uv);
	vec2 uv_dy = dFdy(frag_uv);
	uv_dx.x -= round(uv_dx.x);
	uv_dy.x -= round(uv_dy.x);

	vec3 tex_albedo = textureGrad(albedo_tex, frag_uv, uv_dx, uv_dy).rgb;
	vec3 tex_mask = textureGrad(mask_tex, frag_uv, uv_dx, uv_dy).rgb;

	float land_mask = tex_mask.r;
	float elev = tex_mask.g;
	float shelf = tex_mask.b;

	vec3 base_col = tex_albedo;

	// Subtle animated ocean swell shimmer in coastal & deep waters
	float wave_shimmer = sin(lat_deg * 4.5 + lon_deg * 1.8 + time_sec * 0.45) * 0.5 + 0.5;
	base_col *= mix(1.0, mix(0.95, 1.05, wave_shimmer), (1.0 - land_mask) * (0.45 + 0.35 * shelf));

	// Subtle Renaissance woodcut cross-hatching on elevated mountain regions
	float hatch_a = abs(sin((lat_deg + lon_deg) * 5.2));
	float hatch_b = abs(sin((lat_deg - lon_deg) * 5.2));
	float hatch = smoothstep(0.88, 0.985, max(hatch_a, hatch_b));
	base_col = mix(base_col, vec3(0.11, 0.075, 0.045), hatch * land_mask * smoothstep(0.32, 0.85, elev) * 0.20);

	// Fine antique-gold cartographic graticule lines (15 deg lat, 30 deg lon, Equator, Tropics)
	float cos_lat = max(0.2, cos(radians(lat_deg)));
	float lat_grid = 1.0 - smoothstep(0.0, 0.32, abs(mod(lat_deg + 7.5, 15.0) - 7.5));
	float lon_grid = 1.0 - smoothstep(0.0, 0.36 / cos_lat, abs(mod(lon_deg + 15.0, 30.0) - 15.0));
	float eq_line = 1.0 - smoothstep(0.0, 0.48, abs(lat_deg));
	float tropic_n = 1.0 - smoothstep(0.0, 0.32, abs(lat_deg - 23.44));
	float tropic_s = 1.0 - smoothstep(0.0, 0.32, abs(lat_deg + 23.44));
	float grid_alpha = max(lat_grid, lon_grid) * 0.14 + eq_line * 0.24 + max(tropic_n, tropic_s) * 0.12;
	base_col = mix(base_col, vec3(0.84, 0.66, 0.28), grid_alpha * (1.0 - land_mask * 0.58));

	// Astrolabe brass/gold highlight pulse around selected era
	if (highlight_strength > 0.001) {
		float d_lon = wrap_lon_diff(lon_deg, highlight_uv.x * 360.0 - 180.0);
		float d_lat = lat_deg - (90.0 - highlight_uv.y * 180.0);
		float dist_deg = sqrt(d_lon * d_lon * cos(radians(lat_deg)) * cos(radians(lat_deg)) + d_lat * d_lat);
		float pulse_r = 5.4 + 0.9 * sin(time_sec * 2.6);
		float ring = 1.0 - smoothstep(0.0, 1.15, abs(dist_deg - pulse_r));
		float outer_ring = 1.0 - smoothstep(0.0, 0.85, abs(dist_deg - 8.6));
		float glow = exp(-dist_deg * 0.22);
		base_col += vec3(0.96, 0.78, 0.32) * (ring * 0.62 + outer_ring * 0.28 + glow * 0.18) * highlight_strength;
	}

	// Warm Renaissance candlelight terminator & balanced readability across dark side
	float sun_ndotl = clamp(dot(normalize(NORMAL), normalize(sun_dir)), -1.0, 1.0);
	float twilight = smoothstep(-0.42, 0.45, sun_ndotl);

	ALBEDO = base_col;
	ROUGHNESS = mix(0.58, 0.90, land_mask);
	METALLIC = 0.02;
	SPECULAR = mix(0.22, 0.12, land_mask);
	EMISSION = base_col * mix(0.18, 0.30, twilight);
}
