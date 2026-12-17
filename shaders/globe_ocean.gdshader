shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D mask_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D krea_ocean_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_ocean_norm_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_clouds_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float time_sec = 0.0;
uniform float cam_altitude = 4.2;
uniform float solar_pulse = 1.0;
uniform float cloud_shadow_strength = 0.24;
uniform float krea_enabled = 0.0;
uniform float krea_norm_enabled = 0.0;

varying vec3 v_local_pos;

float sample_sdf_bicubic(vec2 uv) {
	vec2 tex_sz = vec2(textureSize(mask_tex, 0));
	vec2 p = uv * tex_sz - 0.5;
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 w = f * f * (3.0 - 2.0 * f);
	vec2 uv00 = (i + vec2(0.5, 0.5)) / tex_sz;
	vec2 uv10 = (i + vec2(1.5, 0.5)) / tex_sz;
	vec2 uv01 = (i + vec2(0.5, 1.5)) / tex_sz;
	vec2 uv11 = (i + vec2(1.5, 1.5)) / tex_sz;
	float s00 = textureLod(mask_tex, vec2(fract(uv00.x), clamp(uv00.y, 0.001, 0.999)), 0.0).r;
	float s10 = textureLod(mask_tex, vec2(fract(uv10.x), clamp(uv10.y, 0.001, 0.999)), 0.0).r;
	float s01 = textureLod(mask_tex, vec2(fract(uv01.x), clamp(uv01.y, 0.001, 0.999)), 0.0).r;
	float s11 = textureLod(mask_tex, vec2(fract(uv11.x), clamp(uv11.y, 0.001, 0.999)), 0.0).r;
	return mix(mix(s00, s10, w.x), mix(s01, s11, w.x), w.y);
}

