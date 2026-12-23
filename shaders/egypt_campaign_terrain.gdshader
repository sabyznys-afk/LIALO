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

uniform sampler2D tex_gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_gravel : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D tex_ochre : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_ochre : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D tex_scree : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_scree : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float macro_scale = 0.032;
uniform float micro_scale = 0.16;
uniform float normal_depth = 1.05;
uniform float woodcut_ink = 0.18;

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
	return mix(mac_anti, mac_anti * 0.50 + c_mic * 0.44, detail_mix);
}

float hash21_e(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
	return fract(p.x * p.y);
}

float vnoise_e(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21_e(i), hash21_e(i + vec2(1.0, 0.0)), f.x),
		mix(hash21_e(i + vec2(0.0, 1.0)), hash21_e(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm2_e(vec2 p) {
	return vnoise_e(p) * 0.58 + vnoise_e(p * 2.13 + vec2(3.7, 1.9)) * 0.28 + vnoise_e(p * 4.47 - vec2(2.1, 5.4)) * 0.14;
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

	// 4 Distinct Desert Surface Zones + Fertile Nile Alluvium + Cliffs:
	//   Zone 1 (tex_dune): Fine wind-rippled golden erg sand (west/south swells)
	//   Zone 2 (tex_gravel): Rougher pale gravelly desert sand (mid-plains & monument outskirts)
	//   Zone 3 (tex_ochre): Darker compacted warm ochre caravan earth & dry wadi beds
	//   Zone 4 (tex_scree / tex_bedrock): Stratified sandstone scree & plateau aprons
	float w_river_wet = clamp(v_biome.a * smoothstep(1.0, -0.45, v_world_pos.y), 0.0, 1.0);
	float w_bed = clamp(v_biome.b * 0.88 + steep_cli * 0.96, 0.0, 1.0);
	float w_fer = clamp(v_biome.r * (1.0 - steep_cli * 0.88) * (1.0 - w_river_wet * 0.45), 0.0, 1.0);
	float w_des_base = clamp(v_biome.g * (1.0 - w_fer * 0.82) * (1.0 - w_bed * 0.62), 0.02, 1.0);

	// Spatial macro & mesoscale zone modulation so each of the 4 desert zones holds crisp visual contrast
	float macro_z = fbm2_e(v_world_pos.xz * 0.024 + vec2(4.2, -2.7));
	float patch_z = fbm2_e(v_world_pos.xz * 0.068 - vec2(1.9, 6.1));
	float trail_ochre = clamp(v_biome.a * smoothstep(0.12, 0.68, v_world_pos.y) * 1.25 + smoothstep(0.54, 0.74, patch_z) * 0.76, 0.0, 1.0);
	float erg_sand_pref = smoothstep(-4.0, -48.0, v_world_pos.x) * 0.62 + smoothstep(0.44, 0.70, macro_z) * 0.78;
	float gravel_pref = smoothstep(0.32, 0.66, 1.0 - macro_z) * 0.84 + (1.0 - smoothstep(14.0, 42.0, abs(v_world_pos.x))) * 0.36;
	float scree_pref = smoothstep(0.08, 0.30, slope) * 0.88 + smoothstep(0.20, 0.68, v_biome.b) * 0.82;

	float w_erg = w_des_base * pow(clamp(erg_sand_pref, 0.02, 1.0), 2.1);
	float w_grv = w_des_base * pow(clamp(gravel_pref, 0.02, 1.0), 2.1);
	float w_och = w_des_base * pow(clamp(trail_ochre, 0.02, 1.0), 2.1) * 1.25;
	float w_scr = w_des_base * pow(clamp(scree_pref, 0.02, 1.0), 2.1) + w_bed * 0.70;

	float w_sum = max(w_fer + w_river_wet + w_bed * 0.55 + w_erg + w_grv + w_och + w_scr, 0.0001);
	w_fer /= w_sum;
	w_river_wet /= w_sum;
	float w_cliff = (w_bed * 0.55) / w_sum;
	w_erg /= w_sum;
	w_grv /= w_sum;
	w_och /= w_sum;
	w_scr /= w_sum;

	float mic_k = mix(0.34, 0.70, closeup_w);
	vec3 alb_fer = tri_detail(tex_fertile, v_world_pos, n_abs, mic_k) * vec3(0.66, 0.95, 0.46);
	vec3 alb_erg = tri_detail(tex_dune, v_world_pos, n_abs, mic_k) * vec3(0.75, 0.60, 0.39);
	vec3 alb_grv = tri_detail(tex_gravel, v_world_pos, n_abs, mic_k) * vec3(0.68, 0.59, 0.46);
	vec3 alb_och = tri_detail(tex_ochre, v_world_pos, n_abs, mic_k) * vec3(0.64, 0.46, 0.30);
	vec3 alb_scr = tri_detail(tex_scree, v_world_pos, n_abs, mic_k) * vec3(0.72, 0.53, 0.36);
	vec3 alb_bed = tri_detail(tex_bedrock, v_world_pos, n_abs, mic_k) * vec3(0.72, 0.56, 0.40);
	vec3 alb_wet = tri_detail(tex_wet, v_world_pos, n_abs, mic_k) * vec3(0.78, 0.66, 0.50);

	float nrm_mic_w = mix(0.26, 0.64, closeup_w);
	vec3 nrm_fer = mix(tri_sample(norm_fertile, v_world_pos, n_abs, macro_scale), tri_sample(norm_fertile, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_erg = mix(tri_sample(norm_dune, v_world_pos, n_abs, macro_scale), tri_sample(norm_dune, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_grv = mix(tri_sample(norm_gravel, v_world_pos, n_abs, macro_scale), tri_sample(norm_gravel, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_och = mix(tri_sample(norm_ochre, v_world_pos, n_abs, macro_scale), tri_sample(norm_ochre, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_scr = mix(tri_sample(norm_scree, v_world_pos, n_abs, macro_scale), tri_sample(norm_scree, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_bed = mix(tri_sample(norm_bedrock, v_world_pos, n_abs, macro_scale), tri_sample(norm_bedrock, v_world_pos, n_abs, micro_scale), nrm_mic_w);
	vec3 nrm_wet = mix(tri_sample(norm_wet, v_world_pos, n_abs, macro_scale), tri_sample(norm_wet, v_world_pos, n_abs, micro_scale), nrm_mic_w);

	vec3 col = alb_fer * w_fer + alb_erg * w_erg + alb_grv * w_grv + alb_och * w_och + alb_scr * w_scr + alb_bed * w_cliff + alb_wet * w_river_wet;
	vec3 nrm = nrm_fer * w_fer + nrm_erg * w_erg + nrm_grv * w_grv + nrm_och * w_och + nrm_scr * w_scr + nrm_bed * w_cliff + nrm_wet * w_river_wet;

	// Natural wind-carved dune shading: sunlit windward crests vs ochre-shadowed leeward slip-faces + sand ripples
	float w_dun = clamp(w_erg + w_grv * 0.6, 0.0, 1.0);
	vec2 wind_dir = normalize(vec2(0.84, 0.54));
	float wind_face = dot(normalize(n_w.xz + vec2(0.0001, 0.0)), wind_dir) * clamp(slope * 3.8, 0.0, 1.0);
	float sunlit_wind = clamp(wind_face, 0.0, 1.0);
	float lee_shadow = clamp(-wind_face, 0.0, 1.0);
	// Warm golden highlight on windward slope & soft cool-umber slip-face shadow
	col = mix(col, col * vec3(1.16, 1.10, 0.98), sunlit_wind * w_dun * 0.55);
	col = mix(col, col * vec3(0.76, 0.67, 0.58), lee_shadow * w_dun * 0.62);

	// Distance-faded wind-ripple bands aligned orthogonal to prevailing desert wind
	float rip_warp = sin(v_world_pos.z * 0.10 + v_world_pos.x * 0.04) * 2.2 + fbm2_e(v_world_pos.xz * 0.03) * 2.0;
	float macro_rip = sin(dot(v_world_pos.xz, wind_dir) * 0.42 + rip_warp);
	float fine_rip = sin(dot(v_world_pos.xz, wind_dir) * 2.6 + rip_warp * 1.4);
	float fine_fade = mix(0.18, 0.65, closeup_w);
	col *= (1.0 + macro_rip * w_erg * 0.055 + fine_rip * w_erg * 0.032 * fine_fade);
	col = mix(col, col * vec3(0.92, 0.85, 0.76), clamp(-macro_rip, 0.0, 1.0) * w_erg * 0.09);

	// Perturb normal slightly along fine wind ripples for crisper grazing sunlight on open sand
	nrm.rg += wind_dir * fine_rip * w_erg * 0.09 * fine_fade;

	// Horizontal sandstone sedimentary strata bands on rocky cliffs & scree
	float strata = 0.5 + 0.5 * sin(v_world_pos.y * 5.8 + sin(v_world_pos.x * 0.25 + v_world_pos.z * 0.25) * 1.4);
	col *= mix(1.0, 0.84 + 0.24 * strata, steep_cli * 0.65);

	// Subtle warmth on high dune crests (restrained to avoid bright yellow glare)
	float crest_boost = smoothstep(1.3, 4.2, v_world_pos.y) * w_dun * 0.095;
	col *= (1.0 + crest_boost);

	// Restrained Woodcut Renaissance cross-hatching on steep sandstone cliffs (distance-faded to prevent zoom aliasing)
	float hatch_a = abs(sin((v_world_pos.x + v_world_pos.z) * 3.8 + v_world_pos.y * 4.6));
	float hatch_b = abs(sin((v_world_pos.x - v_world_pos.z) * 3.8 - v_world_pos.y * 4.6));
	float cliff_ink = smoothstep(0.88, 0.99, max(hatch_a, hatch_b)) * smoothstep(0.42, 0.78, slope) * woodcut_ink * mix(0.20, 1.0, closeup_w);
	col = mix(col, vec3(0.10, 0.065, 0.04), cliff_ink);

	// Subtle moist shoreline tint along Nile & Oasis water edges
	float bank_damp = 1.0 - smoothstep(-0.12, 0.48, v_world_pos.y);
	col *= mix(1.0, 0.85, bank_damp * clamp(w_fer + w_river_wet, 0.0, 1.0) * 0.72);

	ALBEDO = min(col, vec3(0.74, 0.66, 0.52));
	NORMAL_MAP = clamp(nrm, vec3(0.0), vec3(1.0));
	NORMAL_MAP_DEPTH = normal_depth * mix(0.45, 0.95, closeup_w);
	ROUGHNESS = mix(0.96, 0.48, clamp(w_river_wet * 0.65 + bank_damp * 0.55, 0.0, 1.0));
	SPECULAR = mix(0.06, 0.35, clamp(w_river_wet * 0.65 + bank_damp * 0.55, 0.0, 1.0));
	METALLIC = 0.0;
}
