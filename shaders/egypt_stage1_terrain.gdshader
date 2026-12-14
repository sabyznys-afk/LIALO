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

uniform float macro_scale = 0.075;
uniform float micro_scale = 0.38;
uniform float normal_depth = 1.15;
uniform float woodcut_ink = 0.24;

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
	vec3 c_mic = tri_sample(t, p, n_abs, micro_scale);
	return mix(c_mac, c_mac * 0.58 + c_mic * 0.48, detail_mix);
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
	float steep_cli = smoothstep(0.28, 0.62, slope);
	float closeup_w = 1.0 - smoothstep(10.0, 56.0, v_view_dist);

	// Blend weights from baked Blender biome attributes + slope & elevation physics
	float w_wet = clamp(v_biome.a * smoothstep(0.62, -0.35, v_world_pos.y), 0.0, 1.0);
	float w_bed = clamp(v_biome.b * 0.72 + steep_cli * 0.92, 0.0, 1.0);
	float w_fer = clamp(v_biome.r * (1.0 - steep_cli * 0.85) * (1.0 - w_wet * 0.55), 0.0, 1.0);
	float w_dun = clamp(v_biome.g * (1.0 - w_fer * 0.75) * (1.0 - w_bed * 0.55), 0.02, 1.0);

	float w_sum = max(w_fer + w_dun + w_bed + w_wet, 0.0001);
	w_fer /= w_sum;
	w_dun /= w_sum;
	w_bed /= w_sum;
	w_wet /= w_sum;

	float mic_k = mix(0.28, 0.72, closeup_w);
	vec3 alb_fer = tri_detail(tex_fertile, v_world_pos, n_abs, mic_k) * vec3(0.72, 1.06, 0.56);
	vec3 alb_dun = tri_detail(tex_dune, v_world_pos, n_abs, mic_k) * vec3(0.96, 0.82, 0.62);
	vec3 alb_bed = tri_detail(tex_bedrock, v_world_pos, n_abs, mic_k) * vec3(0.88, 0.69, 0.50);
	vec3 alb_wet = tri_detail(tex_wet, v_world_pos, n_abs, mic_k) * vec3(0.68, 0.58, 0.44);

	vec3 nrm_fer = tri_sample(norm_fertile, v_world_pos, n_abs, mix(macro_scale, micro_scale, closeup_w * 0.65));
	vec3 nrm_dun = tri_sample(norm_dune, v_world_pos, n_abs, mix(macro_scale, micro_scale, closeup_w * 0.72));
	vec3 nrm_bed = tri_sample(norm_bedrock, v_world_pos, n_abs, mix(macro_scale, micro_scale, closeup_w * 0.65));
	vec3 nrm_wet = tri_sample(norm_wet, v_world_pos, n_abs, mix(macro_scale, micro_scale, closeup_w * 0.70));

	vec3 col = alb_fer * w_fer + alb_dun * w_dun + alb_bed * w_bed + alb_wet * w_wet;
	vec3 nrm = nrm_fer * w_fer + nrm_dun * w_dun + nrm_bed * w_bed + nrm_wet * w_wet;

	// Subtle desert sunlight warmth on high dune crests + woodcut cross-hatching strictly on steep cliffs
	float crest_boost = smoothstep(3.2, 8.8, v_world_pos.y) * w_dun * 0.12;
	col *= (1.0 + crest_boost);

	float hatch_a = abs(sin((v_world_pos.x + v_world_pos.z) * 4.2 + v_world_pos.y * 5.0));
	float hatch_b = abs(sin((v_world_pos.x - v_world_pos.z) * 4.2 - v_world_pos.y * 5.0));
	float cliff_ink = smoothstep(0.88, 0.99, max(hatch_a, hatch_b)) * smoothstep(0.48, 0.80, slope) * woodcut_ink;
	col = mix(col, vec3(0.09, 0.06, 0.04), cliff_ink);

	// Moist river shoreline darkening near water Y=0
	float bank_damp = 1.0 - smoothstep(-0.15, 0.42, v_world_pos.y);
	col *= mix(1.0, 0.74, bank_damp * 0.75);

	ALBEDO = col;
	NORMAL_MAP = clamp(nrm, vec3(0.0), vec3(1.0));
	NORMAL_MAP_DEPTH = normal_depth * mix(0.55, 0.95, closeup_w);
	ROUGHNESS = mix(0.92, 0.34, clamp(w_wet * 0.8 + bank_damp * 0.7, 0.0, 1.0));
	METALLIC = 0.0;
}
