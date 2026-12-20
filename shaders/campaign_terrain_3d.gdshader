shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_low : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_mid : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_slope : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D norm_low : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D norm_mid : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D norm_slope : hint_normal, filter_linear_mipmap, repeat_enable;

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

varying vec3 v_world_pos;
varying vec3 v_world_nrm;
varying vec3 v_biome_color;

vec3 sample_triplanar(sampler2D t, vec3 p, vec3 n_abs, float scale) {
	vec3 cx = texture(t, p.zy * scale).rgb;
	vec3 cy = texture(t, p.xz * scale).rgb;
	vec3 cz = texture(t, p.xy * scale).rgb;
	return cx * n_abs.x + cy * n_abs.y + cz * n_abs.z;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_biome_color = COLOR.rgb;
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

	vec3 low_tint = mix(col_low.rgb, vec3(0.24, 0.44, 0.21), valley_w * 0.72);
	vec3 mid_tint = mix(col_mid.rgb, col_high.rgb, highland_w * 0.58);
	vec3 base_l = low_tint * mix(vec3(0.76), tex_l * 1.30, 0.65);
	vec3 base_m = mix(mid_tint, col_high.rgb, high_w * 0.78) * mix(vec3(0.76), tex_m * 1.28, 0.64);
	vec3 base_s = col_slope.rgb * mix(vec3(0.70), tex_s * 1.24, 0.72);

	float band_mix = smoothstep(water_level + 0.14, water_level + 1.15, h);
	vec3 land_col = mix(base_l, base_m, band_mix);
	land_col = mix(land_col, base_s, steep_w);

	vec3 nrm_blended = mix(mix(nrm_l, nrm_m, band_mix), nrm_s, steep_w);
	NORMAL_MAP = nrm_blended;
	NORMAL_MAP_DEPTH = normal_strength;

	// Shallow water & damp riverbank darkening (tightened so adjacent meadow stays earthy green, never bluish swamp)
	float bank_w = 1.0 - smoothstep(water_level - 0.16, water_level + 0.10, h);
	land_col = mix(land_col, col_water_bed.rgb * 1.15, bank_w * 0.55);

	// Woodcut ridge-hatch engraving creases on steep faces & valleys
	float ink_hatch = sin((v_world_pos.x + v_world_pos.z) * 16.0 + v_world_pos.y * 8.0) * 0.5 + 0.5;
	float ink_mask = steep_w * smoothstep(0.50, 0.85, ink_hatch) * ink_strength;
	land_col *= (1.0 - ink_mask * 0.42) * ao_w;

	ALBEDO = land_col;
	ROUGHNESS = mix(0.88, 0.96, steep_w);
	METALLIC = 0.0;
}