float hash31_w(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3_w(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31_w(i);
	float n100 = hash31_w(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31_w(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31_w(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31_w(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31_w(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31_w(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31_w(i + vec3(1.0, 1.0, 1.0));
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

// Smooth C2 analytical spherical wave swells (zero cubic lattice pixelation)
float sample_ocean_wave(vec3 p_n, float t_sec, float detail_w) {
	float w1 = sin(dot(p_n, vec3(34.0, 19.0, -23.0)) + t_sec * 0.55) * 0.34;
	float w2 = sin(dot(p_n, vec3(-26.0, 41.0, 31.0)) - t_sec * 0.42) * 0.28;
	float w3 = cos(dot(p_n, vec3(52.0, -44.0, 61.0)) + t_sec * 0.68 + w1 * 0.9) * 0.22;
	float w4 = sin(dot(p_n, vec3(92.0, 74.0, -83.0)) - t_sec * 0.85) * mix(0.08, 0.16, detail_w);
	return clamp(0.50 + (w1 + w2 + w3 + w4) * 0.5, 0.0, 1.0);
}

void fragment() {
	vec3 n = normalize(v_local_pos);
	float lat_deg = degrees(asin(clamp(n.y, -1.0, 1.0)));
	float lon_deg = degrees(atan(n.x, n.z));
	vec2 frag_uv = vec2(fract((lon_deg + 180.0) / 360.0), clamp((90.0 - lat_deg) / 180.0, 0.001, 0.999));

	vec2 uv_dx = dFdx(frag_uv);
	vec2 uv_dy = dFdy(frag_uv);
	uv_dx.x -= round(uv_dx.x);
	uv_dy.x -= round(uv_dy.x);

	vec4 tex_mask = textureGrad(mask_tex, frag_uv, uv_dx, uv_dy);
	float sdf = sample_sdf_bicubic(frag_uv) - 0.5;
	float shelf = tex_mask.b;
	float zoom_detail = clamp(1.0 - (cam_altitude - 1.0) / 4.2, 0.0, 1.0);

	// Polar planar UV blend avoids pinched ocean ripples near +/-90 deg poles
	float polar_uv_w = smoothstep(0.70, 0.90, abs(n.y));
	vec2 drift_a = vec2(time_sec * 0.0028, -time_sec * 0.0014);
	vec2 drift_b = vec2(-time_sec * 0.0020, time_sec * 0.0024);
	vec2 uv_eq = vec2(frag_uv.x * 24.0, frag_uv.y * 12.0);
	vec2 uv_eq_dx = uv_dx * vec2(24.0, 12.0);
	vec2 uv_eq_dy = uv_dy * vec2(24.0, 12.0);
	vec2 uv_pol = n.xz * 5.2 + vec2(0.5);

	vec3 k_ocn = vec3(0.08, 0.26, 0.46);
	vec3 k_nrm = vec3(0.5, 0.5, 1.0);
	if (krea_enabled > 0.5) {
		vec3 oc_a = mix(textureGrad(krea_ocean_tex, uv_eq + drift_a, uv_eq_dx, uv_eq_dy).rgb, texture(krea_ocean_tex, uv_pol + drift_a).rgb, polar_uv_w);
		vec3 oc_b = mix(textureGrad(krea_ocean_tex, uv_eq * 2.4 + drift_b, uv_eq_dx * 2.4, uv_eq_dy * 2.4).rgb, texture(krea_ocean_tex, uv_pol * 2.4 + drift_b).rgb, polar_uv_w);
		k_ocn = mix(oc_a, oc_b, 0.32);
		if (zoom_detail > 0.02) {
			vec3 oc_c = mix(textureGrad(krea_ocean_tex, uv_eq * 4.2 + drift_a * 1.2, uv_eq_dx * 4.2, uv_eq_dy * 4.2).rgb, texture(krea_ocean_tex, uv_pol * 4.2 + drift_a * 1.2).rgb, polar_uv_w);
			k_ocn = mix(k_ocn, oc_c, zoom_detail * 0.28);
		}
		if (krea_norm_enabled > 0.5) {
			vec3 nm_a = mix(textureGrad(krea_ocean_norm_tex, uv_eq + drift_a, uv_eq_dx, uv_eq_dy).xyz, texture(krea_ocean_norm_tex, uv_pol + drift_a).xyz, polar_uv_w);
			k_nrm = nm_a;
		}
	}

	// Crisp matte-satin cartographic bathymetry gradient
	vec3 abyss_col = mix(vec3(0.024, 0.115, 0.265), k_ocn * vec3(0.58, 0.80, 1.04), 0.74);
	vec3 mid_col = mix(vec3(0.055, 0.265, 0.465), k_ocn * vec3(0.82, 1.02, 1.12), 0.74);
	vec3 shallow_col = mix(vec3(0.115, 0.525, 0.615), k_ocn * vec3(0.95, 1.20, 1.16), 0.64);
	float shelf_detail = (noise3_w(n * 38.0) - 0.5) * 0.10;
	float shelf_t = smoothstep(0.08, 0.88, clamp(shelf + shelf_detail, 0.0, 1.0));
	vec3 water_col = mix(abyss_col, mid_col, smoothstep(0.0, 0.42, shelf_t));
	water_col = mix(water_col, shallow_col, smoothstep(0.38, 1.0, shelf_t));

	// Crisp animated coastal surf ring where raised 3D continents emerge out of the sea
	float coast_band = smoothstep(-0.048, 0.004, sdf) * (1.0 - smoothstep(0.004, 0.036, sdf));
	float surf_wave = sin(sdf * 175.0 - time_sec * 1.85 + lon_deg * 0.35) * 0.5 + 0.5;
	float foam = smoothstep(-0.018, 0.003, sdf) * (0.52 + 0.48 * surf_wave) + coast_band * surf_wave * 0.42;
	water_col = mix(water_col, vec3(0.76, 0.94, 0.95), clamp(foam * 0.72, 0.0, 0.80));

	// Refined smooth ocean swells + fine Krea normal micro-grain (zero pixelated noise sparkles)
	vec3 ref_up = abs(n.y) > 0.994 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec3 t_east = normalize(cross(ref_up, n));
	vec3 t_north = normalize(cross(n, t_east));
	float eps_ang = mix(0.0022, 0.0011, zoom_detail);
	float w_c = sample_ocean_wave(n, time_sec, zoom_detail);
	float w_e = sample_ocean_wave(normalize(n + t_east * eps_ang), time_sec, zoom_detail);
	float w_n = sample_ocean_wave(normalize(n + t_north * eps_ang), time_sec, zoom_detail);
	float slope_s = mix(0.42, 0.72, zoom_detail);
	vec3 n_detail = (k_nrm - vec3(0.5, 0.5, 1.0)) * mix(0.28, 0.52, zoom_detail);
	vec3 wave_n_local = normalize(n + t_east * ((w_c - w_e) * slope_s - n_detail.x) + t_north * ((w_c - w_n) * slope_s - n_detail.y));
	vec3 wave_n_view = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(wave_n_local, 0.0))).xyz);
	NORMAL = normalize(mix(NORMAL, wave_n_view, 0.62));
	water_col *= mix(0.95, 1.06, clamp(w_c, 0.0, 1.0));

	// Subtle matte-satin Fresnel sheen & soft directional sun sheen (no harsh pixel highlights)
	float ndotv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, 3.8);
	water_col = mix(water_col, vec3(0.30, 0.58, 0.82), fres * 0.28);
	vec3 h_sun = normalize(normalize(VIEW) + normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(normalize(sun_dir), 0.0))).xyz));
	float glint = pow(max(dot(normalize(NORMAL), h_sun), 0.0), 14.0) * smoothstep(-0.05, 0.35, dot(n, normalize(sun_dir)));
	water_col += vec3(0.98, 0.92, 0.78) * glint * 0.14;

	// Cartographic coordinate grid lightly visible over ocean charts
	float cos_lat = max(0.2, cos(radians(lat_deg)));
	float lat_grid = 1.0 - smoothstep(0.0, 0.22, abs(mod(lat_deg + 7.5, 15.0) - 7.5));
	float lon_grid = 1.0 - smoothstep(0.0, 0.26 / cos_lat, abs(mod(lon_deg + 15.0, 30.0) - 15.0));
	float eq_line = 1.0 - smoothstep(0.0, 0.34, abs(lat_deg));
	float grid_alpha = max(lat_grid, lon_grid) * 0.12 + eq_line * 0.22;
	water_col = mix(water_col, vec3(0.84, 0.66, 0.28), grid_alpha);

	// Synchronized volumetric cloud shadow projection
	if (krea_enabled > 0.5) {
		vec2 sun_off = normalize(sun_dir).xz * 0.012;
		vec2 cuv1 = vec2(fract(frag_uv.x - time_sec * 0.0035 + sun_off.x), clamp(frag_uv.y + sun_off.y, 0.005, 0.995));
		vec2 cuv2 = vec2(fract(frag_uv.x - time_sec * 0.0058 + 0.37 + sun_off.x), clamp(frag_uv.y * 0.96 + 0.02 + sun_off.y, 0.005, 0.995));
		float ka1 = textureGrad(krea_clouds_tex, cuv1, uv_dx, uv_dy).a;
		float ka2 = textureGrad(krea_clouds_tex, cuv2, uv_dx, uv_dy).a;
		float cl_sh = smoothstep(0.18, 0.78, ka1 * 0.68 + ka2 * 0.32) * cloud_shadow_strength;
		water_col *= (1.0 - cl_sh);
	}

	// Sunlit day vs twilight separation matching earth shader
	float sun_ndotl = clamp(dot(n, normalize(sun_dir)), -1.0, 1.0);
	float day_factor = smoothstep(-0.24, 0.48, sun_ndotl);
	float twilight_band = exp(-pow(sun_ndotl * 4.2, 2.0));
	vec3 twilight_tint = mix(vec3(0.56, 0.65, 0.84), vec3(1.0, 0.96, 0.89) * solar_pulse, day_factor);
	water_col *= mix(0.66, 1.06, day_factor) * twilight_tint;
	water_col += vec3(0.92, 0.52, 0.20) * twilight_band * 0.12;

	ALBEDO = water_col;
	ROUGHNESS = clamp(mix(0.56, 0.46, zoom_detail) - (w_c - 0.5) * 0.04, 0.42, 0.62);
	METALLIC = 0.02;
	SPECULAR = 0.22;
	EMISSION = water_col * mix(0.08, 0.14, day_factor);
}

void vertex() {
	v_local_pos = VERTEX;
}
