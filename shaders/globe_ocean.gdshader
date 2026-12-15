shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D mask_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D krea_ocean_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_clouds_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float time_sec = 0.0;
uniform float cam_altitude = 4.2;
uniform float solar_pulse = 1.0;
uniform float cloud_shadow_strength = 0.24;
uniform float krea_enabled = 0.0;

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

float sample_ocean_wave(vec3 p_n, float t_sec, float detail_w) {
	vec3 np_a = p_n * 32.0 + vec3(t_sec * 0.22, -t_sec * 0.14, t_sec * 0.18);
	vec3 np_b = p_n * 88.0 - vec3(t_sec * 0.28, t_sec * 0.17, -t_sec * 0.24);
	float h = noise3_w(np_a) * 0.56 + noise3_w(np_b) * 0.34;
	if (detail_w > 0.02) {
		vec3 np_c = p_n * 210.0 + vec3(-t_sec * 0.34, t_sec * 0.23, t_sec * 0.31);
		h += (noise3_w(np_c) - 0.5) * 0.26 * detail_w;
	}
	return h;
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
	vec2 drift_a = vec2(time_sec * 0.0042, -time_sec * 0.0020);
	vec2 drift_b = vec2(-time_sec * 0.0030, time_sec * 0.0036);
	vec2 uv_eq = vec2(frag_uv.x * 16.0, frag_uv.y * 8.0);
	vec2 uv_eq_dx = uv_dx * vec2(16.0, 8.0);
	vec2 uv_eq_dy = uv_dy * vec2(16.0, 8.0);
	vec2 uv_pol = n.xz * 3.6 + vec2(0.5);

	vec3 k_ocn = vec3(0.08, 0.26, 0.46);
	if (krea_enabled > 0.5) {
		vec3 oc_a = mix(textureGrad(krea_ocean_tex, uv_eq + drift_a, uv_eq_dx, uv_eq_dy).rgb, texture(krea_ocean_tex, uv_pol + drift_a).rgb, polar_uv_w);
		vec3 oc_b = mix(textureGrad(krea_ocean_tex, uv_eq * 2.15 + drift_b, uv_eq_dx * 2.15, uv_eq_dy * 2.15).rgb, texture(krea_ocean_tex, uv_pol * 2.15 + drift_b).rgb, polar_uv_w);
		k_ocn = mix(oc_a, oc_b, 0.44);
		if (zoom_detail > 0.02) {
			vec3 oc_c = mix(textureGrad(krea_ocean_tex, uv_eq * 5.2 + drift_a * 1.4, uv_eq_dx * 5.2, uv_eq_dy * 5.2).rgb, texture(krea_ocean_tex, uv_pol * 5.2 + drift_a * 1.4).rgb, polar_uv_w);
			k_ocn = mix(k_ocn, oc_c, zoom_detail * 0.36);
		}
	}

	// Rich Mediterranean turquoise-to-indigo bathymetric gradient
	vec3 abyss_col = mix(vec3(0.038, 0.135, 0.295), k_ocn * vec3(0.66, 0.86, 1.06), 0.72);
	vec3 mid_col = mix(vec3(0.075, 0.285, 0.485), k_ocn * vec3(0.84, 1.04, 1.12), 0.72);
	vec3 shallow_col = mix(vec3(0.145, 0.545, 0.635), k_ocn * vec3(0.98, 1.24, 1.20), 0.62);
	float shelf_detail = (noise3_w(n * 42.0) - 0.5) * 0.14;
	float shelf_t = smoothstep(0.06, 0.92, clamp(shelf + shelf_detail, 0.0, 1.0));
	vec3 water_col = mix(abyss_col, mid_col, smoothstep(0.0, 0.45, shelf_t));
	water_col = mix(water_col, shallow_col, smoothstep(0.40, 1.0, shelf_t));

	// Animated coastal lapping surf ring where raised 3D continents emerge out of the sea
	float coast_band = smoothstep(-0.055, 0.005, sdf) * (1.0 - smoothstep(0.005, 0.045, sdf));
	float surf_wave = sin(sdf * 145.0 - time_sec * 1.75 + lon_deg * 0.35) * 0.5 + 0.5;
	float foam = smoothstep(-0.022, 0.004, sdf) * (0.48 + 0.52 * surf_wave) + coast_band * surf_wave * 0.36;
	water_col = mix(water_col, vec3(0.70, 0.91, 0.92), clamp(foam * 0.66, 0.0, 0.74));

	// Multi-scale sphere-locked ocean swells evaluated along true spherical tangent vectors
	vec3 ref_up = abs(n.y) > 0.994 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec3 t_east = normalize(cross(ref_up, n));
	vec3 t_north = normalize(cross(n, t_east));
	float eps_ang = mix(0.0032, 0.0014, zoom_detail);
	float w_c = sample_ocean_wave(n, time_sec, zoom_detail);
	float w_e = sample_ocean_wave(normalize(n + t_east * eps_ang), time_sec, zoom_detail);
	float w_n = sample_ocean_wave(normalize(n + t_north * eps_ang), time_sec, zoom_detail);
	float slope_s = mix(2.2, 3.6, zoom_detail);
	vec3 wave_n_local = normalize(n + t_east * ((w_c - w_e) * slope_s) + t_north * ((w_c - w_n) * slope_s));
	vec3 wave_n_view = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(wave_n_local, 0.0))).xyz);
	NORMAL = normalize(mix(NORMAL, wave_n_view, 0.88));
	water_col *= mix(0.95, 1.07, clamp(w_c, 0.0, 1.0));

	// Soft Fresnel atmospheric sky sheen at grazing angles without pixel shimmer
	float ndotv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, 3.5);
	water_col = mix(water_col, vec3(0.30, 0.58, 0.84), fres * 0.34);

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
	ROUGHNESS = clamp(mix(0.42, 0.33, zoom_detail) - (w_c - 0.5) * 0.06, 0.28, 0.48);
	METALLIC = 0.04;
	SPECULAR = 0.34;
	EMISSION = water_col * mix(0.09, 0.16, day_factor);
}

void vertex() {
	v_local_pos = VERTEX;
}
