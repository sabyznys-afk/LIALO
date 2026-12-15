shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D mask_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D krea_ocean_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_clouds_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float time_sec = 0.0;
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

	// Polar planar UV blend avoids pinched ocean ripples near +/-90 deg poles
	float polar_uv_w = smoothstep(0.70, 0.90, abs(n.y));
	vec2 drift_a = vec2(time_sec * 0.0045, -time_sec * 0.0022);
	vec2 drift_b = vec2(-time_sec * 0.0032, time_sec * 0.0038);
	vec2 uv_eq = vec2(frag_uv.x * 14.0, frag_uv.y * 7.0);
	vec2 uv_eq_dx = uv_dx * vec2(14.0, 7.0);
	vec2 uv_eq_dy = uv_dy * vec2(14.0, 7.0);
	vec2 uv_pol = n.xz * 3.4 + vec2(0.5);

	vec3 k_ocn = vec3(0.09, 0.28, 0.48);
	if (krea_enabled > 0.5) {
		vec3 oc_a = mix(textureGrad(krea_ocean_tex, uv_eq + drift_a, uv_eq_dx, uv_eq_dy).rgb, texture(krea_ocean_tex, uv_pol + drift_a).rgb, polar_uv_w);
		vec3 oc_b = mix(textureGrad(krea_ocean_tex, uv_eq * 1.85 + drift_b, uv_eq_dx * 1.85, uv_eq_dy * 1.85).rgb, texture(krea_ocean_tex, uv_pol * 1.85 + drift_b).rgb, polar_uv_w);
		k_ocn = mix(oc_a, oc_b, 0.42);
	}

	// Bathymetric depth gradient: sharper deep indigo ocean vs luminous turquoise coastal shelf
	vec3 deep_col = mix(vec3(0.055, 0.175, 0.345), k_ocn * vec3(0.74, 0.92, 1.08), 0.78);
	vec3 shallow_col = mix(vec3(0.145, 0.495, 0.605), k_ocn * vec3(0.98, 1.22, 1.18), 0.64);
	float shelf_detail = noise3_w(n * 38.0) * 0.12;
	vec3 water_col = mix(deep_col, shallow_col, smoothstep(0.08, 0.92, clamp(shelf + shelf_detail, 0.0, 1.0)));

	// Animated coastal lapping surf ring where raised 3D continents emerge out of the sea
	float coast_band = smoothstep(-0.055, 0.005, sdf) * (1.0 - smoothstep(0.005, 0.045, sdf));
	float surf_wave = sin(sdf * 140.0 - time_sec * 1.75 + lon_deg * 0.35) * 0.5 + 0.5;
	float foam = smoothstep(-0.022, 0.004, sdf) * (0.48 + 0.52 * surf_wave) + coast_band * surf_wave * 0.35;
	water_col = mix(water_col, vec3(0.68, 0.89, 0.90), clamp(foam * 0.65, 0.0, 0.72));

	// Organic 3D spherical noise wave gradient (sharper multi-octave crests)
	vec3 np_a = n * 28.0 + vec3(time_sec * 0.28, -time_sec * 0.16, time_sec * 0.22);
	vec3 np_b = n * 64.0 - vec3(time_sec * 0.34, time_sec * 0.21, -time_sec * 0.29);
	float w_c = noise3_w(np_a) * 0.55 + noise3_w(np_b) * 0.45;
	float w_x = noise3_w(np_a + vec3(0.32, 0.0, 0.0)) * 0.55 + noise3_w(np_b + vec3(0.38, 0.0, 0.0)) * 0.45;
	float w_y = noise3_w(np_a + vec3(0.0, 0.32, 0.0)) * 0.55 + noise3_w(np_b + vec3(0.0, 0.38, 0.0)) * 0.45;
	vec3 wave_norm = normalize(vec3((w_c - w_x) * 1.65, (w_c - w_y) * 1.65, 1.0));
	NORMAL_MAP = wave_norm * 0.5 + vec3(0.5);
	NORMAL_MAP_DEPTH = 0.36;

	// Fresnel atmospheric sky sheen at grazing angles
	float ndotv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - ndotv, 3.2);
	water_col = mix(water_col, vec3(0.32, 0.58, 0.82), fres * 0.34);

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
	ROUGHNESS = 0.38;
	METALLIC = 0.04;
	SPECULAR = 0.28;
	EMISSION = water_col * mix(0.09, 0.16, day_factor);
}

void vertex() {
	v_local_pos = VERTEX;
}
