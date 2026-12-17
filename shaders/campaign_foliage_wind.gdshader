shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform float use_tex = 0.0;
uniform float use_vertex_color = 0.0;
uniform vec4 albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float wind_strength = 0.16;
uniform float wind_speed = 1.85;
uniform float anchor_y = 0.05;
uniform float height_span = 1.65;
uniform float gust_scale = 0.24;
uniform float use_leaf_triplanar = 0.0;
uniform float leaf_tex_scale = 0.85;
uniform float leaf_detail_strength = 0.65;
uniform float roughness_val = 0.85;
uniform float reduced_motion = 0.0;

varying vec3 v_world_nrm;
varying vec3 v_local_pos;
varying vec3 v_local_nrm;
varying float v_height_t;
varying float v_inst_hue;

void vertex() {
	vec3 inst_origin = MODEL_MATRIX[3].xyz;
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Per-instance + spatial gust phase so trees/grass sway independently, never in unison
	float inst_phase = inst_origin.x * 0.43 + inst_origin.z * 0.37;
	float wave_phase = world_pos.x * gust_scale + world_pos.z * (gust_scale * 0.82);
	float h_factor = clamp((VERTEX.y - anchor_y) / max(0.25, height_span), 0.0, 1.35);
	h_factor = h_factor * h_factor;

	float motion = 1.0 - clamp(reduced_motion, 0.0, 1.0);
	float t = TIME * wind_speed + inst_phase + wave_phase;
	float gust = (sin(t) * 0.62 + sin(t * 1.93 + VERTEX.x * 1.7 + VERTEX.z * 1.3) * 0.38) * motion;
	float cross_sway = (cos(t * 0.83 + inst_phase * 0.7) * 0.68 + sin(t * 2.41 + wave_phase) * 0.32) * motion;

	VERTEX.x += gust * wind_strength * h_factor;
	VERTEX.z += cross_sway * wind_strength * 0.68 * h_factor;
	VERTEX.y -= abs(gust) * wind_strength * 0.12 * h_factor;

	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_local_pos = VERTEX;
	v_local_nrm = abs(normalize(NORMAL));
	v_height_t = clamp(h_factor, 0.0, 1.0);
	v_inst_hue = fract(sin(dot(inst_origin.xz, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 base_col = albedo_tint.rgb;
	if (use_vertex_color > 0.5) {
		base_col *= pow(max(COLOR.rgb, vec3(0.0)), vec3(1.85)) * 1.05;
	}
	if (use_leaf_triplanar > 0.5) {
		vec3 w = v_local_nrm / max(0.001, v_local_nrm.x + v_local_nrm.y + v_local_nrm.z);
		vec3 tx = texture(albedo_tex, v_local_pos.zy * leaf_tex_scale).rgb;
		vec3 ty = texture(albedo_tex, v_local_pos.xz * leaf_tex_scale).rgb;
		vec3 tz = texture(albedo_tex, v_local_pos.xy * leaf_tex_scale).rgb;
		vec3 leaf_s = tx * w.x + ty * w.y + tz * w.z;
		// Remap around neutral midtone so leaves read vividly without darkening canopies to mud
		vec3 leaf_mod = mix(vec3(1.0), leaf_s * 1.32, leaf_detail_strength);
		base_col *= clamp(leaf_mod, vec3(0.45), vec3(1.38));
	} else if (use_tex > 0.5) {
		base_col *= texture(albedo_tex, UV).rgb;
	}
	// Subtle organic per-instance warm/cool olive variation
	vec3 tint_var = mix(vec3(0.92, 0.96, 0.88), vec3(1.09, 1.03, 0.88), v_inst_hue);
	base_col *= tint_var;
	float sun_lift = smoothstep(-0.20, 0.90, v_world_nrm.y) * 0.28 + v_height_t * 0.16;
	base_col *= (0.76 + sun_lift);
	ALBEDO = base_col;
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
}
