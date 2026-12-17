shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float time_sec = 0.0;
uniform float globe_radius = 27.0;
uniform float continent_lift = 0.110;
uniform float ocean_sink = 0.080;
uniform float relief_height = 0.720;
uniform float normal_depth = 1.65;
uniform float cloud_shadow_strength = 0.24;
uniform float cam_altitude = 3.0;
uniform float solar_pulse = 1.0;
uniform vec2 highlight_uv = vec2(0.585, 0.351);
uniform float highlight_strength = 0.0;

uniform sampler2D country_lut_tex : filter_nearest, repeat_enable;
uniform float country_lut_enabled = 0.0;
uniform float border_visibility = 0.0;
uniform float selected_country_id = 0.0;
uniform float hovered_country_id = 0.0;
uniform sampler2D regional_albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D regional_elev_tex : filter_linear_mipmap, repeat_disable;
uniform vec4 regional_bounds = vec4(0.0, 0.0, 1.0, 1.0);
uniform float regional_blend = 0.0;
uniform float local_patch_suppress = 0.0;

uniform sampler2D krea_mountain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_desert_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_forest_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_polar_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D krea_clouds_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float krea_enabled = 0.0;
uniform sampler2D krea_detail_normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float krea_normal_enabled = 0.0;
uniform sampler2D krea_height_ao_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float krea_pom_enabled = 0.0;
uniform sampler2D river_mask_tex : filter_linear_mipmap, repeat_enable;
uniform float river_mask_enabled = 0.0;

varying vec3 v_local_pos;
varying vec3 v_geom_normal;

float wrap_lon_diff(float a, float b) {
	return mod(a - b + 540.0, 360.0) - 180.0;
}

