shader_type spatial;
// Antique Baroque Silvered Magic Mirror Surface Shader (Godot 4.7 GL Compatibility).
// Features beveled silver mirror rim glints, studio diagonal glass reflections,
// antiqued mercury foxing patina, dark inked inner edge, and swirling arcane portal depth.
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 mirror_tint : source_color = vec4(0.08, 0.14, 0.24, 1.0);
uniform vec4 reflection_tint : source_color = vec4(0.68, 0.86, 0.98, 1.0);
uniform vec4 vortex_color : source_color = vec4(0.28, 0.82, 1.0, 1.0);
uniform vec4 bevel_gold : source_color = vec4(0.75, 0.68, 0.56, 1.0);
uniform float time_sec = 0.0;
uniform float portal_intensity : hint_range(0.0, 2.0) = 0.65;
uniform bool is_shard_layer = false;

varying vec2 v_uv;
varying vec3 v_local_pos;

void vertex() {
	v_uv = UV;
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 N = normalize(NORMAL);
	vec3 V = normalize(VIEW);
	vec3 R = reflect(-V, N);
	float ndv = clamp(dot(N, V), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 2.2);

	vec2 c_uv = (v_uv - vec2(0.5)) * 2.0;
	float r = length(c_uv);
	float ang = atan(c_uv.y, c_uv.x);

	// Crisp diagonal antique mirror glass reflection streaks (high contrast dark-silver glass!)
	float diag_a = smoothstep(0.56, 0.72, sin(R.x * 2.4 + R.y * 1.6 + c_uv.x * 3.8 + c_uv.y * 2.6)) *
		(1.0 - smoothstep(0.84, 0.96, sin(R.x * 2.4 + R.y * 1.6 + c_uv.x * 3.8 + c_uv.y * 2.6)));
	float diag_b = smoothstep(0.78, 0.94, cos(R.x * 4.4 - R.y * 2.8 + c_uv.x * 5.2 - c_uv.y * 3.6)) * 0.55;
	float diag_c = smoothstep(0.18, 0.28, abs(c_uv.x * 0.8 + c_uv.y * 0.6 + R.x * 0.25)) < 0.5 ? 0.28 : 0.0;
	float reflection_band = clamp(diag_a * 0.85 + diag_b + diag_c * 0.5, 0.0, 1.0);

	// Antiqued mercury silvering patina near outer glass edge
	vec3 patina_tex = texture(albedo_tex, v_uv * 2.2).rgb;
	float foxing = smoothstep(0.58, 0.96, r) * (0.35 + (1.0 - patina_tex.r) * 0.45);

	// Outer chamfered mirror bevel glint + crisp hand-inked border
	float bevel_glint = smoothstep(0.80, 0.90, r) * (1.0 - smoothstep(0.92, 0.99, r));
	float ink_outline = smoothstep(0.92, 0.985, r);

	// Inner swirling arcane mirror depth vortex (kept rich deep indigo-teal so reflections pop!)
	float swirl_a = sin(ang * 4.0 - time_sec * 2.8 + r * 9.5);
	float swirl_b = cos(ang * 3.0 + time_sec * 1.9 - r * 7.0);
	float vortex = clamp((swirl_a * 0.5 + swirl_b * 0.5) * 0.5 + 0.5, 0.0, 1.0);
	float core_mask = (1.0 - smoothstep(0.15, 0.84, r)) * smoothstep(0.05, 0.35, r);
	float arcane_pulse = pow(vortex, 2.8) * core_mask * portal_intensity;

	vec3 col = mix(mirror_tint.rgb, reflection_tint.rgb, reflection_band * 0.68 + fresnel * 0.35);
	col = mix(col, bevel_gold.rgb * 0.65, foxing * 0.25);
	col = mix(col, vec3(0.92, 0.97, 1.0), bevel_glint * 0.80);
	col += vortex_color.rgb * arcane_pulse * 0.52;
	col = mix(col, vec3(0.02, 0.03, 0.06), ink_outline * 0.88);

	ALBEDO = col;
	ROUGHNESS = 0.08;
	METALLIC = 0.86;
	EMISSION = vortex_color.rgb * (arcane_pulse * 0.45 + fresnel * 0.14 + bevel_glint * 0.18);
	if (is_shard_layer) {
		ALPHA = clamp(0.32 + fresnel * 0.42 + reflection_band * 0.28 + bevel_glint * 0.35, 0.25, 0.88);
	} else {
		ALPHA = 1.0;
	}
}

void light() {
	vec3 H = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, H), 0.0);
	float sharp_glint = smoothstep(0.72, 0.84, pow(ndh, 64.0)) * 0.72;
	float broad_sheen = pow(ndh, 18.0) * 0.18;
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * max(dot(NORMAL, LIGHT), 0.0) * 0.36 * ATTENUATION;
	SPECULAR_LIGHT += vec3(0.90, 0.96, 1.0) * LIGHT_COLOR * (sharp_glint + broad_sheen) * ATTENUATION;
}
