shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform vec3 rim_color_gold = vec3(0.92, 0.74, 0.38);
uniform vec3 rim_color_azure = vec3(0.26, 0.56, 0.82);
uniform vec3 rim_color_night = vec3(0.10, 0.20, 0.36);
uniform float intensity = 0.54;
uniform float time_sec = 0.0;

varying vec3 v_world_norm;

void vertex() {
	v_world_norm = normalize(VERTEX);
}

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 3.3);
	float sun_lit = smoothstep(-0.35, 0.55, dot(normalize(v_world_norm), normalize(sun_dir)));
	float shimmer = 0.96 + 0.04 * sin(time_sec * 1.1 + NORMAL.y * 3.5);
	vec3 day_col = mix(rim_color_azure, rim_color_gold, smoothstep(0.32, 0.88, fresnel));
	vec3 col = mix(rim_color_night, day_col, sun_lit);
	float sun_mod = mix(0.30, 1.0, sun_lit);
	ALBEDO = col * fresnel * intensity * shimmer * sun_mod;
	ALPHA = clamp(fresnel * intensity * sun_mod, 0.0, 0.62);
}