float hash31_s(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3_s(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31_s(i);
	float n100 = hash31_s(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31_s(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31_s(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31_s(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31_s(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31_s(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31_s(i + vec3(1.0, 1.0, 1.0));
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

float sample_earth_disp(vec2 uv) {
	vec2 uvw = vec2(fract(uv.x), clamp(uv.y, 0.002, 0.998));
	vec4 vm = textureLod(mask_tex, uvw, 0.0);
	// Sea level (0.0) sits right on the shoreline (vm.r = 0.50); coastal skirt slopes smoothly
	// below OceanSphere (R = globe_radius) so islands & peninsulas never float from any angle.
	float skirt = mix(-0.095, 0.0, smoothstep(0.32, 0.50, vm.r));
	float inland = smoothstep(0.50, 0.70, vm.r) * 0.095;
	float mtn = pow(clamp(vm.g, 0.0, 1.0), 0.85) * 0.720 * smoothstep(0.54, 0.72, vm.r);
	return skirt + inland + mtn;
}

void vertex() {
	v_local_pos = VERTEX;
	vec3 vn = normalize(VERTEX);
	float v_lat = degrees(asin(clamp(vn.y, -1.0, 1.0)));
	float v_lon = degrees(atan(vn.x, vn.z));
	vec2 v_uv = vec2(fract((v_lon + 180.0) / 360.0), clamp((90.0 - v_lat) / 180.0, 0.002, 0.998));

	float suppress = 0.0;
	if (local_patch_suppress > 0.01 && regional_blend > 0.01) {
		float raw_lspan = regional_bounds.z - regional_bounds.x;
		float lspan = raw_lspan > 0.001 ? raw_lspan : (raw_lspan < -0.001 ? raw_lspan + 360.0 : 0.0);
		float latspan = regional_bounds.w - regional_bounds.y;
		if (lspan > 0.001 && latspan > 0.001) {
			float lcenter = regional_bounds.x + lspan * 0.5;
			float ru = (wrap_lon_diff(v_lon, lcenter) / lspan) + 0.5;
			float rv = (regional_bounds.w - v_lat) / latspan;
			float bx = smoothstep(0.0, 0.14, ru) * (1.0 - smoothstep(0.86, 1.0, ru));
			float by = smoothstep(0.0, 0.14, rv) * (1.0 - smoothstep(0.86, 1.0, rv));
			suppress = clamp(local_patch_suppress * bx * by, 0.0, 1.0);
		}
	}

	float disp = sample_earth_disp(v_uv) * (1.0 - suppress);
	float r_here = globe_radius + disp;
	vec3 up_cross = cross(vec3(0.0, 1.0, 0.0), vn);
	vec3 e_t = length(up_cross) < 0.001 ? vec3(1.0, 0.0, 0.0) : normalize(up_cross);
	vec3 n_t = normalize(cross(vn, e_t));
	float du = 1.0 / 320.0;
	float dv = 1.0 / 160.0;
	float d_e = sample_earth_disp(v_uv + vec2(du, 0.0)) * (1.0 - suppress);
	float d_w = sample_earth_disp(v_uv - vec2(du, 0.0)) * (1.0 - suppress);
	float d_n = sample_earth_disp(v_uv - vec2(0.0, dv)) * (1.0 - suppress);
	float d_s = sample_earth_disp(v_uv + vec2(0.0, dv)) * (1.0 - suppress);
	float step_x = max(0.05, cos(radians(v_lat)) * 6.28318 * r_here * du);
	float step_y = 3.14159 * r_here * dv;
	vec3 perturbed = normalize(vn + e_t * ((d_w - d_e) / (2.0 * step_x)) * 1.45 + n_t * ((d_s - d_n) / (2.0 * step_y)) * 1.45);
	NORMAL = mix(vn, perturbed, 1.0 - smoothstep(82.0, 89.0, abs(v_lat)));
	v_geom_normal = NORMAL;
	VERTEX += vn * disp;
}

float sample_sdf_bicubic(vec2 uv) {
	vec2 tex_sz = vec2(textureSize(mask_tex, 0));
	vec2 p = uv * tex_sz - 0.5;
	vec2 i = floor(p);
	vec2 f = p - i;
	// Smooth cubic Hermite weights eliminate linear/square grid interpolation artifacts on diagonal coasts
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
	vec4 tex_mask = textureGrad(mask_tex, frag_uv, uv_dx, uv_dy);
	vec3 tex_norm = textureGrad(normal_tex, frag_uv, uv_dx, uv_dy).rgb;

	// Zoom-invariant smooth cubic Signed Distance Field (SDF) 4K coastline cutout + refined sepia shore contour
	float sdf = sample_sdf_bicubic(frag_uv) - 0.5;
	float fw = max(fwidth(sdf), 0.0055);
	if (sdf < -fw * 1.8) {
		discard;
	}
	float land_mask = smoothstep(-fw * 0.65, fw * 0.65, sdf);
	float coast_ink = (1.0 - smoothstep(fw * 0.25, fw * 1.15, abs(sdf))) * 0.44;
	float shore_foam = smoothstep(-fw * 3.2, -fw * 0.25, sdf) * (1.0 - land_mask) * 0.16;

	float elev = tex_mask.g;
	float shelf = tex_mask.b;
	float moisture = tex_mask.a;

	float zoom_detail = clamp(1.0 - (cam_altitude - 0.8) / 4.8, 0.0, 1.0);
	float polar_uv_w = smoothstep(0.70, 0.90, abs(n.y));
	vec2 uv_eq = vec2(frag_uv.x * 16.0, frag_uv.y * 8.0);
	vec2 uv_eq_dx = uv_dx * vec2(16.0, 8.0);
	vec2 uv_eq_dy = uv_dy * vec2(16.0, 8.0);
	vec2 uv_pol = n.xz * 3.8 + vec2(0.5);

	float w_pol = smoothstep(56.0, 72.0, abs(lat_deg));
	float africa_sahara_zone = smoothstep(10.0, 18.0, lat_deg) * (1.0 - smoothstep(32.0, 38.0, lat_deg)) * smoothstep(-22.0, -12.0, lon_deg) * (1.0 - smoothstep(52.0, 62.0, lon_deg));
	float w_mtn = smoothstep(0.22, 0.58, elev) * (1.0 - w_pol * 0.55);
	float w_des = clamp(max(smoothstep(0.48, 0.16, moisture), africa_sahara_zone * 0.92) * (1.0 - smoothstep(33.0, 48.0, abs(lat_deg))) * (1.0 - w_mtn * 0.65) * (1.0 - w_pol), 0.0, 1.0);
	float w_for = max(0.0, 1.0 - w_pol - w_mtn - w_des);
	float w_sum = max(0.001, w_pol + w_mtn + w_des + w_for);
	vec3 h_weights = vec3(w_mtn + w_pol * 0.5, w_des, w_for + w_pol * 0.5) / w_sum;

	// 5-Step Steep Parallax Occlusion Mapping (POM) + 2-Step Self-Shadowing on continental relief
	vec2 pom_uv_eq = uv_eq;
	float cavity_ao = 1.0;
	float pom_shadow = 1.0;
	if (krea_pom_enabled > 0.5 && land_mask > 0.02 && polar_uv_w < 0.85 && local_patch_suppress < 0.5) {
		// Constant POM depth prevents terrain/dune morphing or UV sliding during camera zoom
		float pom_depth = 0.026 * (1.0 - polar_uv_w);
		vec3 v_ts = normalize(vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), max(0.22, abs(dot(VIEW, NORMAL)))));
		vec2 p_dir = (v_ts.xy / v_ts.z) * pom_depth;
		float step_l = 1.0 / 5.0;
		vec2 d_uv = p_dir * step_l;
		vec2 cur_uv = uv_eq;
		float cur_l = 1.0;
		float cur_h = dot(textureGrad(krea_height_ao_tex, cur_uv, uv_eq_dx, uv_eq_dy).rgb, h_weights);
		vec2 prev_uv = cur_uv;
		float prev_h = cur_h;
		float prev_l = cur_l;
		for (int s = 0; s < 5; s++) {
			if (cur_h >= cur_l) {
				break;
			}
			prev_uv = cur_uv;
			prev_h = cur_h;
			prev_l = cur_l;
			cur_uv -= d_uv;
			cur_l -= step_l;
			cur_h = dot(textureGrad(krea_height_ao_tex, cur_uv, uv_eq_dx, uv_eq_dy).rgb, h_weights);
		}
		float d_after = cur_h - cur_l;
		float d_before = prev_h - prev_l;
		float frac_w = clamp(d_after / min(-0.0005, d_after - d_before), 0.0, 1.0);
		pom_uv_eq = mix(cur_uv, prev_uv, frac_w);
		float hit_h = mix(cur_h, prev_h, frac_w);
		vec4 ha_hit = textureGrad(krea_height_ao_tex, pom_uv_eq, uv_eq_dx, uv_eq_dy);
		cavity_ao = mix(1.0, ha_hit.a, land_mask * 0.78);

		// 2-step heightfield soft self-shadow toward sunlight
		vec3 sun_v = normalize((VIEW_MATRIX * vec4(normalize(sun_dir), 0.0)).xyz);
		vec3 l_ts = normalize(vec3(dot(sun_v, TANGENT), dot(sun_v, BINORMAL), max(0.24, dot(sun_v, NORMAL))));
		vec2 l_step_uv = (l_ts.xy / l_ts.z) * pom_depth * 0.42;
		float l_step_h = 0.42 * (1.0 - hit_h);
		float occ = 0.0;
		for (int ls = 1; ls <= 2; ls++) {
			float s_h = dot(textureGrad(krea_height_ao_tex, pom_uv_eq + l_step_uv * float(ls), uv_eq_dx, uv_eq_dy).rgb, h_weights);
			float r_h = hit_h + l_step_h * float(ls);
			occ = max(occ, clamp((s_h - r_h) * 2.8, 0.0, 1.0));
		}
		pom_shadow = mix(1.0, 0.62, occ * land_mask);
	}

	if (krea_normal_enabled > 0.5) {
		vec3 kn_mac = mix(textureGrad(krea_detail_normal_tex, pom_uv_eq, uv_eq_dx, uv_eq_dy).rgb, texture(krea_detail_normal_tex, uv_pol).rgb, polar_uv_w);
		vec3 kn_mic = textureGrad(krea_detail_normal_tex, pom_uv_eq * 2.75, uv_eq_dx * 2.75, uv_eq_dy * 2.75).rgb;
		vec3 kn_mix = mix(kn_mac, kn_mic, 0.30 + 0.10 * zoom_detail);
		if (zoom_detail > 0.02 && polar_uv_w < 0.85) {
			vec3 kn_zoom = textureGrad(krea_detail_normal_tex, pom_uv_eq * 7.2, uv_eq_dx * 7.2, uv_eq_dy * 7.2).rgb;
			kn_mix = mix(kn_mix, kn_zoom, zoom_detail * 0.38);
		}
		vec3 n_base = normalize(tex_norm * 2.0 - vec3(1.0));
		vec3 n_krea = normalize(kn_mix * 2.0 - vec3(1.0));
		tex_norm = normalize(mix(n_base, normalize(n_base + n_krea * (0.90 + 0.25 * zoom_detail)), 0.78)) * 0.5 + vec3(0.5);
	}
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), tex_norm, clamp(land_mask, 0.0, 1.0));
	NORMAL_MAP_DEPTH = mix(0.10, normal_depth * (1.08 + 0.32 * zoom_detail), land_mask);

	// Raking hillshade contrast from tangent normal X/Y (crisp orbital relief without muddy valleys)
	vec2 slope_xy = (tex_norm.xy - vec2(0.5)) * 2.0;
	float hill_shade = clamp(dot(normalize(vec3(slope_xy * 1.62, 1.0)), normalize(vec3(-0.55, 0.45, 0.72))), 0.48, 1.38);
	float cliff_w = smoothstep(0.08, 0.32, 1.0 - clamp(dot(normalize(v_geom_normal), n), 0.0, 1.0));
	float rock_strata = noise3_s(n * 210.0) * 0.65 + noise3_s(n * 480.0) * 0.35;

	vec3 base_col = tex_albedo * mix(1.0, hill_shade, land_mask * (0.28 + 0.48 * smoothstep(0.14, 0.82, elev)));

	// Krea-generated painterly Renaissance biome textures (POM-shifted & seam-free)
	vec3 k_land_detail = vec3(1.0);
	if (krea_enabled > 0.5) {
		float micro_w = 0.28 + 0.08 * zoom_detail;

		vec3 k_mtn_raw = mix(
			mix(textureGrad(krea_mountain_tex, pom_uv_eq, uv_eq_dx, uv_eq_dy).rgb, texture(krea_mountain_tex, uv_pol).rgb, polar_uv_w),
			textureGrad(krea_mountain_tex, pom_uv_eq * 2.75, uv_eq_dx * 2.75, uv_eq_dy * 2.75).rgb,
			micro_w
		);
		if (zoom_detail > 0.02 && polar_uv_w < 0.85) {
			vec3 k_mtn_zoom = textureGrad(krea_mountain_tex, pom_uv_eq * 7.2, uv_eq_dx * 7.2, uv_eq_dy * 7.2).rgb;
			k_mtn_raw = mix(k_mtn_raw, k_mtn_zoom, zoom_detail * 0.38);
		}
		// Distinct weathered granite/slate mountains + crisp slope-aware snowline crests
		vec3 k_mtn_rock = k_mtn_raw * vec3(0.74, 0.72, 0.78) * mix(0.86, 1.14, rock_strata);
		float snow_alt = elev + (rock_strata - 0.5) * 0.14 - cliff_w * 0.24;
		float snow_w = smoothstep(0.50, 0.74, snow_alt) * (1.0 - cliff_w * 0.55);
		vec3 k_mtn = mix(k_mtn_rock, vec3(0.93, 0.95, 0.98), snow_w * 0.76);

		vec3 k_des_raw = mix(
			mix(textureGrad(krea_desert_tex, pom_uv_eq, uv_eq_dx, uv_eq_dy).rgb, texture(krea_desert_tex, uv_pol).rgb, polar_uv_w),
			textureGrad(krea_desert_tex, pom_uv_eq * 2.75, uv_eq_dx * 2.75, uv_eq_dy * 2.75).rgb,
			micro_w
		);
		if (zoom_detail > 0.02 && polar_uv_w < 0.85) {
			vec3 k_des_zoom = textureGrad(krea_desert_tex, pom_uv_eq * 6.8, uv_eq_dx * 6.8, uv_eq_dy * 6.8).rgb;
			k_des_raw = mix(k_des_raw, k_des_zoom, zoom_detail * 0.32);
		}
		// Luminous warm Saharan champagne-gold sand dunes + crisp wind ridges so Africa reads sandy
		vec3 k_des = clamp(k_des_raw * vec3(1.44, 1.26, 0.86) + vec3(0.13, 0.09, 0.02), vec3(0.0), vec3(1.0));
		float dune_warp = noise3_s(n * 32.0) * 3.1;
		float dune_crest = 0.5 + 0.5 * sin(dot(n, vec3(120.0, 46.0, 82.0)) + dune_warp);
		float dune_fine = 0.5 + 0.5 * sin(dot(n, vec3(280.0, -90.0, 195.0)) + dune_warp * 1.8);
		k_des *= mix(0.86, 1.15, dune_crest * 0.72 + dune_fine * 0.28);
		k_des = mix(k_des, vec3(0.92, 0.77, 0.48), africa_sahara_zone * 0.22);
		// Desert limestone/terracotta bedrock for arid mountain ridges (e.g. Sinai / Red Sea Hills)
		vec3 k_des_ridge = vec3(0.64, 0.34, 0.21) * (0.72 + 0.50 * k_mtn_raw.r);
		k_mtn = mix(k_mtn, k_des_ridge, smoothstep(0.25, 0.75, w_des) * 0.72);

		vec3 k_for = mix(
			mix(textureGrad(krea_forest_tex, pom_uv_eq, uv_eq_dx, uv_eq_dy).rgb, texture(krea_forest_tex, uv_pol).rgb, polar_uv_w),
			textureGrad(krea_forest_tex, pom_uv_eq * 2.75, uv_eq_dx * 2.75, uv_eq_dy * 2.75).rgb,
			micro_w
		);
		if (zoom_detail > 0.02 && polar_uv_w < 0.85) {
			vec3 k_for_zoom = textureGrad(krea_forest_tex, pom_uv_eq * 6.8, uv_eq_dx * 6.8, uv_eq_dy * 6.8).rgb;
			k_for = mix(k_for, k_for_zoom, zoom_detail * 0.34);
		}
		vec3 k_pol = texture(krea_polar_tex, uv_pol).rgb;

		k_land_detail = (k_pol * w_pol + k_mtn * w_mtn + k_des * w_des + k_for * w_for) / w_sum;
		// Steep 3D coastal & mountain cliff faces reveal craggy rock or warm desert terracotta strata
		vec3 cliff_rock = mix(k_mtn * vec3(0.84, 0.80, 0.78), vec3(0.64, 0.35, 0.22), smoothstep(0.20, 0.72, w_des));
		k_land_detail = mix(k_land_detail, cliff_rock, cliff_w * 0.76 * (1.0 - w_pol * 0.65));

		// Lush emerald-sage fertile river ribbons inside desert belts (aligned directly to warped mask_tex moisture)
		float river_oasis_w = smoothstep(0.45, 0.85, moisture) * smoothstep(0.18, 0.68, w_des);
		k_land_detail = mix(k_land_detail, vec3(0.22, 0.48, 0.24), clamp(river_oasis_w * 0.78 * land_mask, 0.0, 0.78));

		vec3 k_land_shaded = mix(k_land_detail * hill_shade, base_col * (0.56 + 0.96 * k_land_detail), 0.24);
		base_col = mix(base_col, k_land_shaded, land_mask * 0.88);
	}
	base_col *= mix(1.0, cavity_ao * pom_shadow, 0.75);
	base_col = mix(base_col, mix(vec3(0.32, 0.29, 0.26), vec3(0.48, 0.26, 0.17), smoothstep(0.20, 0.70, w_des)), cliff_w * 0.10 * land_mask);

	// Sphere-locked micro-topography & subtle parchment grain (consistent across zoom)
	float grain = noise3_s(n * 85.0);
	base_col *= mix(1.0, 0.94 + 0.12 * grain, land_mask * 0.42);

	// Level 2+ Feathered Regional LOD Tile Blend with micro-hillshade from elevation gradients
	if (regional_blend > 0.01) {
		float raw_lon_span = regional_bounds.z - regional_bounds.x;
		float lon_span = raw_lon_span > 0.001 ? raw_lon_span : (raw_lon_span < -0.001 ? raw_lon_span + 360.0 : 0.0);
		float lat_span = regional_bounds.w - regional_bounds.y;
		if (lon_span > 0.001 && lat_span > 0.001) {
			float lon_center = regional_bounds.x + lon_span * 0.5;
			float d_lon_reg = wrap_lon_diff(lon_deg, lon_center);
			float reg_u = (d_lon_reg / lon_span) + 0.5;
			float reg_v = (regional_bounds.w - lat_deg) / lat_span;
			float mx = smoothstep(0.0, 0.10, reg_u) * (1.0 - smoothstep(0.90, 1.0, reg_u));
			float my = smoothstep(0.0, 0.10, reg_v) * (1.0 - smoothstep(0.90, 1.0, reg_v));
			float edge_m = mx * my;
			if (edge_m > 0.001) {
				vec2 reg_uv = clamp(vec2(reg_u, reg_v), vec2(0.0), vec2(1.0));
				vec3 reg_alb = texture(regional_albedo_tex, reg_uv).rgb;
				vec2 elev_sz = max(vec2(textureSize(regional_elev_tex, 0)), vec2(1.0));
				vec2 e_step = 1.0 / elev_sz;
				float e_l = texture(regional_elev_tex, clamp(reg_uv - vec2(e_step.x, 0.0), vec2(0.0), vec2(1.0))).r;
				float e_r = texture(regional_elev_tex, clamp(reg_uv + vec2(e_step.x, 0.0), vec2(0.0), vec2(1.0))).r;
				float e_u = texture(regional_elev_tex, clamp(reg_uv - vec2(0.0, e_step.y), vec2(0.0), vec2(1.0))).r;
				float e_d = texture(regional_elev_tex, clamp(reg_uv + vec2(0.0, e_step.y), vec2(0.0), vec2(1.0))).r;
				vec3 reg_n = normalize(vec3((e_l - e_r) * 3.4, (e_u - e_d) * 3.4, 1.0));
				float reg_hill = clamp(dot(reg_n, normalize(vec3(-0.55, 0.45, 0.72))), 0.42, 1.24);
				vec3 reg_col = reg_alb * mix(1.0, reg_hill, land_mask * 0.55);
				if (krea_enabled > 0.5) {
					vec3 k_lit = k_land_detail * hill_shade;
					reg_col = mix(reg_col * (0.58 + 0.92 * k_land_detail), k_lit, clamp(0.42 + 0.36 * w_des, 0.0, 0.82) * land_mask);
				}
				base_col = mix(base_col, reg_col, clamp(regional_blend * edge_m, 0.0, 1.0));
			}
		}
	}

	// Crisp coastal ink contour & foam transition where terrain meets OceanSphere
	base_col = mix(base_col, vec3(0.08, 0.19, 0.26), (1.0 - land_mask) * 0.65);
	base_col = mix(base_col, vec3(0.22, 0.16, 0.10), coast_ink * 0.48);
	base_col = mix(base_col, vec3(0.56, 0.86, 0.86), shore_foam);

	// Real Carved Animated Rivers (valley slope carving, lush desert alluvial banks, real specular flowing water)
	float river_water_w = 0.0;
	if (river_mask_enabled > 0.5 && land_mask > 0.25) {
		vec4 rm_c = textureGrad(river_mask_tex, frag_uv, uv_dx, uv_dy);
		vec2 rm_step = vec2(1.0 / 2048.0, 1.0 / 1024.0);
		float val_r = textureGrad(river_mask_tex, vec2(fract(frag_uv.x + rm_step.x), frag_uv.y), uv_dx, uv_dy).g;
		float val_l = textureGrad(river_mask_tex, vec2(fract(frag_uv.x - rm_step.x), frag_uv.y), uv_dx, uv_dy).g;
		float val_d = textureGrad(river_mask_tex, vec2(frag_uv.x, clamp(frag_uv.y + rm_step.y, 0.001, 0.999)), uv_dx, uv_dy).g;
		float val_u = textureGrad(river_mask_tex, vec2(frag_uv.x, clamp(frag_uv.y - rm_step.y, 0.001, 0.999)), uv_dx, uv_dy).g;

		float valley_w = smoothstep(0.08, 0.72, rm_c.g) * land_mask;
		float river_edge = clamp(rm_c.r * 1.25, 0.0, 1.0);
		river_water_w = smoothstep(0.16, 0.52, river_edge) * land_mask;

		// Carve river valley walls into fragment normal map so rivers sit inside sunlit gullies
		vec2 val_grad = vec2(val_l - val_r, val_u - val_d) * 3.8;
		vec3 n_val = normalize(NORMAL_MAP * 2.0 - vec3(1.0) + vec3(val_grad, 0.0));
		NORMAL_MAP = mix(NORMAL_MAP, n_val * 0.5 + vec3(0.5), clamp(valley_w * 0.85, 0.0, 0.85) * (1.0 - river_water_w));

		// Lush verdant riverbank floodplains especially visible along the Nile in Africa
		float bank_green = valley_w * (1.0 - river_water_w) * mix(0.24, 0.76, w_des);
		base_col = mix(base_col, vec3(0.24, 0.50, 0.22), clamp(bank_green, 0.0, 0.78));

		// Real flowing river water shader (directional flow along encoded BA tangent + sun shimmer)
		if (river_water_w > 0.01) {
			vec2 f_dir = rm_c.ba * 2.0 - vec2(1.0);
			float f_len = length(f_dir);
			vec2 flow_v = f_len > 0.05 ? (f_dir / f_len) : vec2(0.0, -1.0);
			float flow_phase = dot(frag_uv * vec2(1800.0, 900.0), flow_v) - time_sec * 4.2;
			float rip_a = sin(flow_phase + noise3_s(n * 420.0) * 3.5);
			float rip_b = noise3_s(n * 680.0 - vec3(flow_v.x, 0.0, flow_v.y) * time_sec * 0.9);
			float ndotv_r = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
			float fres_r = pow(1.0 - ndotv_r, 3.0);
			vec3 r_deep = vec3(0.06, 0.34, 0.52);
			vec3 r_shallow = vec3(0.14, 0.58, 0.66);
			vec3 r_col = mix(r_shallow, r_deep, clamp(rm_c.r, 0.0, 1.0));
			r_col *= (0.90 + 0.16 * rip_a * 0.5 + 0.14 * rip_b);
			r_col = mix(r_col, vec3(0.46, 0.74, 0.92), fres_r * 0.42);
			r_col += vec3(0.95, 0.88, 0.68) * smoothstep(0.65, 0.96, rip_b) * 0.16;
			// Crisp carved bank shadow line separating terrain & real river water
			float bank_line = smoothstep(0.10, 0.24, river_edge) * (1.0 - smoothstep(0.28, 0.48, river_edge));
			base_col = mix(base_col, vec3(0.09, 0.12, 0.08), bank_line * 0.45 * land_mask);
			base_col = mix(base_col, r_col, river_water_w);
		}
	}

	// Synchronized dual-layer cloud shadow projection from globe_clouds.gdshader
	float cl_shadow = 0.0;
	if (krea_enabled > 0.5) {
		vec2 sun_off = normalize(sun_dir).xz * 0.012;
		vec2 cuv1 = vec2(fract(frag_uv.x - time_sec * 0.0035 + sun_off.x), clamp(frag_uv.y + sun_off.y, 0.005, 0.995));
		vec2 cuv2 = vec2(fract(frag_uv.x - time_sec * 0.0058 + 0.37 + sun_off.x), clamp(frag_uv.y * 0.96 + 0.02 + sun_off.y, 0.005, 0.995));
		float ka1 = textureGrad(krea_clouds_tex, cuv1, uv_dx, uv_dy).a;
		float ka2 = textureGrad(krea_clouds_tex, cuv2, uv_dx, uv_dy).a;
		cl_shadow = smoothstep(0.18, 0.78, ka1 * 0.68 + ka2 * 0.32) * cloud_shadow_strength;
	} else {
		float drift1 = time_sec * 0.022;
		float dc1 = cos(drift1);
		float ds1 = sin(drift1);
		vec3 rot1 = vec3(n.x * dc1 - n.z * ds1, n.y, n.x * ds1 + n.z * dc1);
		float cl1 = noise3_s(vec3(rot1.x * 3.4, rot1.y * 5.6, rot1.z * 3.4) + normalize(sun_dir) * 0.07);
		float drift2 = time_sec * 0.036;
		float dc2 = cos(drift2);
		float ds2 = sin(drift2);
		vec3 rot2 = vec3(n.x * dc2 - n.z * ds2, n.y, n.x * ds2 + n.z * dc2);
		float cl2 = noise3_s(rot2 * 6.8 + vec3(2.1, 0.7, 3.4) + normalize(sun_dir) * 0.09);
		cl_shadow = smoothstep(0.48, 0.76, mix(cl1, cl2, 0.38)) * cloud_shadow_strength;
	}
	base_col *= (1.0 - cl_shadow);

	// Fine Renaissance woodcut cross-hatching on shaded elevated mountain flanks (no giant diamond bands)
	float hatch_freq = mix(38.0, 62.0, zoom_detail);
	float hatch_a = abs(sin((lat_deg + lon_deg) * hatch_freq));
	float hatch_b = abs(sin((lat_deg - lon_deg) * hatch_freq));
	float hatch = smoothstep(0.88, 0.988, max(hatch_a, hatch_b));
	float shade_w = clamp(1.16 - hill_shade, 0.0, 1.0);
	base_col = mix(base_col, vec3(0.08, 0.055, 0.035), hatch * land_mask * smoothstep(0.32, 0.84, elev) * (0.06 + 0.12 * shade_w));

	// Warm sunlit sandy/limestone shore transition & crisp sepia ink coastline contour
	float beach_band = smoothstep(0.0, 0.008, sdf) * (1.0 - smoothstep(0.008, 0.032, sdf)) * (1.0 - w_pol);
	base_col = mix(base_col, vec3(0.84, 0.76, 0.58), beach_band * 0.28 * land_mask);
	base_col = mix(base_col, vec3(0.11, 0.08, 0.05), coast_ink);

	// Country ID LUT decoding, smooth anti-aliased sepia borders & antique-gold selection/hover highlights
	if (country_lut_enabled > 0.5) {
		vec2 lut_sz = max(vec2(textureSize(country_lut_tex, 0)), vec2(1.0));
		vec2 p_lut = frag_uv * lut_sz - 0.5;
		vec2 i_lut = floor(p_lut);
		vec2 f_lut = p_lut - i_lut;
		vec2 w_lut = f_lut * f_lut * (3.0 - 2.0 * f_lut);
		vec2 uv00 = vec2(fract((i_lut.x + 0.5) / lut_sz.x), clamp((i_lut.y + 0.5) / lut_sz.y, 0.0005, 0.9995));
		vec2 uv10 = vec2(fract((i_lut.x + 1.5) / lut_sz.x), uv00.y);
		vec2 uv01 = vec2(uv00.x, clamp((i_lut.y + 1.5) / lut_sz.y, 0.0005, 0.9995));
		vec2 uv11 = vec2(uv10.x, uv01.y);

		vec4 l00 = textureLod(country_lut_tex, uv00, 0.0);
		vec4 l10 = textureLod(country_lut_tex, uv10, 0.0);
		vec4 l01 = textureLod(country_lut_tex, uv01, 0.0);
		vec4 l11 = textureLod(country_lut_tex, uv11, 0.0);

		vec4 lut = textureLod(country_lut_tex, frag_uv, 0.0);
		float cid = floor(lut.r * 255.0 + 0.5) + floor(lut.g * 255.0 + 0.5) * 256.0;

		if (border_visibility > 0.005) {
			float b_smooth = mix(mix(l00.b, l10.b, w_lut.x), mix(l01.b, l11.b, w_lut.x), w_lut.y);
			float id00b = floor(l00.r * 255.0 + 0.5) + floor(l00.g * 255.0 + 0.5) * 256.0;
			float id10b = floor(l10.r * 255.0 + 0.5) + floor(l10.g * 255.0 + 0.5) * 256.0;
			float id01b = floor(l01.r * 255.0 + 0.5) + floor(l01.g * 255.0 + 0.5) * 256.0;
			float id11b = floor(l11.r * 255.0 + 0.5) + floor(l11.g * 255.0 + 0.5) * 256.0;
			float id_edge = max(max(step(0.5, abs(id00b - id10b)), step(0.5, abs(id00b - id01b))), step(0.5, abs(id00b - id11b)));
			float b_sharp = smoothstep(0.14, 0.48, max(b_smooth * 1.35, id_edge * 0.88));
			float reg_atten = mix(1.0, 0.72, clamp(regional_blend, 0.0, 1.0));
			float border_alpha = clamp(b_sharp * border_visibility * reg_atten * land_mask * (1.0 - river_water_w * 0.65), 0.0, 0.94);
			float glow_band = clamp(smoothstep(0.04, 0.22, b_smooth) * (1.0 - b_sharp) * 0.35 * border_visibility * land_mask, 0.0, 0.30);
			base_col = mix(base_col, vec3(0.92, 0.80, 0.54), glow_band);
			base_col = mix(base_col, vec3(0.06, 0.04, 0.025), border_alpha);
		}

		if (selected_country_id > 0.5) {
			float id00 = floor(l00.r * 255.0 + 0.5) + floor(l00.g * 255.0 + 0.5) * 256.0;
			float id10 = floor(l10.r * 255.0 + 0.5) + floor(l10.g * 255.0 + 0.5) * 256.0;
			float id01 = floor(l01.r * 255.0 + 0.5) + floor(l01.g * 255.0 + 0.5) * 256.0;
			float id11 = floor(l11.r * 255.0 + 0.5) + floor(l11.g * 255.0 + 0.5) * 256.0;
			float s00 = step(abs(id00 - selected_country_id), 0.5);
			float s10 = step(abs(id10 - selected_country_id), 0.5);
			float s01 = step(abs(id01 - selected_country_id), 0.5);
			float s11 = step(abs(id11 - selected_country_id), 0.5);
			float sel_cov = mix(mix(s00, s10, w_lut.x), mix(s01, s11, w_lut.x), w_lut.y);
			if (sel_cov > 0.002) {
				vec3 sel_gold = vec3(1.0, 0.878, 0.463);
				float pulse_sel = 0.88 + 0.12 * sin(time_sec * 2.8);
				float sel_rim = smoothstep(0.05, 0.48, sel_cov) * (1.0 - smoothstep(0.52, 0.96, sel_cov)) * 2.15;
				base_col = mix(base_col, sel_gold, 0.22 * sel_cov * land_mask);
				base_col += sel_gold * sel_rim * 0.44 * pulse_sel * land_mask;
			}
		}

		if (hovered_country_id > 0.5 && abs(hovered_country_id - selected_country_id) > 0.5) {
			float id00h = floor(l00.r * 255.0 + 0.5) + floor(l00.g * 255.0 + 0.5) * 256.0;
			float id10h = floor(l10.r * 255.0 + 0.5) + floor(l10.g * 255.0 + 0.5) * 256.0;
			float id01h = floor(l01.r * 255.0 + 0.5) + floor(l01.g * 255.0 + 0.5) * 256.0;
			float id11h = floor(l11.r * 255.0 + 0.5) + floor(l11.g * 255.0 + 0.5) * 256.0;
			float h00 = step(abs(id00h - hovered_country_id), 0.5);
			float h10 = step(abs(id10h - hovered_country_id), 0.5);
			float h01 = step(abs(id01h - hovered_country_id), 0.5);
			float h11 = step(abs(id11h - hovered_country_id), 0.5);
			float hov_cov = mix(mix(h00, h10, w_lut.x), mix(h01, h11, w_lut.x), w_lut.y);
			if (hov_cov > 0.002) {
				vec3 hov_gold = vec3(0.94, 0.84, 0.56);
				float hov_rim = smoothstep(0.05, 0.48, hov_cov) * (1.0 - smoothstep(0.52, 0.96, hov_cov)) * 1.95;
				base_col = mix(base_col, hov_gold, 0.13 * hov_cov * land_mask);
				base_col += hov_gold * hov_rim * 0.24 * land_mask;
			}
		}
	}

	// Fine antique-gold cartographic graticule lines (primary + zoom sub-divisions)
	float cos_lat = max(0.2, cos(radians(lat_deg)));
	float lat_grid = 1.0 - smoothstep(0.0, 0.24, abs(mod(lat_deg + 7.5, 15.0) - 7.5));
	float lon_grid = 1.0 - smoothstep(0.0, 0.28 / cos_lat, abs(mod(lon_deg + 15.0, 30.0) - 15.0));
	float sub_lat = 1.0 - smoothstep(0.0, 0.14, abs(mod(lat_deg + 2.5, 5.0) - 2.5));
	float eq_line = 1.0 - smoothstep(0.0, 0.36, abs(lat_deg));
	float tropic_n = 1.0 - smoothstep(0.0, 0.24, abs(lat_deg - 23.44));
	float tropic_s = 1.0 - smoothstep(0.0, 0.24, abs(lat_deg + 23.44));
	float grid_alpha = max(lat_grid, lon_grid) * 0.14 + eq_line * 0.24 + max(tropic_n, tropic_s) * 0.11 + sub_lat * 0.055 * zoom_detail;
	base_col = mix(base_col, vec3(0.84, 0.66, 0.28), grid_alpha * (1.0 - land_mask * 0.65));

	// Subtle antique-gold astrolabe highlight around selected era (never blows out terrain texture)
	if (highlight_strength > 0.001) {
		float d_lon = wrap_lon_diff(lon_deg, highlight_uv.x * 360.0 - 180.0);
		float d_lat = lat_deg - (90.0 - highlight_uv.y * 180.0);
		float dist_deg = sqrt(d_lon * d_lon * cos(radians(lat_deg)) * cos(radians(lat_deg)) + d_lat * d_lat);
		float pulse_r = 4.2 + 0.45 * sin(time_sec * 2.2);
		float ring = 1.0 - smoothstep(0.0, 0.70, abs(dist_deg - pulse_r));
		float glow = exp(-dist_deg * 0.42);
		base_col += vec3(0.92, 0.74, 0.34) * (ring * 0.16 + glow * 0.04) * highlight_strength;
	}

	// Sunlit day vs deep cosmic twilight separation modulated by subtle solar activity
	float sun_ndotl = clamp(dot(n, normalize(sun_dir)), -1.0, 1.0);
	float day_factor = smoothstep(-0.68, 0.36, sun_ndotl);
	float twilight_band = exp(-pow((sun_ndotl + 0.16) * 3.8, 2.0));
	vec3 twilight_tint = mix(vec3(0.46, 0.56, 0.78), vec3(1.02, 0.96, 0.88) * solar_pulse, day_factor);
	base_col *= mix(0.42, 1.08, day_factor) * twilight_tint;
	base_col += vec3(0.92, 0.50, 0.18) * twilight_band * 0.14;

	ALBEDO = base_col;
	ROUGHNESS = mix(mix(0.46, 0.94, land_mask), 0.16, river_water_w);
	METALLIC = 0.02;
	SPECULAR = mix(mix(0.22, 0.03, land_mask), 0.58, river_water_w);
	EMISSION = base_col * mix(0.05, 0.13, day_factor);
}
