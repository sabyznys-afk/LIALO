shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform vec3 rim_color_gold = vec3(0.92, 0.72, 0.34);
uniform vec3 rim_color_azure = vec3(0.28, 0.58, 0.78);
uniform float intensity = 0.72;
uniform float time_sec = 0.0;

void fragment() {
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 3.2);
	float shimmer = 0.94 + 0.06 * sin(time_sec * 1.4 + NORMAL.y * 4.0);
	vec3 col = mix(rim_color_azure, rim_color_gold, smoothstep(0.25, 0.85, fresnel));
	ALBEDO = col * fresnel * intensity * shimmer;
	ALPHA = clamp(fresnel * intensity, 0.0, 0.85);
}
