shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 pillar_color : source_color = vec4(0.45, 0.92, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.90, 0.56, 1.0);
uniform float spin_speed = 2.6;
uniform float intensity = 2.2;
uniform float opacity = 1.0;

void fragment() {
	float v = clamp(UV.y, 0.0, 1.0);
	float u = UV.x;
	float v_fade = smoothstep(0.0, 0.16, v) * (1.0 - smoothstep(0.55, 1.0, v));

	// Twin counter-rotating energy helices + etched arcane rune bands
	float helix_a = smoothstep(0.25, 0.95, sin((u * 6.2831853 * 3.0) + v * 12.0 - TIME * spin_speed * 2.2));
	float helix_b = smoothstep(0.45, 0.98, cos((u * 6.2831853 * 5.0) - v * 16.0 - TIME * spin_speed * 3.1));
	float runes = smoothstep(0.76, 0.96, abs(sin(v * 28.0 - TIME * 4.8)) * abs(cos(u * 6.2831853 * 8.0)));

	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 1.35) * 0.7 + 0.3;

	float energy = (helix_a * 0.55 + helix_b * 0.45 + runes * 0.50) * rim * v_fade;
	vec3 col = mix(pillar_color.rgb, core_color.rgb, clamp(helix_b * 0.5 + runes * 0.65, 0.0, 1.0));

	ALBEDO = col * intensity * energy;
	ALPHA = clamp(energy * opacity, 0.0, 1.0);
}
