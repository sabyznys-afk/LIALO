shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, unshaded;

uniform vec4 col_lit : source_color = vec4(0.98, 0.94, 0.86, 1.0);
uniform vec4 col_shadow : source_color = vec4(0.84, 0.76, 0.66, 1.0);
uniform float opacity = 0.52;

varying vec3 v_world_nrm;

void vertex() {
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(v_world_nrm);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(abs(dot(n, v)), 0.0, 1.0);
	float sun_t = clamp(dot(n, normalize(vec3(0.55, 0.65, 0.45))) * 0.5 + 0.5, 0.0, 1.0);
	float soft_edge = smoothstep(0.24, 0.80, ndotv);
	ALBEDO = mix(col_shadow.rgb, col_lit.rgb, sun_t);
	ALPHA = soft_edge * opacity;
}
