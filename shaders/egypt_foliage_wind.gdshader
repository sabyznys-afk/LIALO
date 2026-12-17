shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float use_tex = 0.0;
uniform vec4 albedo_tint : source_color = vec4(0.32, 0.50, 0.20, 1.0);
uniform float wind_strength = 0.165;
uniform float wind_speed = 1.95;
uniform float anchor_y = 0.10;
uniform float roughness_val = 0.86;

varying vec3 v_world_nrm;
varying float v_height_t;

void vertex() {
	vec3 inst_origin = MODEL_MATRIX[3].xyz;
	float phase = inst_origin.x * 0.37 + inst_origin.z * 0.29;
	float h_factor = clamp((VERTEX.y - anchor_y) / 1.35, 0.0, 1.35);
	h_factor = h_factor * h_factor;
	float t = TIME * wind_speed + phase;
	float gust = sin(t) * 0.65 + sin(t * 2.13 + VERTEX.x * 1.4 + VERTEX.z * 1.1) * 0.35;
	VERTEX.x += gust * wind_strength * h_factor;
	VERTEX.z += cos(t * 0.88 + phase * 0.5) * wind_strength * 0.65 * h_factor;
	VERTEX.y -= abs(gust) * wind_strength * 0.14 * h_factor;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_height_t = clamp(VERTEX.y * 0.45, 0.0, 1.0);
}

void fragment() {
	vec3 base_col = albedo_tint.rgb * COLOR.rgb;
	if (use_tex > 0.5) {
		base_col *= texture(albedo_tex, UV).rgb;
	}
	float sun_top = smoothstep(-0.2, 0.9, v_world_nrm.y) * 0.18 + v_height_t * 0.10;
	base_col *= (0.88 + sun_top);
	ALBEDO = base_col;
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
}
