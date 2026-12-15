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

	// Dual-layer cloud advection matching globe_earth.gdshader cloud shadows
	float drift1 = time_sec * 0.022;
	float c1 = cos(drift1);
	float s1 = sin(drift1);
	vec3 rot1 = vec3(n.x * c1 - n.z * s1, n.y, n.x * s1 + n.z * c1);

	float drift2 = time_sec * 0.036;
	float c2_r = cos(drift2);
	float s2_r = sin(drift2);
	vec3 rot2 = vec3(n.x * c2_r - n.z * s2_r, n.y, n.x * s2_r + n.z * c2_r);

	float bands = fbm3(vec3(rot1.x * 3.4, rot1.y * 5.6, rot1.z * 3.4));
	float cirrus = fbm3(rot2 * 6.8 + vec3(2.1, 0.7, 3.4));
	float breath = 0.94 + 0.06 * sin(time_sec * 0.35 + n.y * 2.5);
	float wisp = smoothstep(0.44, 0.76, bands * 0.64 + cirrus * 0.36) * breath;
	vec3 k_cloud_rgb = vec3(1.0);
	if (cloud_tex_enabled > 0.5) {
		vec2 base_uv = vec2(fract((lon_deg + 180.0) / 360.0), clamp((90.0 - lat_deg) / 180.0, 0.005, 0.995));
		vec2 uv_dx = dFdx(base_uv);
		vec2 uv_dy = dFdy(base_uv);
		uv_dx.x -= round(uv_dx.x);
		uv_dy.x -= round(uv_dy.x);
		vec2 c_uv1 = vec2(fract(base_uv.x - time_sec * 0.0035), base_uv.y);
		vec2 c_uv2 = vec2(fract(base_uv.x - time_sec * 0.0058 + 0.37), clamp(base_uv.y * 0.96 + 0.02, 0.005, 0.995));
		vec4 ks1 = textureGrad(cloud_tex, c_uv1, uv_dx, uv_dy);
		vec4 ks2 = textureGrad(cloud_tex, c_uv2, uv_dx, uv_dy);
		float k_alpha = smoothstep(0.14, 0.84, ks1.a * 0.68 + ks2.a * 0.32);
		k_cloud_rgb = mix(ks2.rgb, ks1.rgb, 0.68);
		wisp = clamp(mix(k_alpha, wisp, 0.22) * breath, 0.0, 1.0);
	}

	// Unlocked destinations clear clouds softly (~10 deg); locked regions keep storm veil
	float dc0 = smoothstep(0.994, 0.960, dot(n, normalize(dest_dir_0)));
	float dc1 = smoothstep(0.994, 0.960, dot(n, normalize(dest_dir_1)));
	float dc2 = smoothstep(0.994, 0.960, dot(n, normalize(dest_dir_2)));
	float dc3 = smoothstep(0.994, 0.960, dot(n, normalize(dest_dir_3)));
	float dc4 = smoothstep(0.994, 0.960, dot(n, normalize(dest_dir_4)));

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

	// Continuous post-game frontier cloud veil (warped bounds: Sub-Saharan Africa, Asia, S. America, Australia)
	float sahara_cut = mix(3.5, 1.5, smoothstep(18.0, 28.0, lon_deg));
	float africa_veil = smoothstep(sahara_cut + 3.0, sahara_cut - 4.0, lat_deg) * smoothstep(-44.0, -32.0, lat_deg)
		* smoothstep(-24.0, -14.0, lon_deg) * (1.0 - smoothstep(46.0, 56.0, lon_deg));
	float asia_veil = smoothstep(49.0, 58.0, lon_deg) * (1.0 - smoothstep(166.0, 178.0, lon_deg))
		* smoothstep(-18.0, -6.0, lat_deg) * (1.0 - smoothstep(70.0, 80.0, lat_deg));
	float samerica_veil = smoothstep(-2.0, -9.0, lat_deg) * smoothstep(-60.0, -48.0, lat_deg)
		* smoothstep(-90.0, -78.0, lon_deg) * (1.0 - smoothstep(-34.0, -24.0, lon_deg));
	float australia_veil = smoothstep(-14.0, -21.0, lat_deg) * smoothstep(-50.0, -40.0, lat_deg)
		* smoothstep(100.0, 110.0, lon_deg) * (1.0 - smoothstep(162.0, 174.0, lon_deg));
	float frontier_veil = clamp(max(max(africa_veil, asia_veil), max(samerica_veil, australia_veil)), 0.0, 1.0);

	float polar_fade = 1.0 - smoothstep(0.75, 0.95, abs(n.y)) * 0.55;
	float day_lit = smoothstep(-0.30, 0.55, dot(n, normalize(sun_dir)));
	vec3 col = mix(cloud_shadow_tint, cloud_tint * k_cloud_rgb, 0.28 + 0.72 * day_lit);
	col = mix(col, vec3(0.46, 0.42, 0.38), lock_boost * 0.36);
	col = mix(col, mix(cloud_shadow_tint * 1.10, cloud_tint, 0.56 + 0.40 * day_lit), frontier_veil * 0.65);

	float close_mist = 1.0 - smoothstep(1.35, 3.60, cam_altitude);
	float mist_opacity = mix(0.025, cloud_opacity * 0.72, close_mist);
	float veil_swirl = smoothstep(0.18, 0.68, bands * 0.56 + cirrus * 0.44);
	float veil_alpha = frontier_veil * (0.54 + 0.34 * veil_swirl) * breath;
	float alpha_base = max(wisp * mist_opacity, max(lock_boost * (0.18 + 0.14 * bands), veil_alpha));
	ALBEDO = col;
	ALPHA = clamp(alpha_base * clear_mul * polar_fade * mix(0.64, 1.0, day_lit), 0.0, 0.86);
}
