shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_low : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_mid : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_slope : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_low : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_mid : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_slope : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec4 col_water_bed : source_color = vec4(0.09, 0.24, 0.30, 1.0);
uniform vec4 col_low : source_color = vec4(0.64, 0.56, 0.34, 1.0);
uniform vec4 col_mid : source_color = vec4(0.56, 0.44, 0.26, 1.0);
uniform vec4 col_high : source_color = vec4(0.46, 0.40, 0.34, 1.0);
uniform vec4 col_slope : source_color = vec4(0.28, 0.24, 0.20, 1.0);

uniform float tex_scale = 0.095;
uniform float water_level = -0.05;
uniform float ridge_height = 2.6;
uniform float ink_strength = 0.28;
uniform float normal_strength = 0.85;
uniform float pravek_biome_mode = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;
varying vec4 v_biome_color;

vec3 sample_triplanar(sampler2D t, vec3 p, vec3 n_abs, float scale) {
	vec3 cx = texture(t, p.zy * scale).rgb;
	vec3 cy = texture(t, p.xz * scale).rgb;
	vec3 cz = texture(t, p.xy * scale).rgb;
	return cx * n_abs.x + cy * n_abs.y + cz * n_abs.z;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_biome_color = COLOR;
}

void fragment() {
	vec3 n_w = normalize(v_world_nrm);
	vec3 n_abs = pow(abs(n_w), vec3(4.0));
	n_abs /= max(n_abs.x + n_abs.y + n_abs.z, 0.0001);

	float h = v_world_pos.y;
	float slope = clamp(1.0 - max(n_w.y, 0.0), 0.0, 1.0);
	float steep_w = smoothstep(0.26, 0.58, slope);
	float high_w = smoothstep(water_level + 0.52, water_level + max(ridge_height, 0.85), h);
	float valley_w = clamp(v_biome_color.r, 0.0, 1.0);
	float highland_w = clamp(v_biome_color.g, 0.0, 1.0);
	float ao_w = clamp(v_biome_color.b, 0.45, 1.15);

	vec3 tex_l = sample_triplanar(tex_low, v_world_pos, n_abs, tex_scale);
	vec3 tex_m = sample_triplanar(tex_mid, v_world_pos, n_abs, tex_scale * 0.88);
	vec3 tex_s = sample_triplanar(tex_slope, v_world_pos, n_abs, tex_scale * 1.16);

	vec3 nrm_l = sample_triplanar(norm_low, v_world_pos, n_abs, tex_scale);
	vec3 nrm_m = sample_triplanar(norm_mid, v_world_pos, n_abs, tex_scale * 0.88);
	vec3 nrm_s = sample_triplanar(norm_slope, v_world_pos, n_abs, tex_scale * 1.16);

	vec3 land_col = vec3(0.0);
	vec3 nrm_blended = vec3(0.5, 0.5, 1.0);
	if (pravek_biome_mode > 0.5) {
		// Prehistoric Ukraine 5-biome layering with rotated dual-scale anti-tiling, boosted strategic-zoom detail & sunlit ridge depth
		float forest_w = clamp(v_biome_color.r, 0.0, 1.0);
		float gravel_w = clamp(v_biome_color.a, 0.0, 1.0);
		vec3 p_rot = vec3(v_world_pos.x * 0.809 - v_world_pos.z * 0.588, v_world_pos.y, v_world_pos.x * 0.588 + v_world_pos.z * 0.809);
		vec3 p_rot2 = vec3(v_world_pos.x * 0.545 + v_world_pos.z * 0.839, v_world_pos.y, -v_world_pos.x * 0.839 + v_world_pos.z * 0.545);
		vec3 tex_l_mac = sample_triplanar(tex_low, p_rot, n_abs, tex_scale * 0.36);
		vec3 tex_l_mid = sample_triplanar(tex_low, p_rot2, n_abs, tex_scale * 0.58);
		vec3 tex_l_anti = mix(mix(tex_l, tex_l_mac, 0.42), tex_l_mid, 0.28);
		vec3 tex_m_mac = sample_triplanar(tex_mid, p_rot, n_abs, tex_scale * 0.40);
		vec3 tex_m_mid = sample_triplanar(tex_mid, p_rot2, n_abs, tex_scale * 0.62);
		vec3 tex_m_anti = mix(mix(tex_m, tex_m_mac, 0.38), tex_m_mid, 0.26);
		vec3 tex_s_mac = sample_triplanar(tex_slope, p_rot, n_abs, tex_scale * 0.44);
		vec3 tex_s_anti = mix(tex_s, tex_s_mac, 0.34);

		// Boost midtone contrast so grass tufts, soil grain & bedrock strata stay crisp ~3x at strategic zoom (mip-anisotropic, zero moire)
		vec3 tex_l_crisp = clamp((tex_l_anti - vec3(0.5)) * 1.95 + vec3(0.5), vec3(0.08), vec3(1.15));
		vec3 tex_m_crisp = clamp((tex_m_anti - vec3(0.5)) * 1.90 + vec3(0.5), vec3(0.08), vec3(1.12));
		vec3 tex_s_crisp = clamp((tex_s_anti - vec3(0.5)) * 2.10 + vec3(0.5), vec3(0.08), vec3(1.18));

		// Macro organic steppe patchiness + subtle topographic strata bands for painterly elevation readability
		float macro_patch = sin(v_world_pos.x * 0.08 + sin(v_world_pos.z * 0.09) * 1.4) * cos(v_world_pos.z * 0.075);
		float micro_swirl = sin(v_world_pos.x * 0.29 - v_world_pos.z * 0.23) * cos(v_world_pos.z * 0.27 + v_world_pos.x * 0.17);
		float strata_band = sin(h * 5.2 + macro_patch * 0.8) * 0.5 + 0.5;
		vec3 steppe_warm = mix(col_low.rgb * vec3(0.84, 0.82, 0.70), col_low.rgb * vec3(1.16, 1.08, 0.84), clamp(macro_patch * 0.42 + micro_swirl * 0.18 + 0.5, 0.0, 1.0));
		vec3 steppe_col = steppe_warm * mix(vec3(0.70), tex_l_crisp * 1.28, 0.76);
		vec3 forest_col = col_mid.rgb * mix(vec3(0.64), tex_m_crisp * 1.26, 0.82);
		vec3 gravel_col = col_water_bed.rgb * mix(vec3(0.74), tex_s_crisp * 1.22, 0.74);
		vec3 rock_base = mix(col_high.rgb, col_slope.rgb, steep_w * 0.72) * mix(vec3(0.90), vec3(1.10), strata_band);
		vec3 rock_col = rock_base * mix(vec3(0.66), tex_s_crisp * 1.32, 0.88);
		float slope_rock = smoothstep(0.20, 0.48, slope);
		float rock_mask = clamp(max(slope_rock, smoothstep(0.56, 0.94, highland_w) * 0.52 + smoothstep(2.4, 4.9, h) * 0.88), 0.0, 1.0);
		land_col = mix(steppe_col, forest_col, smoothstep(0.08, 0.86, forest_w));
		land_col = mix(land_col, gravel_col, gravel_w * (1.0 - rock_mask * 0.42));
		land_col = mix(land_col, rock_col, rock_mask);
		// Subtle ridge sunlit warmth vs valley depression grounding
		float elev_shade = clamp(0.84 + smoothstep(0.1, 4.5, h) * 0.28 - slope_rock * 0.14, 0.72, 1.14);
		land_col *= elev_shade;

		vec3 nrm_l_mac = sample_triplanar(norm_low, p_rot, n_abs, tex_scale * 0.42);
		vec3 nrm_m_mac = sample_triplanar(norm_mid, p_rot, n_abs, tex_scale * 0.44);
		vec3 nrm_s_mac = sample_triplanar(norm_slope, p_rot, n_abs, tex_scale * 0.50);
		vec3 nrm_l_mix = mix(nrm_l, nrm_l_mac, 0.36);
		vec3 nrm_m_mix = mix(nrm_m, nrm_m_mac, 0.34);
		vec3 nrm_s_mix = mix(nrm_s, nrm_s_mac, 0.30);
		nrm_blended = mix(mix(nrm_l_mix, nrm_m_mix, forest_w), nrm_s_mix, max(rock_mask, gravel_w * 0.65));
	} else {
		vec3 low_tint = mix(col_low.rgb, vec3(0.24, 0.44, 0.21), valley_w * 0.72);
		vec3 mid_tint = mix(col_mid.rgb, col_high.rgb, highland_w * 0.58);
		vec3 base_l = low_tint * mix(vec3(0.76), tex_l * 1.30, 0.65);
		vec3 base_m = mix(mid_tint, col_high.rgb, high_w * 0.78) * mix(vec3(0.76), tex_m * 1.28, 0.64);
		vec3 base_s = col_slope.rgb * mix(vec3(0.70), tex_s * 1.24, 0.72);
		float band_mix = smoothstep(water_level + 0.14, water_level + 1.15, h);
		land_col = mix(base_l, base_m, band_mix);
		land_col = mix(land_col, base_s, steep_w);
		nrm_blended = mix(mix(nrm_l, nrm_m, band_mix), nrm_s, steep_w);
		// Shallow water & damp riverbank darkening (tightened so adjacent meadow stays earthy green, never bluish swamp)
		float bank_w = 1.0 - smoothstep(water_level - 0.16, water_level + 0.10, h);
		land_col = mix(land_col, col_water_bed.rgb * 1.15, bank_w * 0.55);
	}

	NORMAL_MAP = nrm_blended;
	NORMAL_MAP_DEPTH = normal_strength;

	// Woodcut ridge-hatch engraving creases on steep faces & valleys (lower freq on pravek_ua prevents moire shimmer)
	float hatch_freq = pravek_biome_mode > 0.5 ? 9.5 : 16.0;
	float hatch_y_freq = pravek_biome_mode > 0.5 ? 6.0 : 8.0;
	float ink_hatch = sin((v_world_pos.x + v_world_pos.z) * hatch_freq + v_world_pos.y * hatch_y_freq) * 0.5 + 0.5;
	float hatch_slope = pravek_biome_mode > 0.5 ? smoothstep(0.18, 0.50, slope) : steep_w;
	float ink_mask = hatch_slope * smoothstep(0.46, 0.84, ink_hatch) * ink_strength;
	land_col *= (1.0 - ink_mask * (pravek_biome_mode > 0.5 ? 0.52 : 0.42)) * ao_w;

	ALBEDO = land_col;
	ROUGHNESS = mix(0.88, 0.96, steep_w);
	METALLIC = 0.0;
}
