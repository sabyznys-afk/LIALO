shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_fertile : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_fertile : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D tex_dune : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_dune : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D tex_bedrock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_bedrock : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D tex_wet : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_wet : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float macro_scale = 0.048;
uniform float micro_scale = 0.34;
uniform float normal_depth = 1.25;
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
	vec3 mac_anti = mix(c_mac, c_rot, 0.36);
	vec3 c_mic = tri_sample(t, p, n_abs, micro_scale);
	return mix(mac_anti, mac_anti * 0.56 + c_mic * 0.50, detail_mix);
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

	// R=fertile, G=dune sand, B=rocky desert/cliff, A=wet silt/wadi bed
	float w_wet = clamp(v_biome.a * smoothstep(1.2, -0.45, v_world_pos.y) + v_biome.a * 0.35, 0.0, 1.0);
	float w_bed = clamp(v_biome.b * 0.85 + steep_cli * 0.94, 0.0, 1.0);
	float w_fer = clamp(v_biome.r * (1.0 - steep_cli * 0.88) * (1.0 - w_wet * 0.45), 0.0, 1.0);
	float w_dun = clamp(v_biome.g * (1.0 - w_fer * 0.78) * (1.0 - w_bed * 0.58), 0.02, 1.0);

	float w_sum = max(w_fer + w_dun + w_bed + w_wet, 0.0001);
	w_fer /= w_sum;
	w_dun /= w_sum;
	w_bed /= w_sum;
	w_wet /= w_sum;

	float mic_k = mix(0.32, 0.68, closeup_w);
	vec3 alb_fer = tri_detail(tex_fertile, v_world_pos, n_abs, mic_k) * vec3(0.68, 1.04, 0.54);
	vec3 alb_dun = tri_detail(tex_dune, v_world_pos, n_abs, mic_k) * vec3(1.02, 0.85, 0.62);
	vec3 alb_bed = tri_detail(tex_bedrock, v_world_pos, n_abs, mic_k) * vec3(0.86, 0.67, 0.48);
	vec3 alb_wet = tri_detail(tex_wet, v_world_pos, n_abs, mic_k) * vec3(0.70, 0.58, 0.43);

	// Fixed-scale macro + micro normal blend (eliminates UV swimming when camera moves/zooms)
	float nrm_mic_w = mix(0.24, 0.62, closeup_w);
	vec3 nrm_fer = mix(tri_sample(norm_fertile, v_world_pos, n_abs, macro_scale), tri_sample(norm_fertile, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_dun = mix(tri_sample(norm_dune, v_world_pos, n_abs, macro_scale), tri_sample(norm_dune, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_bed = mix(tri_sample(norm_bedrock, v_world_pos, n_abs, macro_scale), tri_sample(norm_bedrock, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_wet = mix(tri_sample(norm_wet, v_world_pos, n_abs, macro_scale), tri_sample(norm_wet, v_world_pos, n_abs, micro_scale), nrm_mic_w);

	vec3 col = alb_fer * w_fer + alb_dun * w_dun + alb_bed * w_bed + alb_wet * w_wet;
	vec3 nrm = nrm_fer * w_fer + nrm_dun * w_dun + nrm_bed * w_bed + nrm_wet * w_wet;

	// Crisp multi-scale wind-sculpted sand ripples & barchan dune slip-face contrast
	float wind_rip_macro = sin(v_world_pos.x * 1.45 + v_world_pos.z * 0.72 + sin(v_world_pos.z * 0.35) * 1.8);
	float wind_rip_fine = sin(v_world_pos.x * 5.8 + v_world_pos.z * 2.6 + sin(v_world_pos.z * 0.9) * 1.6);
	float wind_rip = wind_rip_macro * 0.55 + wind_rip_fine * 0.45 * (0.45 + 0.55 * closeup_w);
	col *= (1.0 + wind_rip * w_dun * 0.068);
	col = mix(col, col * vec3(0.92, 0.84, 0.80), clamp(-wind_rip, 0.0, 1.0) * w_dun * 0.14);
	nrm.x = clamp(nrm.x + wind_rip * w_dun * 0.11, 0.0, 1.0);

	// Horizontal sandstone sedimentary strata bands on rocky cliffs
	float strata = 0.5 + 0.5 * sin(v_world_pos.y * 5.8 + sin(v_world_pos.x * 0.25 + v_world_pos.z * 0.25) * 1.4);
	col *= mix(1.0, 0.84 + 0.24 * strata, steep_cli * 0.65);

	// Warm sunlight highlights on high dune crests & plateaus
	float crest_boost = smoothstep(1.8, 5.2, v_world_pos.y) * w_dun * 0.14;
	col *= (1.0 + crest_boost);

	// Restrained Woodcut Renaissance cross-hatching on steep sandstone cliffs
	float hatch_a = abs(sin((v_world_pos.x + v_world_pos.z) * 3.8 + v_world_pos.y * 4.6));
	float hatch_b = abs(sin((v_world_pos.x - v_world_pos.z) * 3.8 - v_world_pos.y * 4.6));
	float cliff_ink = smoothstep(0.88, 0.99, max(hatch_a, hatch_b)) * smoothstep(0.42, 0.78, slope) * woodcut_ink;
	col = mix(col, vec3(0.10, 0.065, 0.04), cliff_ink);

	// Moist darkening along Nile & Oasis shorelines (Y near 0)
	float bank_damp = 1.0 - smoothstep(-0.12, 0.48, v_world_pos.y);
	col *= mix(1.0, 0.72, bank_damp * clamp(w_fer + w_wet, 0.0, 1.0) * 0.85);

	ALBEDO = col;
	NORMAL_MAP = clamp(nrm, vec3(0.0), vec3(1.0));
	NORMAL_MAP_DEPTH = normal_depth * mix(0.58, 1.0, closeup_w);
	ROUGHNESS = mix(0.92, 0.36, clamp(w_wet * 0.6 + bank_damp * 0.6, 0.0, 1.0));
	METALLIC = 0.0;
}
