shader_type spatial;
// 5x Detail Woodcut Mandala & Etched Arcane Shockwave Ring (GL Compatibility safe).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec4 ring_color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float thickness = 0.10;
uniform float intensity = 1.6;
uniform float spokes = 0.0; // >0 adds etched rune spokes + starlight nodes

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	float p_sqrt = sqrt(clamp(progress, 0.0, 1.0));
	float radius = mix(0.08, 0.95, p_sqrt);
	float wobble = sin(ang * 7.0 - progress * 8.0 + TIME * 4.5) * 0.018 * (1.0 - progress * 0.5);
	float r_eff = r + wobble;

	// 1) Primary blazing shockwave arc
	float w = thickness * (1.0 - progress * 0.52);
	float main_band = smoothstep(w, 0.0, abs(r_eff - radius));

	// 2) Secondary lagging counter-rotating etched filigree ring
	float inner_rad = radius * 0.66;
	float inner_seg = 0.55 + 0.45 * sin(ang * 12.0 + TIME * 5.0);
	float inner_band = smoothstep(w * 0.65, 0.0, abs(r - inner_rad)) * inner_seg * 0.72;

	// 3) Outer dotted compass ring with crisp glowing cardinal nodes
	float outer_rad = min(0.98, radius * 1.14);
	float outer_dashes = smoothstep(0.2, 0.75, cos(ang * 16.0 - TIME * 3.5));
	float outer_band = smoothstep(w * 0.45, 0.0, abs(r - outer_rad)) * outer_dashes * 0.65;

	float inner_glow = smoothstep(radius, 0.0, r) * 0.22 * (1.0 - progress);
	float rays = 0.0;
	float nodes = 0.0;
	if (spokes > 0.0) {
		float sp_ang = ang + TIME * 1.2;
		rays = smoothstep(0.84, 1.0, abs(sin(sp_ang * spokes))) * smoothstep(radius + 0.06, radius * 0.30, r) * smoothstep(0.05, radius * 0.45, r);
		float n_wave = pow(max(0.0, cos(sp_ang * spokes)), 12.0);
		nodes = n_wave * smoothstep(w * 1.35, 0.0, abs(r - radius)) * 1.15;
	}

	float fade = 1.0 - smoothstep(0.58, 1.0, progress);
	float a = (main_band + inner_band + outer_band + inner_glow + rays * 0.72 + nodes) * fade;
	vec3 hot_col = mix(ring_color.rgb, vec3(1.0, 0.96, 0.82), clamp(main_band * 0.55 + nodes * 0.75, 0.0, 1.0));
	ALBEDO = hot_col * intensity * a;
	ALPHA = clamp(a, 0.0, 1.0);
}
