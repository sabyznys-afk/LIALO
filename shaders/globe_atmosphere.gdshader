shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform vec3 rim_color_gold = vec3(0.84, 0.64, 0.28);
uniform vec3 rim_color_azure = vec3(0.24, 0.48, 0.66);
uniform float intensity = 0.46;
uniform float time_sec = 0.0;

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 3.6);
	float shimmer = 0.95 + 0.05 * sin(time_sec * 1.2 + NORMAL.y * 3.5);
	vec3 col = mix(rim_color_azure, rim_color_gold, smoothstep(0.30, 0.88, fresnel));
	ALBEDO = col * fresnel * intensity * shimmer;
	ALPHA = clamp(fresnel * intensity, 0.0, 0.58);
}
