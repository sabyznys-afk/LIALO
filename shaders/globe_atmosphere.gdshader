shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform vec3 rim_color_gold = vec3(0.94, 0.76, 0.40);
uniform vec3 rim_color_azure = vec3(0.28, 0.64, 0.88);
uniform vec3 rim_color_night = vec3(0.11, 0.22, 0.42);
uniform float intensity = 0.62;
uniform float time_sec = 0.0;
uniform float pulse_strength = 1.0;

varying vec3 v_world_norm;

void vertex() {
	v_world_norm = normalize(VERTEX);
}

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// Peak Rayleigh limb scattering right outside the planet silhouette, fading smoothly to zero at outer mesh edge
	float limb_band = pow(1.0 - ndotv, 2.2) * smoothstep(0.03, 0.36, ndotv);
	float sun_lit = smoothstep(-0.45, 0.55, dot(normalize(v_world_norm), normalize(sun_dir)));
	// 5. Atmospheric light pulse wave sweeping calmly across the planetary limb
	float pulse_wave = 0.90 + 0.10 * sin(time_sec * 0.85 + v_world_norm.y * 3.8 + v_world_norm.x * 2.2);
	vec3 day_col = mix(rim_color_azure, rim_color_gold, smoothstep(0.18, 0.62, 1.0 - ndotv));
	vec3 col = mix(rim_color_night, day_col, sun_lit);
	float sun_mod = mix(0.28, 1.0, sun_lit);
	ALBEDO = col * intensity * pulse_wave * pulse_strength * sun_mod * 1.45;
	ALPHA = clamp(limb_band * 1.85 * intensity * pulse_wave * sun_mod, 0.0, 0.72);
}
