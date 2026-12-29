shader_type spatial;
render_mode cull_back;
// Living Table 2.0 triplanar PBR crossfade shader (OpenGL 3.3 GL Compatibility safe).
// Smoothly interpolates wood / leather textures, normal maps, tint, roughness, and metallic
// across blend_t in [0.0, 1.0] with zero popping during non-instant era transitions.

uniform sampler2D tex_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_b : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D norm_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D norm_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float use_tex_a = 1.0;
uniform float use_tex_b = 1.0;
uniform float use_norm_a = 0.0;
uniform float use_norm_b = 0.0;
uniform vec4 col_a : source_color = vec4(0.26, 0.16, 0.095, 1.0);
uniform vec4 col_b : source_color = vec4(0.26, 0.16, 0.095, 1.0);
uniform float rough_a = 0.56;
uniform float rough_b = 0.56;
uniform float metal_a = 0.06;
uniform float metal_b = 0.06;
uniform float world_scale = 0.72;
uniform float blend_t : hint_range(0.0, 1.0) = 1.0;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;

vec3 sample_triplanar(sampler2D s, vec3 p, vec3 w) {
	vec3 sx = texture(s, p.zy * world_scale).rgb;
	vec3 sy = texture(s, p.xz * world_scale).rgb;
	vec3 sz = texture(s, p.xy * world_scale).rgb;
	return sx * w.x + sy * w.y + sz * w.z;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(v_world_nrm);
	vec3 w = pow(an, vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);

	vec3 ta = mix(vec3(1.0), sample_triplanar(tex_a, v_world_pos, w), use_tex_a);
	vec3 tb = mix(vec3(1.0), sample_triplanar(tex_b, v_world_pos, w), use_tex_b);
	vec3 ca = col_a.rgb * ta;
	vec3 cb = col_b.rgb * tb;

	float t = clamp(blend_t, 0.0, 1.0);
	ALBEDO = mix(ca, cb, t);
	ROUGHNESS = mix(rough_a, rough_b, t);
	METALLIC = mix(metal_a, metal_b, t);

	float n_weight = mix(use_norm_a, use_norm_b, t);
	if (n_weight > 0.01) {
		vec3 na = mix(vec3(0.5, 0.5, 1.0), sample_triplanar(norm_a, v_world_pos, w), use_norm_a);
		vec3 nb = mix(vec3(0.5, 0.5, 1.0), sample_triplanar(norm_b, v_world_pos, w), use_norm_b);
		NORMAL_MAP = mix(na, nb, t);
		NORMAL_MAP_DEPTH = 0.72 * n_weight;
	}
}
