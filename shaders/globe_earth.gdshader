shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mask_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float time_sec = 0.0;
uniform float relief_height = 0.095;
uniform float normal_depth = 1.08;
uniform float cloud_shadow_strength = 0.22;
uniform float cam_altitude = 5.0;
uniform float solar_pulse = 1.0;
uniform vec2 highlight_uv = vec2(0.585, 0.351);
uniform float highlight_strength = 0.0;
uniform vec3 region_dir_0 = vec3(0.457, 0.451, 0.767);
uniform vec3 region_dir_1 = vec3(0.161, 0.668, 0.726);
uniform vec3 region_dir_2 = vec3(0.159, 0.767, 0.621);
uniform vec3 region_dir_3 = vec3(-0.903, 0.317, 0.288);
uniform vec3 region_dir_4 = vec3(-0.744, 0.668, 0.031);

// Nano Banana seamless planetary surface detail textures (triplanar-blended at close orbit)
uniform sampler2D detail_mountain_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_mountain_norm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_foliage_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_foliage_norm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_dune_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_dune_norm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float has_detail_textures = 0.0;

// Hierarchical regional 1024x1024 GIS LOD tile streamed by PlanetLodStreamer
uniform sampler2D lod_tile_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D lod_tile_mask : filter_linear_mipmap, repeat_disable;
uniform vec4 lod_bounds = vec4(12.0, 54.0, 8.0, 44.0);
uniform float lod_blend = 0.0;

varying vec3 v_local_pos;

vec3 triplanar_planet(sampler2D t, vec3 n_dir, float sc) {
	vec3 w = pow(abs(n_dir), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	return texture(t, n_dir.zy * sc).rgb * w.x
		+ texture(t, n_dir.xz * sc).rgb * w.y
		+ texture(t, n_dir.xy * sc).rgb * w.z;
}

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

float ridged_fbm(vec3 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 3; i++) {
		float n = 1.0 - abs(noise3_s(p) * 2.0 - 1.0);
		v += a * n * n;
		p = p * 2.18 + vec3(2.3, 4.1, 1.7);
		a *= 0.48;
	}
	return v;
}

