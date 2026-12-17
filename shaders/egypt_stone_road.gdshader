shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D road_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D edge_sand_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float normal_depth : hint_range(0.0, 2.0) = 1.15;

varying vec3 v_world_pos;

float hash21_r(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
	return fract(p.x * p.y);
}

float vnoise_r(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21_r(i), hash21_r(i + vec2(1.0, 0.0)), f.x),
		mix(hash21_r(i + vec2(0.0, 1.0)), hash21_r(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm2_r(vec2 p) {
	return vnoise_r(p) * 0.56 + vnoise_r(p * 2.17 + vec2(5.1, 1.7)) * 0.28 + vnoise_r(p * 4.53 - vec2(2.3, 4.9)) * 0.16;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Organic domain warp so flagstones never appear machine-regular along the curve
	float warp_u = (fbm2_r(v_world_pos.xz * 0.65) - 0.5) * 0.06;
	float warp_v = (fbm2_r(v_world_pos.xz * 0.65 + vec2(9.4, -3.2)) - 0.5) * 0.14;
	vec2 r_uv = vec2(UV.x * 1.15 + warp_u, UV.y * 0.48 + warp_v);
	vec2 r_uv_detail = r_uv * 2.35 + vec2(0.17, 0.41);

	vec3 stone_alb = texture(road_albedo, r_uv).rgb;
	vec3 stone_micro = texture(road_albedo, r_uv_detail).rgb;
	stone_alb = mix(stone_alb, stone_alb * 0.62 + stone_micro * 0.32, 0.34);

	vec3 nrm_a = texture(road_normal, r_uv).xyz;
	vec3 nrm_b = texture(road_normal, r_uv_detail).xyz;
	vec3 stone_nrm = normalize(mix(nrm_a, nrm_b, 0.30));

	// Per-slab natural mineral color variation + deep irregular stone fractures
	float slab_var = fbm2_r(v_world_pos.xz * 0.42);
	vec3 warm_patina = mix(vec3(0.92, 0.84, 0.72), vec3(0.76, 0.66, 0.54), slab_var);
	stone_alb *= warm_patina * 0.82 * 0.74;

	float crack_wave = abs(fbm2_r(v_world_pos.xz * 1.45 + vec2(fbm2_r(v_world_pos.xz * 0.55) * 1.4)) - 0.5);
	float crack_line = 1.0 - smoothstep(0.012, 0.048, crack_wave);
	float micro_chip = smoothstep(0.66, 0.86, fbm2_r(v_world_pos.xz * 3.1));
	stone_alb *= mix(1.0, 0.64, clamp(crack_line * 0.72 + micro_chip * 0.25, 0.0, 0.80));

	// Asymmetric wind-drifted desert sand encroaching over outer edges & cracked crevices
	float edge_dist = min(UV.x, 1.0 - UV.x);
	float edge_noise = fbm2_r(v_world_pos.xz * 0.52 + vec2(3.7, 7.1));
	float asym_bias = (UV.x < 0.5) ? 0.04 : -0.03;
	float edge_sand = 1.0 - smoothstep(0.03, 0.24, edge_dist + (edge_noise - 0.48) * 0.19 + asym_bias);
	float crevice_sand = smoothstep(0.62, 0.85, fbm2_r(v_world_pos.xz * 0.28 - vec2(4.2, 2.1))) * 0.28;
	float sand_blend = clamp(max(edge_sand, crack_line * 0.35 + crevice_sand), 0.0, 0.88);

	vec3 drifted_sand = texture(edge_sand_albedo, v_world_pos.xz * 0.085).rgb * vec3(0.78, 0.67, 0.52) * 0.74;
	vec3 final_col = mix(stone_alb, drifted_sand, sand_blend);

	ALBEDO = final_col;
	NORMAL_MAP = clamp(mix(stone_nrm, vec3(0.5, 0.5, 1.0), sand_blend * 0.72), vec3(0.0), vec3(1.0));
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - sand_blend * 0.65);
	ROUGHNESS = mix(0.90, 0.97, clamp(sand_blend + crack_line * 0.3, 0.0, 1.0));
	SPECULAR = 0.08;
	METALLIC = 0.0;
}
