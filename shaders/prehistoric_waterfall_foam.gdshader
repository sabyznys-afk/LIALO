shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Expanding concentric plunge-pool whitewater foam & downstream churn (P8-13, OpenGL 3.3 safe).

uniform vec4 col_foam : source_color = vec4(0.90, 0.95, 0.96, 1.0);
uniform vec4 col_mist : source_color = vec4(0.74, 0.86, 0.88, 1.0);
uniform float flow_speed = 1.65;
uniform float reduced_motion = 0.0;

varying vec2 v_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 41.3);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.56 + vnoise(p * 2.1 + vec2(2.7, 5.1)) * 0.29 + vnoise(p * 4.3 - vec2(1.9, 3.3)) * 0.15;
}

void vertex() {
	v_uv = UV;
}

void fragment() {
	float t = TIME * flow_speed * (1.0 - reduced_motion);

	// Impact center near top-middle of receiving pool UV (0.5, 0.18), stretching downstream toward +Y (1.0)
	vec2 d_imp = vec2((v_uv.x - 0.5) * 1.15, (v_uv.y - 0.18) * 1.85);
	float dist = length(d_imp);

	float n_warp = fbm(vec2(v_uv.x * 5.0, v_uv.y * 3.8 - t * 0.82));
	float n_fine = fbm(vec2(v_uv.x * 11.0 + n_warp * 0.9, v_uv.y * 7.5 - t * 1.35));

	// Core churn right beneath waterfall impact
	float core = smoothstep(0.46, 0.05, dist) * (0.72 + 0.28 * n_fine);

	// Expanding concentric whitewater rings fading into the calm river downstream
	float rings = sin(dist * 22.0 - t * 3.2 + n_warp * 3.0) * 0.5 + 0.5;
	float ring_mask = smoothstep(0.54, 0.90, rings) * smoothstep(0.95, 0.18, dist) * (1.0 - smoothstep(0.0, 0.12, dist) * 0.3);

	// Downstream aerated whitewater tongue
	float tongue_x = 1.0 - smoothstep(0.08, 0.44, abs(v_uv.x - 0.5));
	float tongue_y = smoothstep(0.04, 0.22, v_uv.y) * smoothstep(0.98, 0.34, v_uv.y);
	float tongue = tongue_x * tongue_y * smoothstep(0.36, 0.78, n_fine);

	// Clean oval fade so outer quad never clips visibly
	float oval_fade = smoothstep(0.50, 0.16, abs(v_uv.x - 0.5)) * smoothstep(0.0, 0.12, v_uv.y) * smoothstep(1.0, 0.68, v_uv.y);

	float foam = clamp(core * 0.92 + ring_mask * 0.48 + tongue * 0.55, 0.0, 0.92);
	ALBEDO = mix(col_mist.rgb, col_foam.rgb, clamp(core + ring_mask * 0.5, 0.0, 1.0));
	ALPHA = foam * oval_fade * 0.88;
}
