shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// OpenGL 3.3 safe animated cascading waterfall ribbon for Prehistoric Ukraine Desna River (P8-13).
// Zero extra lights required.

uniform vec4 col_deep : source_color = vec4(0.08, 0.25, 0.31, 1.0);
uniform vec4 col_mid : source_color = vec4(0.22, 0.48, 0.54, 1.0);
uniform vec4 col_foam : source_color = vec4(0.88, 0.94, 0.95, 1.0);
uniform float flow_speed = 2.65;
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
	return vnoise(p) * 0.55 + vnoise(p * 2.13 + vec2(3.1, 1.7)) * 0.30 + vnoise(p * 4.41 - vec2(2.3, 4.9)) * 0.15;
}

void vertex() {
	v_uv = UV;
	float t = TIME * flow_speed * (1.0 - reduced_motion);
	// Subtle living water flutter across the falling curtain (pinned cleanly at the lip UV.y=0)
	float free_w = smoothstep(0.0, 0.22, UV.y);
	float flutter = sin(UV.y * 12.0 - t * 3.1 + UV.x * 7.0) * 0.045;
	VERTEX.z += flutter * free_w;
}

void fragment() {
	float t = TIME * flow_speed * (1.0 - reduced_motion);

	// Dual-speed vertical rushing water & aerated foam ribbons (top UV.y=0 -> plunge UV.y=1)
	float n_slow = fbm(vec2(v_uv.x * 6.5, v_uv.y * 1.4 - t * 0.85));
	float n_fast = fbm(vec2(v_uv.x * 13.0 + (n_slow - 0.5) * 0.8, v_uv.y * 2.2 - t * 1.45));
	float streaks = smoothstep(0.32, 0.86, n_slow * 0.48 + n_fast * 0.52);

	// Thick vertical aerated ribbons in the center-to-shoulders
	float ribbon = smoothstep(0.56, 0.88, fbm(vec2(v_uv.x * 9.5 + sin(v_uv.y * 4.0) * 0.25, v_uv.y * 0.9 - t * 1.15)));

	// Bright white aerated crest curling over the rocky waterfall lip (UV.y near 0)
	float crest_lip = smoothstep(0.18, 0.0, v_uv.y) * (0.55 + 0.35 * n_fast);

	// Dense turbulent whitewater splash bloom at plunge pool impact (UV.y near 1)
	float impact_bloom = smoothstep(0.70, 0.99, v_uv.y) * (0.52 + 0.36 * n_slow);

	// Combine watercolor depth with rushing aerated whitewater
	vec3 water_col = mix(col_deep.rgb, col_mid.rgb, 0.38 + 0.62 * streaks);
	float foam_amt = clamp(ribbon * 0.54 + streaks * 0.24 + crest_lip * 0.72 + impact_bloom * 0.78, 0.0, 0.90);
	vec3 col = mix(water_col, col_foam.rgb, foam_amt);

	// Soft feathering along left/right sheet edges so no hard polygon seam ever appears against cliffs
	float edge_u = smoothstep(0.0, 0.16, v_uv.x) * smoothstep(1.0, 0.84, v_uv.x);
	float top_fade = smoothstep(0.0, 0.07, v_uv.y);
	// Bottom dissolves seamlessly into the plunge pool foam bloom (zero horizontal cutoff line!)
	float bot_fade = 1.0 - smoothstep(0.76, 1.0, v_uv.y);

	ALBEDO = col;
	ROUGHNESS = mix(0.26, 0.72, foam_amt);
	METALLIC = 0.02;
	SPECULAR = 0.34;
	ALPHA = clamp((0.80 + foam_amt * 0.20) * edge_u * mix(0.75, 1.0, top_fade) * bot_fade, 0.0, 1.0);
}