void vertex() {
	v_local_pos = VERTEX;
	vec3 vn = normalize(VERTEX);
	float v_lat = degrees(asin(clamp(vn.y, -1.0, 1.0)));
	float v_lon = degrees(atan(vn.x, vn.z));
	vec2 v_uv = vec2(fract((v_lon + 180.0) / 360.0), clamp((90.0 - v_lat) / 180.0, 0.002, 0.998));
	vec4 vm = textureLod(mask_tex, v_uv, 0.0);
	float v_land = smoothstep(0.47, 0.54, vm.r);
	float disp = v_land * vm.g * relief_height;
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

	// Zoom-invariant smooth cubic Signed Distance Field (SDF) coastline reconstruction
	float sdf = sample_sdf_bicubic(frag_uv) - 0.5;

	// Hierarchical GIS Regional LOD Tile blending (crisp 1024x1024 regional geography on zoom)
	if (lod_blend > 0.001) {
		float tu = (lon_deg - lod_bounds.x) / max(0.01, lod_bounds.y - lod_bounds.x);
		float tv = (lod_bounds.w - lat_deg) / max(0.01, lod_bounds.w - lod_bounds.z);
		if (tu > 0.0 && tu < 1.0 && tv > 0.0 && tv < 1.0) {
			float edge = smoothstep(0.0, 0.14, tu) * (1.0 - smoothstep(0.86, 1.0, tu))
				* smoothstep(0.0, 0.14, tv) * (1.0 - smoothstep(0.86, 1.0, tv));
			float tw = lod_blend * edge;
			if (tw > 0.001) {
				vec2 tile_uv = vec2(tu, tv);
				vec3 l_alb = texture(lod_tile_albedo, tile_uv).rgb;
				vec4 l_msk = texture(lod_tile_mask, tile_uv);
				tex_albedo = mix(tex_albedo, l_alb, tw);
				tex_mask = mix(tex_mask, l_msk, tw);
				sdf = mix(sdf, l_msk.r - 0.5, tw);
			}
		}
	}

	float fw = max(fwidth(sdf), 0.0055);
	float land_mask = smoothstep(-fw * 0.70, fw * 0.70, sdf);
	float coast_ink = (1.0 - smoothstep(fw * 0.45, fw * 1.80, abs(sdf))) * 0.86;
	float shore_foam = smoothstep(-fw * 5.0, -fw * 0.35, sdf) * (1.0 - land_mask) * 0.24;

	float elev = tex_mask.g;
	float shelf = tex_mask.b;
	float moisture = tex_mask.a;

	// Smooth multi-scale zoom detail factor (0 at space overview -> 1 at low-orbit close-up)
	float zoom_detail = smoothstep(8.2, 1.3, cam_altitude);

	// Biome classification from albedo + mask for zoom-revealed terrain variation
	float green_bias = clamp((tex_albedo.g - tex_albedo.r) * 4.5 + moisture * 0.65, 0.0, 1.0);
	float sand_bias = clamp((tex_albedo.r - tex_albedo.b) * 2.2 * (1.0 - green_bias) * (1.0 - smoothstep(0.35, 0.72, elev)), 0.0, 1.0);
	float mtn_bias = smoothstep(0.20, 0.72, elev);

	// High-frequency biome micro-relief (mountains, dune waves, forest canopy, river valleys)
	float mtn_ridge = ridged_fbm(n * 72.0);
	float mtn_fine = ridged_fbm(n * 165.0);
	float dune_wave = sin(n.x * 220.0 + noise3_s(n * 42.0) * 5.2 + n.z * 95.0) * 0.5 + 0.5;
	float forest_canopy = noise3_s(n * 185.0) * 0.65 + noise3_s(n * 340.0) * 0.35;
	float micro_grain = noise3_s(n * 130.0);

	// Micro-normal perturbation so close zoom reveals physical terrain relief instead of flat pixels
	float base_150 = noise3_s(n * 150.0);
	float nx_d = (noise3_s(n * 150.0 + vec3(0.03, 0.0, 0.0)) - base_150) * 0.42;
	float ny_d = (noise3_s(n * 150.0 + vec3(0.0, 0.03, 0.0)) - base_150) * 0.42;
	float dune_nx = (sin((n.x + 0.008) * 220.0 + n.z * 95.0) - sin(n.x * 220.0 + n.z * 95.0)) * 0.25;
	vec3 micro_n = vec3(
		0.5 + (nx_d * (0.25 + mtn_bias * 0.65) + dune_nx * sand_bias) * zoom_detail * 0.14,
		0.5 + (ny_d * (0.25 + mtn_bias * 0.65)) * zoom_detail * 0.14,
		1.0
	);
	vec2 comb_xy = clamp((tex_norm.xy - 0.5) * mix(1.0, 0.65 + 0.35 * mtn_bias, zoom_detail) + (micro_n.xy - 0.5) + 0.5, 0.05, 0.95);
	vec3 final_norm_map = vec3(comb_xy, 1.0);

	// Triplanar Nano Banana seamless biome material micro-details & normals on zoom-in
	vec3 nb_mtn_alb = vec3(1.0);
	vec3 nb_fol_alb = vec3(1.0);
	vec3 nb_dun_alb = vec3(1.0);
	if (has_detail_textures > 0.5 && zoom_detail > 0.01) {
		float sc_a = 42.0;
		float sc_b = 96.0;
		nb_mtn_alb = mix(triplanar_planet(detail_mountain_tex, n, sc_a), triplanar_planet(detail_mountain_tex, n, sc_b), 0.35);
		nb_fol_alb = mix(triplanar_planet(detail_foliage_tex, n, sc_a), triplanar_planet(detail_foliage_tex, n, sc_b), 0.35);
		nb_dun_alb = mix(triplanar_planet(detail_dune_tex, n, sc_a), triplanar_planet(detail_dune_tex, n, sc_b), 0.35);
		vec3 nb_mtn_n = triplanar_planet(detail_mountain_norm, n, sc_a);
		vec3 nb_fol_n = triplanar_planet(detail_foliage_norm, n, sc_a);
		vec3 nb_dun_n = triplanar_planet(detail_dune_norm, n, sc_a);
		vec2 nb_n_xy = (nb_mtn_n.xy - 0.5) * mtn_bias + (nb_fol_n.xy - 0.5) * green_bias + (nb_dun_n.xy - 0.5) * sand_bias;
		final_norm_map.xy = clamp(final_norm_map.xy + nb_n_xy * zoom_detail * 0.22, 0.05, 0.95);
	}

	// Subtle animated ocean micro-ripples when zoomed in
	float ocean_rip_x = sin(n.x * 160.0 + time_sec * 1.1) * 0.035 * zoom_detail;
	float ocean_rip_y = cos(n.z * 160.0 - time_sec * 0.9) * 0.035 * zoom_detail;
	vec3 ocean_norm = vec3(0.5 + ocean_rip_x, 0.5 + ocean_rip_y, 1.0);

	NORMAL_MAP = mix(ocean_norm, final_norm_map, land_mask);
	NORMAL_MAP_DEPTH = mix(0.14 + 0.16 * zoom_detail, normal_depth + zoom_detail * 0.55, land_mask);

	// Raking hillshade contrast from tangent normal X/Y so mountain chains pop cleanly without blacking out dunes
	vec2 slope_xy = (final_norm_map.xy - vec2(0.5)) * 2.0;
	float hill_shade = clamp(dot(normalize(vec3(slope_xy * (1.25 + 0.25 * zoom_detail), 1.0)), normalize(vec3(-0.55, 0.45, 0.72))), 0.74, 1.18);

	vec3 base_col = tex_albedo * mix(1.0, hill_shade, land_mask * (0.26 + 0.52 * smoothstep(0.12, 0.82, elev)));

	// Apply zoom-revealed biome micro-detail without popping
	vec3 mtn_col = mix(vec3(0.42, 0.34, 0.26), vec3(0.84, 0.78, 0.68), smoothstep(0.38, 0.88, mtn_ridge * 0.65 + elev * 0.5));
	base_col = mix(base_col, base_col * (0.82 + 0.36 * mtn_ridge) * mix(vec3(1.0), mtn_col / max(base_col, vec3(0.22)), 0.20), land_mask * mtn_bias * zoom_detail * 0.65);
	base_col *= mix(1.0, 0.92 + 0.16 * dune_wave, land_mask * sand_bias * zoom_detail * 0.60);
	vec3 veg_col = mix(vec3(0.22, 0.38, 0.18), vec3(0.42, 0.54, 0.24), forest_canopy);
	base_col = mix(base_col, base_col * 0.72 + veg_col * 0.32, land_mask * green_bias * zoom_detail * 0.60);
	base_col *= mix(1.0, 0.94 + 0.12 * micro_grain, land_mask * (0.25 + 0.45 * zoom_detail));
	if (has_detail_textures > 0.5 && zoom_detail > 0.01) {
		float nb_w = land_mask * zoom_detail;
		base_col *= mix(vec3(1.0), 0.88 + nb_mtn_alb * 0.24, nb_w * mtn_bias * 0.52);
		base_col = mix(base_col, base_col * 0.80 + nb_fol_alb * 0.24, nb_w * green_bias * 0.45);
		base_col *= mix(vec3(1.0), 0.92 + nb_dun_alb * 0.16, nb_w * sand_bias * 0.48);
	}

	// Subtle ancient settlement clusters & stone footprints near major historical hubs at close zoom
	float reg_prox = max(
		max(dot(n, normalize(region_dir_0)), dot(n, normalize(region_dir_1))),
		max(dot(n, normalize(region_dir_2)), max(dot(n, normalize(region_dir_3)), dot(n, normalize(region_dir_4))))
	);
	float hub_zone = smoothstep(0.978, 0.996, reg_prox) * land_mask * zoom_detail;
	float town_dots = smoothstep(0.76, 0.92, noise3_s(n * 240.0)) * hub_zone;
	base_col = mix(base_col, vec3(0.86, 0.74, 0.48), town_dots * 0.58);

	// Subtle animated ocean swell shimmer in coastal & deep waters
	float wave_shimmer = sin(lat_deg * 5.2 + lon_deg * 2.1 + time_sec * 0.50) * 0.5 + 0.5;
	base_col *= mix(1.0, mix(0.94, 1.07, wave_shimmer), (1.0 - land_mask) * (0.42 + 0.38 * shelf));
	base_col = mix(base_col, vec3(0.56, 0.86, 0.86), shore_foam);

	// Synchronized dual-layer cloud shadow projection from globe_clouds.gdshader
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
	float cl_shadow = smoothstep(0.48, 0.76, mix(cl1, cl2, 0.38)) * cloud_shadow_strength * (1.0 - zoom_detail * 0.45);
	base_col *= (1.0 - cl_shadow);

	// Crisp Renaissance woodcut cross-hatching on shaded elevated mountain flanks (sharper on zoom-in)
	float hatch_freq = mix(5.8, 12.0, zoom_detail);
	float hatch_a = abs(sin((lat_deg + lon_deg) * hatch_freq));
	float hatch_b = abs(sin((lat_deg - lon_deg) * hatch_freq));
	float hatch = smoothstep(0.86, 0.985, max(hatch_a, hatch_b));
	float shade_w = clamp(1.16 - hill_shade, 0.0, 1.0);
	base_col = mix(base_col, vec3(0.08, 0.055, 0.035), hatch * land_mask * smoothstep(0.22, 0.82, elev) * (0.14 + 0.24 * shade_w));

	// Razor-sharp SDF carved #120D08 ink coastline border (consistent screen width at every zoom)
	base_col = mix(base_col, vec3(0.071, 0.051, 0.031), coast_ink);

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

	// Astrolabe brass/gold highlight pulse around selected era
	if (highlight_strength > 0.001) {
		float d_lon = wrap_lon_diff(lon_deg, highlight_uv.x * 360.0 - 180.0);
		float d_lat = lat_deg - (90.0 - highlight_uv.y * 180.0);
		float dist_deg = sqrt(d_lon * d_lon * cos(radians(lat_deg)) * cos(radians(lat_deg)) + d_lat * d_lat);
		float pulse_r = 4.6 + 0.75 * sin(time_sec * 2.6);
		float ring = 1.0 - smoothstep(0.0, 0.95, abs(dist_deg - pulse_r));
		float outer_ring = 1.0 - smoothstep(0.0, 0.75, abs(dist_deg - 7.6));
		float glow = exp(-dist_deg * 0.26);
		base_col += vec3(0.96, 0.78, 0.32) * (ring * 0.56 + outer_ring * 0.24 + glow * 0.16) * highlight_strength;
	}

	// Sunlit day vs cosmic twilight separation modulated by subtle solar activity
	float sun_ndotl = clamp(dot(n, normalize(sun_dir)), -1.0, 1.0);
	float day_factor = smoothstep(-0.24, 0.48, sun_ndotl);
	vec3 twilight_tint = mix(vec3(0.54, 0.64, 0.84), vec3(1.0, 0.96, 0.89) * solar_pulse, day_factor);
	base_col *= mix(0.60, 1.06, day_factor) * twilight_tint;

	// Warm settlement lantern glow on twilight side when zoomed close
	vec3 night_glow = vec3(1.0, 0.72, 0.28) * town_dots * (1.0 - day_factor) * 0.55;

	ALBEDO = base_col;
	ROUGHNESS = mix(0.42, 0.90, land_mask * (1.0 - moisture * 0.12));
	METALLIC = 0.02;
	SPECULAR = mix(0.32, 0.09, land_mask);
	EMISSION = base_col * mix(0.11, 0.21, day_factor) + night_glow;
}
