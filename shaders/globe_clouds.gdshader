shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

uniform float time_sec = 0.0;
uniform float cam_altitude = 4.2;
uniform float cloud_opacity = 0.30;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform vec3 cloud_tint = vec3(0.97, 0.93, 0.84);
uniform vec3 cloud_shadow_tint = vec3(0.30, 0.34, 0.44);
uniform sampler2D cloud_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cloud_tex_enabled = 0.0;
uniform vec3 dest_dir_0 = vec3(0.0, 0.0, 1.0);
uniform vec3 dest_dir_1 = vec3(0.0, 0.0, 1.0);
uniform vec3 dest_dir_2 = vec3(0.0, 0.0, 1.0);
uniform vec3 dest_dir_3 = vec3(0.0, 0.0, 1.0);
uniform vec3 dest_dir_4 = vec3(0.0, 0.0, 1.0);

uniform float dest_unlock_0 = 1.0;
uniform float dest_unlock_1 = 0.0;
uniform float dest_unlock_2 = 0.0;
uniform float dest_unlock_3 = 0.0;
uniform float dest_unlock_4 = 0.0;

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
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise3(p);
		p = p * 2.1 + vec3(4.3, 9.1, 2.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 n = normalize(v_local_pos);
	float lat_deg = degrees(asin(clamp(n.y, -1.0, 1.0)));
	float lon_deg = degrees(atan(n.x, n.z));

	// Global multi-scale planetary cloud formations (large dense weather systems across the entire globe, NOT thin fog):
	//   1) Massive planetary cyclone & frontal cloud decks (low frequency, warped along trade winds)
	//   2) Dense towering 3D cumulus banks (medium frequency, crisp self-shadowing along sun_dir)
	//   3) High-altitude sheared cirrus bands linking major fronts
	float drift_strato = time_sec * 0.012;
	float cs = cos(drift_strato);
	float ss = sin(drift_strato);
	vec3 rot_strato = vec3(n.x * cs - n.z * ss, n.y, n.x * ss + n.z * cs);

	float drift_cum = time_sec * 0.019;
	float cc = cos(drift_cum);
	float sc = sin(drift_cum);
	vec3 rot_cum = vec3(n.x * cc - n.z * sc, n.y, n.x * sc + n.z * cc);

	float drift_cir = time_sec * 0.032;
	float cr = cos(drift_cir);
	float sr = sin(drift_cir);
	vec3 rot_cir = vec3(n.x * cr - n.z * sr, n.y, n.x * sr + n.z * cr);

	vec3 sun_n = normalize(sun_dir);
	// Swirling Coriolis domain warp for realistic orbital cyclone arms & frontal bands
	vec3 swirl_w = vec3(
		fbm3(rot_strato * 1.9 + vec3(2.4, -1.1, 0.7)) - 0.5,
		(fbm3(rot_strato * 1.9 + vec3(-1.3, 3.2, 1.9)) - 0.5) * 0.6,
		fbm3(rot_strato * 1.9 + vec3(0.8, 1.5, -2.7)) - 0.5
	);
	vec3 macro_p = rot_strato * 2.05 + swirl_w * 0.92;
	float macro_deck = fbm3(macro_p);
	float cum_base = fbm3(rot_cum * 3.8 + swirl_w * 0.55 + vec3(1.2, 0.5, 2.8));
	float cum_shadow_s = fbm3((rot_cum + sun_n * 0.105) * 3.8 + swirl_w * 0.55 + vec3(1.2, 0.5, 2.8));
	float cirrus = fbm3(vec3(rot_cir.x * 7.8, rot_cir.y * 3.6, rot_cir.z * 7.8) + swirl_w * 0.65 + vec3(3.1, 1.4, 0.7));

	// Crisp, substantial 3D cumulus cloud formations + extra high-altitude jet-stream cirrostratus filament type
	float drift_jet = time_sec * 0.044;
	float cj = cos(drift_jet);
	float sj = sin(drift_jet);
	vec3 rot_jet = vec3(n.x * cj - n.z * sj, n.y, n.x * sj + n.z * cj);
	float jet_warp = fbm3(rot_jet * 2.6 + vec3(-1.4, 2.2, 0.9));
	float jet_filaments = fbm3(vec3(rot_jet.x * 2.4 + jet_warp * 0.90, rot_jet.y * 16.5 + jet_warp * 1.8, rot_jet.z * 2.4));
	float jet_fiber = fbm3(vec3(rot_jet.x * 4.8 + jet_warp * 1.1, rot_jet.y * 26.0, rot_jet.z * 4.8));
	float jet_stream_band = smoothstep(0.38, 0.58, abs(n.y)) * (1.0 - smoothstep(0.76, 0.94, abs(n.y)));
	float cirrostratus_type = smoothstep(0.58, 0.78, jet_filaments * 0.62 + jet_fiber * 0.38) * jet_stream_band * 0.82;

	float macro_gate = smoothstep(0.36, 0.64, macro_deck);
	float cum_detail = fbm3(rot_cum * 8.4 + swirl_w * 0.4 + vec3(4.7, -1.9, 2.1));
	float cum_sculpt = cum_base * 0.68 + cum_detail * 0.32;
	float cumulus_mask = smoothstep(0.45, 0.68, cum_sculpt * 0.74 + macro_deck * 0.26) * macro_gate;
	float cirrus_mask = smoothstep(0.56, 0.78, cirrus) * 0.52 * smoothstep(0.30, 0.58, macro_deck);
	float breath = 0.96 + 0.04 * sin(time_sec * 0.30 + n.y * 2.2);
	float cloud_shape = clamp(max(cumulus_mask, max(cirrus_mask, cirrostratus_type)) * breath, 0.0, 1.0);

	// Strong 3D volumetric self-shadowing: bright ivory sunlit crests, sculpted cool slate-blue bellies
	float self_shadow = clamp((cum_shadow_s - cum_base) * 4.8 + 0.50, 0.0, 1.0);
	float ridge_relief = smoothstep(0.42, 0.78, cum_sculpt);
	vec3 k_cloud_rgb = vec3(1.0);
	if (cloud_tex_enabled > 0.5) {
		vec2 base_uv = vec2(fract((lon_deg + 180.0) / 360.0), clamp((90.0 - lat_deg) / 180.0, 0.005, 0.995));
		vec2 uv_dx = dFdx(base_uv);
		vec2 uv_dy = dFdy(base_uv);
		uv_dx.x -= round(uv_dx.x);
		uv_dy.x -= round(uv_dy.x);
		vec2 c_uv1 = vec2(fract(base_uv.x - time_sec * 0.0028), base_uv.y);
		vec2 c_uv2 = vec2(fract(base_uv.x - time_sec * 0.0048 + 0.37), clamp(base_uv.y * 0.96 + 0.02, 0.005, 0.995));
		vec4 ks1 = textureGrad(cloud_tex, c_uv1, uv_dx, uv_dy);
		vec4 ks2 = textureGrad(cloud_tex, c_uv2, uv_dx, uv_dy);
		float k_alpha = smoothstep(0.34, 0.72, ks1.a * 0.65 + ks2.a * 0.35);
		k_cloud_rgb = mix(ks2.rgb, ks1.rgb, 0.65);
		cloud_shape = clamp(max(cloud_shape * 0.94, k_alpha * 0.96) * breath, 0.0, 1.0);
	}

	// Keep compact clear windows directly over unlocked campaign pins so markers & Egypt diorama remain crystal clear
	float dc0 = smoothstep(0.992, 0.962, dot(n, normalize(dest_dir_0)));
	float dc1 = smoothstep(0.994, 0.972, dot(n, normalize(dest_dir_1)));
	float dc2 = smoothstep(0.994, 0.972, dot(n, normalize(dest_dir_2)));
	float dc3 = smoothstep(0.994, 0.972, dot(n, normalize(dest_dir_3)));
	float dc4 = smoothstep(0.994, 0.972, dot(n, normalize(dest_dir_4)));

	float clear_mul = mix(1.0, dc0, dest_unlock_0)
		* mix(1.0, dc1, dest_unlock_1)
		* mix(1.0, dc2, dest_unlock_2)
		* mix(1.0, dc3, dest_unlock_3)
		* mix(1.0, dc4, dest_unlock_4);

	float lock_boost = (1.0 - dc0) * (1.0 - dest_unlock_0)
		+ (1.0 - dc1) * (1.0 - dest_unlock_1)
		+ (1.0 - dc2) * (1.0 - dest_unlock_2)
		+ (1.0 - dc3) * (1.0 - dest_unlock_3)
		+ (1.0 - dc4) * (1.0 - dest_unlock_4);
	lock_boost = clamp(lock_boost, 0.0, 1.0);

	float day_lit = smoothstep(-0.32, 0.48, dot(n, sun_n));
	float twilight_rim = exp(-pow((dot(n, sun_n) + 0.06) * 4.5, 2.0));
	vec3 col_top = vec3(1.0, 0.99, 0.96) * k_cloud_rgb * mix(0.86, 1.12, self_shadow * 0.65 + ridge_relief * 0.35);
	vec3 col_belly = vec3(0.42, 0.48, 0.60) * mix(0.55, 1.0, day_lit);
	vec3 col = mix(col_belly, col_top, clamp(day_lit * 0.72 + self_shadow * 0.38, 0.0, 1.0));
	col += vec3(0.96, 0.56, 0.24) * twilight_rim * 0.28 * ridge_relief;
	col = mix(col, vec3(0.99, 0.98, 0.95) * mix(0.65, 1.08, day_lit), clamp(cirrostratus_type * 0.85, 0.0, 0.75));
	col = mix(col, vec3(0.48, 0.44, 0.40), lock_boost * 0.25);

	float core_alpha = smoothstep(0.18, 0.60, cloud_shape) * 0.95 + lock_boost * 0.30;
	ALBEDO = col;
	ALPHA = clamp(core_alpha * clear_mul * mix(0.62, 1.0, day_lit), 0.0, 0.96);
}
