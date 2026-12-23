shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_grass : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D tex_travertine : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_travertine : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D tex_rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_rock : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D tex_wet : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_wet : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float macro_scale = 0.052;
uniform float micro_scale = 0.34;
uniform float normal_depth = 1.20;
uniform float woodcut_ink = 0.22;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;
varying vec4 v_biome;
varying float v_view_dist;

vec3 tri_sample(sampler2D t, vec3 p, vec3 n_abs, float sc) {
	vec3 cx = texture(t, p.zy * sc).rgb;
	vec3 cy = texture(t, p.xz * sc).rgb;
	vec3 cz = texture(t, p.xy * sc).rgb;
	return cx * n_abs.x + cy * n_abs.y + cz * n_abs.z;
}

vec3 tri_detail(sampler2D t, vec3 p, vec3 n_abs, float detail_mix) {
	vec3 c_mac = tri_sample(t, p, n_abs, macro_scale);
	vec3 p_rot = vec3(p.x * 0.7986 - p.z * 0.6018, p.y, p.x * 0.6018 + p.z * 0.7986);
	vec3 c_rot = tri_sample(t, p_rot, n_abs, macro_scale * 0.77);
	vec3 mac_anti = mix(c_mac, c_rot, 0.34);
	vec3 c_mic = tri_sample(t, p, n_abs, micro_scale);
	return mix(mac_anti, mac_anti * 0.52 + c_mic * 0.48, detail_mix);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_biome = COLOR;
	v_view_dist = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec3 n_w = normalize(v_world_nrm);
	vec3 n_abs = pow(abs(n_w), vec3(4.0));
	n_abs /= max(n_abs.x + n_abs.y + n_abs.z, 0.0001);

	float slope = clamp(1.0 - max(n_w.y, 0.0), 0.0, 1.0);
	float steep_cli = smoothstep(0.24, 0.58, slope);
	float closeup_w = 1.0 - smoothstep(14.0, 68.0, v_view_dist);

	// R=Tuscan grass/plains, G=Roma travertine forum plaza only, B=Apennine/volcanic rock cliffs, A=wet Tiber/coastal silt
	float w_wet = clamp(v_biome.a * smoothstep(1.1, -0.45, v_world_pos.y) + v_biome.a * 0.35, 0.0, 1.0);
	float w_rok = clamp(v_biome.b * 1.15 + steep_cli * 1.08, 0.0, 1.0);
	float w_grs = clamp(v_biome.r * (1.0 - steep_cli * 0.92) * (1.0 - w_rok * 0.78) * (1.0 - w_wet * 0.45), 0.02, 1.0);
	float w_trv = clamp(v_biome.g * (1.0 - w_rok * 0.95), 0.0, 1.0);

	float w_sum = max(w_grs + w_trv + w_rok + w_wet, 0.0001);
	w_grs /= w_sum;
	w_trv /= w_sum;
	w_rok /= w_sum;
	w_wet /= w_sum;

	float mic_k = mix(0.28, 0.76, closeup_w);
	float rock_mic_k = mix(0.48, 0.84, closeup_w);
	vec3 alb_grs = tri_detail(tex_grass, v_world_pos, n_abs, mic_k) * vec3(0.62, 0.69, 0.40);
	vec3 alb_trv = tri_detail(tex_travertine, v_world_pos, n_abs, mic_k) * vec3(0.76, 0.70, 0.58);
	vec3 p_rok_rot = vec3(v_world_pos.x * 0.8192 - v_world_pos.z * 0.5736, v_world_pos.y, v_world_pos.x * 0.5736 + v_world_pos.z * 0.8192);
	vec3 rok_mac = mix(tri_sample(tex_rock, v_world_pos, n_abs, 0.065), tri_sample(tex_rock, p_rok_rot, n_abs, 0.052), 0.38);
	vec3 rok_mic = tri_sample(tex_rock, v_world_pos, n_abs, 0.26);
	vec3 alb_rok = mix(rok_mac, rok_mac * 0.46 + rok_mic * 0.54, rock_mic_k) * vec3(0.86, 0.85, 0.82);
	vec3 alb_wet = tri_detail(tex_wet, v_world_pos, n_abs, mic_k) * vec3(0.64, 0.56, 0.44);

	// Fixed-scale macro + micro normal blend (eliminates UV swimming when camera moves/zooms)
	float nrm_mic_w = mix(0.24, 0.62, closeup_w);
	float rok_nrm_w = mix(0.42, 0.74, closeup_w);
	vec3 nrm_grs = mix(tri_sample(norm_grass, v_world_pos, n_abs, macro_scale), tri_sample(norm_grass, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_trv = mix(tri_sample(norm_travertine, v_world_pos, n_abs, macro_scale), tri_sample(norm_travertine, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_rok = mix(tri_sample(norm_rock, v_world_pos, n_abs, 0.065), tri_sample(norm_rock, v_world_pos, n_abs, 0.26), rok_nrm_w);
	vec3 nrm_wet = mix(tri_sample(norm_wet, v_world_pos, n_abs, macro_scale), tri_sample(norm_wet, v_world_pos, n_abs, micro_scale), nrm_mic_w);

	vec3 col = alb_grs * w_grs + alb_trv * w_trv + alb_rok * w_rok + alb_wet * w_wet;
	vec3 nrm = nrm_grs * w_grs + nrm_trv * w_trv + nrm_rok * w_rok + nrm_wet * w_wet;

	// Organic domain-warped Tuscan meadow & olive-grove patchiness (breaks uniform green look)
	float w1 = sin(v_world_pos.x * 0.14 + sin(v_world_pos.z * 0.11) * 1.8) * cos(v_world_pos.z * 0.13);
	float w2 = sin(v_world_pos.x * 0.055 - v_world_pos.z * 0.065);
	vec3 meadow_var = mix(vec3(0.88, 0.90, 0.78), vec3(1.12, 1.06, 0.86), clamp(w1 * 0.35 + w2 * 0.35 + 0.5, 0.0, 1.0));
	col = mix(col, col * meadow_var, w_grs * 0.75);
	float meadow_wave = sin(v_world_pos.x * 1.9 + v_world_pos.z * 1.3 + sin(v_world_pos.z * 0.5) * 1.2);
	col *= (1.0 + meadow_wave * w_grs * 0.035 * (0.35 + 0.65 * closeup_w));

	// Angled fractured limestone strata & crevice AO on Apennine/volcanic peaks
	float warp = sin(v_world_pos.x * 0.14 + cos(v_world_pos.z * 0.13) * 2.3) * 2.6 + cos(v_world_pos.x * 0.08 - v_world_pos.z * 0.11) * 2.0;
	float strata = 0.5 + 0.5 * sin(v_world_pos.y * 2.6 + v_world_pos.x * 0.22 + warp);
	float fine_strata = 0.5 + 0.5 * sin(v_world_pos.y * 6.4 - warp * 0.7 + v_world_pos.z * 0.28);
	float gully_ao = 1.0 - smoothstep(0.08, 0.45, max(n_w.y, 0.0)) * 0.14;
	col *= mix(1.0, (0.72 + 0.28 * strata + 0.12 * fine_strata) * gully_ao, w_rok * 0.80);

	// Crisp cool dolomite crest highlights harmonizing foreground Apennines with distant perimeter peaks
	float crest_light = smoothstep(3.8, 10.2, v_world_pos.y) * (0.60 + 0.40 * max(n_w.y, 0.0));
	col = mix(col, mix(col * vec3(1.16, 1.15, 1.12), vec3(0.68, 0.67, 0.65), 0.22), crest_light * w_rok * 0.72);
	float scree_ao = smoothstep(0.16, 0.42, slope) * (1.0 - smoothstep(0.48, 0.78, slope)) * 0.14;
	col *= (1.0 - scree_ao);

	// Restrained Woodcut Renaissance cross-hatching on steep cliffs (#120D08)
	float hatch_a = abs(sin((v_world_pos.x + v_world_pos.z) * 3.4 + v_world_pos.y * 4.1));
	float hatch_b = abs(sin((v_world_pos.x - v_world_pos.z) * 3.4 - v_world_pos.y * 4.1));
	float cliff_ink = smoothstep(0.90, 0.99, max(hatch_a, hatch_b)) * smoothstep(0.46, 0.82, slope) * woodcut_ink * 0.40;
	col = mix(col, vec3(0.085, 0.060, 0.042), cliff_ink);

	// Moist darkening along Tiber riverbanks & Tyrrhenian coast
	float bank_damp = 1.0 - smoothstep(-0.12, 0.48, v_world_pos.y);
	col *= mix(1.0, 0.74, bank_damp * clamp(w_grs + w_wet, 0.0, 1.0) * 0.85);

	// Subtle warm horizon darkening near outer borders so terrain meets perimeter mountains seamlessly
	float edge_bx = smoothstep(64.0, 96.0, abs(v_world_pos.x));
	float edge_bz = smoothstep(42.0, 66.0, abs(v_world_pos.z));
	float horizon_edge = max(edge_bx, edge_bz);
	col = mix(col, col * vec3(0.58, 0.54, 0.48), horizon_edge * 0.65);

	ALBEDO = col;
	NORMAL_MAP = clamp(nrm, vec3(0.0), vec3(1.0));
	float rock_depth = mix(normal_depth * mix(0.75, 1.15, closeup_w), 1.40 * mix(0.85, 1.20, closeup_w), w_rok);
	NORMAL_MAP_DEPTH = rock_depth;
	float base_rgh = mix(0.90, 0.80, w_rok);
	ROUGHNESS = mix(base_rgh, 0.34, clamp(w_wet * 0.6 + bank_damp * 0.6, 0.0, 1.0));
	METALLIC = 0.0;
}
