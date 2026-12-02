shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Wave I — Detailed Hand-Inked Woodcut Cumulus Storm Clouds for Locked Campaign Locations
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 storm_col : source_color = vec4(0.14, 0.12, 0.11, 0.96);
uniform vec4 rim_col : source_color = vec4(0.86, 0.78, 0.62, 0.96);
uniform float time_scale = 0.28;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.08 + vec2(7.3, 4.9);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float r = length(centered) * 2.0;
	float t = TIME * time_scale;

	// Layered billowing cumulus puffs + woodcut burin crosshatching
	vec2 drift = vec2(t * 0.45, -t * 0.18);
	float n1 = fbm(centered * 3.8 + drift);
	float n2 = fbm(centered * 7.6 - drift * 1.4);
	float puff = smoothstep(0.26, 0.80, n1 * 0.64 + n2 * 0.36);

	float sun_bias = clamp(0.60 - centered.y * 0.95 + (n1 - 0.5) * 0.55, 0.0, 1.0);
	float hatch = smoothstep(0.45, 0.95, abs(sin((FRAGCOORD.x + FRAGCOORD.y) * 0.46)));
	float deep_hatch = mix(1.0, 0.64, hatch * smoothstep(0.65, 0.18, sun_bias));

	float outline = smoothstep(0.42, 0.28, puff) * smoothstep(0.95, 0.58, r);
	float radial_mask = 1.0 - smoothstep(0.44, 0.98, r);
	float d_mask = 1.0;
	if (dissolve > 0.001) {
		d_mask = smoothstep(dissolve * 1.15 - 0.16, dissolve * 1.15 + 0.12, puff + (1.0 - r) * 0.36);
	}

	// Subtle amber thunder spark vein inside deep storm folds
	float lightning = pow(max(0.0, 1.0 - abs(n1 - n2) * 10.0), 4.0) * (0.35 + 0.65 * sin(TIME * 4.5 + n1 * 14.0));
	vec3 shadow_ink = storm_col.rgb * deep_hatch;
	vec3 lit_parchment = rim_col.rgb;
	vec3 col = mix(shadow_ink, lit_parchment, puff * sun_bias * 0.92);
	col = mix(col, vec3(0.05, 0.04, 0.03), outline * 0.72);
	col += vec3(0.98, 0.76, 0.32) * lightning * 0.42;

	float alpha = clamp(radial_mask * (0.68 + puff * 0.32) * storm_col.a * d_mask, 0.0, 0.98);
	ALBEDO = col;
	ALPHA = alpha;
}
