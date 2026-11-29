shader_type spatial;
// Watertight Hand-Drawn Inked Crystal & Glass Shader (Godot 4.7 GL Compatibility).
// Replaces legacy DEPTH_DRAW_DISABLED alpha glass that sorted incorrectly against sand & pillars.
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 glass_tint : source_color = vec4(0.76, 0.91, 0.98, 1.0);
uniform vec4 ink_rim_color : source_color = vec4(0.08, 0.10, 0.14, 1.0);
uniform sampler2D streak_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_streak_tex = false;
uniform float base_alpha : hint_range(0.05, 0.75) = 0.22;
uniform float rim_alpha : hint_range(0.0, 1.0) = 0.66;
uniform float spec_strength : hint_range(0.0, 2.0) = 1.15;

varying vec2 v_uv;

void vertex() {
	v_uv = UV;
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.3);
	float ink_edge = smoothstep(0.62, 0.95, fresnel);
	float streak = use_streak_tex ? (1.0 - texture(streak_tex, v_uv).r) * 0.25 : 0.0;
	float diag_glint = smoothstep(0.72, 0.94, sin(v_uv.x * 9.0 + v_uv.y * 5.0)) * 0.24;

	vec3 col = mix(glass_tint.rgb, vec3(0.96, 0.99, 1.0), fresnel * 0.65 + diag_glint);
	col = mix(col, ink_rim_color.rgb, clamp(ink_edge * 0.55 + streak, 0.0, 0.78));

	ALBEDO = col;
	ROUGHNESS = 0.09;
	METALLIC = 0.14;
	EMISSION = glass_tint.rgb * (fresnel * 0.24 + diag_glint * 0.35);
	ALPHA = clamp(base_alpha + fresnel * rim_alpha + diag_glint * 0.28 + streak * 0.30, 0.16, 0.92);
}

void light() {
	vec3 H = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, H), 0.0);
	float gouache_spec = smoothstep(0.45, 0.56, pow(ndh, 36.0)) * spec_strength;
	DIFFUSE_LIGHT += glass_tint.rgb * LIGHT_COLOR * max(dot(NORMAL, LIGHT), 0.0) * 0.35 * ATTENUATION;
	SPECULAR_LIGHT += vec3(1.0, 0.98, 0.92) * LIGHT_COLOR * gouache_spec * ATTENUATION;
}
