shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform vec3 rim_color_gold = vec3(0.98, 0.76, 0.36);
uniform vec3 rim_color_azure = vec3(0.28, 0.66, 0.96);
uniform vec3 rim_color_night = vec3(0.08, 0.18, 0.38);
uniform float intensity = 0.74;
uniform float time_sec = 0.0;
uniform float pulse_strength = 1.0;

varying vec3 v_world_norm;

void vertex() {
	v_world_norm = normalize(VERTEX);
}

void fragment() {
	vec3 n_view = normalize(NORMAL);
	vec3 v_dir = normalize(VIEW);
	vec3 w_norm = normalize(v_world_norm);
	vec3 s_dir = normalize(sun_dir);

	float ndotv = clamp(dot(n_view, v_dir), 0.0, 1.0);
	float fresnel_outer = pow(1.0 - ndotv, 2.75);
	float fresnel_inner = pow(1.0 - ndotv, 5.2);

	float sun_dot = dot(w_norm, s_dir);
	float sun_lit = smoothstep(-0.32, 0.55, sun_dot);
	float terminator_band = exp(-pow((sun_dot + 0.04) * 4.2, 2.0));

	// Rayleigh azure scattering on day limb + warm golden Mie scattering along terminator
	float pulse_wave = 0.92 + 0.08 * sin(time_sec * 0.78 + w_norm.y * 3.4 + w_norm.x * 2.1);
	vec3 rayleigh_col = mix(rim_color_azure, vec3(0.46, 0.80, 1.0), fresnel_inner);
	vec3 day_col = mix(rayleigh_col, rim_color_gold, clamp(terminator_band * 0.78 + fresnel_inner * 0.28, 0.0, 1.0));
	vec3 col = mix(rim_color_night, day_col, sun_lit);

	float sun_mod = mix(0.26, 1.05, sun_lit);
	float alpha_v = (fresnel_outer * 0.72 + fresnel_inner * 0.46) * intensity * pulse_wave * pulse_strength * sun_mod;
	ALBEDO = col * alpha_v * 1.12;
	ALPHA = clamp(alpha_v, 0.0, 0.76);
}
