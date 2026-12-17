shader_type canvas_item;
// LIALO Abstract Obsidian Lobby Backdrop (GL Compatibility / OpenGL 3.3)
// Purely abstract dark cinematic canvas designed to frame flying playing cards
// and the LIALO wordmark — zero rooms, zero taverns, zero landscapes, zero objects.

uniform float intro_prog : hint_range(0.0, 1.0) = 1.0;
uniform float reduced_motion : hint_range(0.0, 1.0) = 0.0;
uniform float aspect_ratio = 1.7778;
uniform vec2 parallax_offset = vec2(0.0, 0.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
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
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p = p * 2.03 + vec2(17.1, 31.7);
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	float anim = 1.0 - reduced_motion;
	float t = TIME;

	vec2 uv = UV;
	vec2 p = uv - vec2(0.5);
	p.x *= aspect_ratio;
	p += parallax_offset * 0.06 * anim;

	// Deep matte obsidian velvet base (predominantly black)
	vec3 col = vec3(0.011, 0.010, 0.013);

	// Subtle drifting abstract ink-smoke depth strata (no physical shapes)
	vec2 s_uv1 = p * 1.45 + vec2(t * 0.018 * anim, -t * 0.011 * anim);
	vec2 s_uv2 = p * 2.25 + vec2(-t * 0.014 * anim, t * 0.009 * anim) + vec2(4.2, -2.7);
	float wisp_a = fbm(s_uv1);
	float wisp_b = fbm(s_uv2 + wisp_a * 0.65);
	float smoke = smoothstep(0.32, 0.86, wisp_a * 0.55 + wisp_b * 0.45);
	float r = length(p);
	float center_mask = exp(-r * r * 1.45);

	// Subtle warm charcoal-bronze depth behind center logo and cards
	vec3 smoke_dark = vec3(0.036, 0.030, 0.026);
	vec3 smoke_warm = vec3(0.115, 0.082, 0.044);
	vec3 smoke_col = mix(smoke_dark, smoke_warm, center_mask * 0.62);
	col += smoke_col * smoke * (0.42 + 0.58 * center_mask);

	// Restrained soft radial obsidian-to-amber depth halo behind flying cards/wordmark
	vec2 halo_p = uv - vec2(0.5, 0.30);
	halo_p.x *= aspect_ratio;
	float hr = length(halo_p);
	float soft_gold = exp(-hr * hr * 5.2) * 0.11;
	float breathe = 1.0 + sin(t * 0.9 * anim) * 0.06;
	col += vec3(0.78, 0.56, 0.24) * soft_gold * breathe;

	// Extremely delicate gossamer geometric hairline rings (abstract astrolabe echo)
	float ring1 = exp(-pow((hr - 0.34) * 140.0, 2.0)) * 0.095;
	float ring2 = exp(-pow((hr - 0.54) * 165.0, 2.0)) * 0.065;
	float ang = atan(halo_p.y, halo_p.x);
	float arc_fade = 0.45 + 0.55 * sin(ang * 2.0 + t * 0.06 * anim);
	col += vec3(0.86, 0.68, 0.32) * (ring1 + ring2 * arc_fade);

	// Subtle cool slate rim counterbalance far at left/right edges for cinematic depth
	float side_depth = smoothstep(0.35, 1.05, abs(uv.x - 0.5) * 2.0) * (1.0 - smoothstep(0.0, 0.9, abs(uv.y - 0.5) * 2.0));
	col += vec3(0.016, 0.022, 0.032) * side_depth * 0.7;

	// Fine anti-banding film/rag-paper grain (prevents dark gradient banding)
	float grain = (hash21(uv * 920.0 + fract(t * 0.07 * anim)) - 0.5) * 0.014;
	col += vec3(grain);

	// Deep radial edge vignette keeping edges crisp matte black
	float vig = smoothstep(0.28, 1.12, length((uv - vec2(0.5)) * vec2(1.08, 1.02)));
	col *= mix(1.0, 0.24, vig);

	col *= intro_prog;
	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
