shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

uniform vec4 col_lit : source_color = vec4(1.0, 0.96, 0.88, 1.0);
uniform vec4 col_shadow : source_color = vec4(0.72, 0.78, 0.86, 1.0);
uniform vec3 sun_dir_world = vec3(0.55, 0.62, 0.48);
uniform float opacity = 0.56;

varying vec3 v_world_nrm;

void vertex() {
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n_w = normalize(v_world_nrm);
	// Proper view-space silhouette falloff (no mixed world/view dot!)
	float ndotv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float sun_t = clamp(dot(n_w, normalize(sun_dir_world)) * 0.5 + 0.5, 0.0, 1.0);
	float top_t = clamp(n_w.y * 0.5 + 0.5, 0.0, 1.0);
	float soft_edge = smoothstep(0.18, 0.78, ndotv);
	vec3 tint = mix(col_shadow.rgb, col_lit.rgb, clamp(sun_t * 0.65 + top_t * 0.45, 0.0, 1.0));
	ALBEDO = tint;
	ALPHA = soft_edge * opacity;
}
