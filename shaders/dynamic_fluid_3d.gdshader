shader_type spatial;
// Dynamic Physically Reactive 3D Fluid Surface Shader (Godot 4.7 GL Compatibility).
// Drives live vertex slosh, radial ripple waves, analytical normals, ink foam meniscus & wet gouache specular.
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform float time_sec = 0.0;
uniform float slosh_amp : hint_range(0.0, 0.12) = 0.018;
uniform float slosh_freq : hint_range(0.5, 16.0) = 6.2;
uniform vec2 tilt_vec = vec2(0.0, 0.0);
uniform float splash_burst : hint_range(0.0, 2.5) = 0.0;

uniform vec4 base_color : source_color = vec4(0.72, 0.04, 0.09, 1.0);
uniform vec4 deep_color : source_color = vec4(0.18, 0.01, 0.03, 1.0);
uniform vec4 rim_glow : source_color = vec4(1.0, 0.24, 0.28, 1.0);
uniform vec4 ink_color : source_color = vec4(0.05, 0.02, 0.03, 1.0);
uniform float meniscus_radius : hint_range(0.01, 1.0) = 0.029;
uniform float viscosity : hint_range(0.2, 3.0) = 1.0;
uniform float fill_amount : hint_range(0.0, 1.0) = 1.0;
uniform vec4 tint_override : source_color = vec4(0.0, 0.0, 0.0, 0.0);

varying vec2 v_local_xz;
varying float v_crest;

float fluid_h(vec2 xz, float t) {
	float r = length(xz) / max(meniscus_radius, 0.004);
	float ang = atan(xz.y, xz.x);
	float slosh = (xz.x * tilt_vec.x + xz.y * tilt_vec.y) * 1.85;
	float rad_w = sin(r * 9.5 - t * slosh_freq / viscosity) * 0.42;
	float swirl_w = sin(ang * 3.0 + t * (slosh_freq * 0.65) + r * 4.2) * 0.34 * clamp(r, 0.0, 1.0);
	float jump_w = cos(r * 15.0 - t * 11.5) * (0.28 + splash_burst * 0.55) * smoothstep(0.15, 0.95, r);
	return slosh + (rad_w + swirl_w + jump_w) * slosh_amp * (1.0 + splash_burst * 0.65);
}

void vertex() {
	vec2 xz = VERTEX.xz;
	float h0 = fluid_h(xz, time_sec);
	float eps = max(meniscus_radius * 0.04, 0.0012);
	float hx = fluid_h(xz + vec2(eps, 0.0), time_sec);
	float hz = fluid_h(xz + vec2(0.0, eps), time_sec);

	VERTEX.xz *= mix(0.32, 1.0, sqrt(clamp(fill_amount, 0.0, 1.0)));
	VERTEX.y += h0 - (1.0 - clamp(fill_amount, 0.0, 1.0)) * 0.14;
	NORMAL = normalize(vec3(-(hx - h0) / eps, 1.0, -(hz - h0) / eps));
	v_local_xz = xz;
	v_crest = clamp(h0 / max(slosh_amp, 0.002), -1.0, 1.5);
}

void fragment() {
	if (fill_amount <= 0.02) {
		discard;
	}
	float r = clamp(length(v_local_xz) / max(meniscus_radius, 0.004), 0.0, 1.0);
	float ang = atan(v_local_xz.y, v_local_xz.x);

	// Animated surface swirl ribbons
	float swirl = sin(ang * 4.0 + time_sec * 3.4 - r * 8.0) * 0.5 + 0.5;
	float vein = smoothstep(0.58, 0.92, swirl * (0.5 + 0.5 * v_crest));

	vec3 col = mix(deep_color.rgb, base_color.rgb, smoothstep(0.08, 0.78, r) * 0.65 + vein * 0.45);
	col = mix(col, rim_glow.rgb, clamp(v_crest * 0.42 + vein * 0.25, 0.0, 0.72));
	col = mix(col, tint_override.rgb, clamp(tint_override.a, 0.0, 1.0));

	// Dark calligraphic meniscus outline near vessel rim
	float ink_rim = smoothstep(0.86, 0.99, r);
	col = mix(col, ink_color.rgb, ink_rim * 0.85);

	ALBEDO = col;
	ROUGHNESS = 0.08;
	METALLIC = 0.06;
	EMISSION = rim_glow.rgb * (0.14 + clamp(v_crest, 0.0, 1.0) * 0.42 + splash_burst * 0.28);
}

void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	vec3 H = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, H), 0.0);
	float wet_spec = smoothstep(0.32, 0.46, pow(ndh, 42.0)) * 1.45;
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * (0.35 + ndl * 0.85) * ATTENUATION;
	SPECULAR_LIGHT += vec3(1.0, 0.95, 0.92) * LIGHT_COLOR * wet_spec * ATTENUATION;
}
