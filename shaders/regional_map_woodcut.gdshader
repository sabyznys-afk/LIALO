shader_type canvas_item;

// LIALO v0.5.1 — Crisp Painterly Atmospheric Polish Shader
// Eliminates periodic sin*cos checkerboard and blocky floor() noise artifacts while
// lending subtle warm parchment harmony and soft candlelit perimeter depth.

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float edge_strength : hint_range(0.0, 2.0) = 0.14;
uniform float hatch_strength : hint_range(0.0, 1.5) = 0.0;
uniform float sepia_warmth : hint_range(0.0, 1.0) = 0.08;
uniform float paper_grain : hint_range(0.0, 0.15) = 0.006;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.18;
uniform float time_sec = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec3 c = texture(SCREEN_TEXTURE, SCREEN_UV).rgb;
	float lum = luma(c);

	// Optional ultra-light contour emphasis only on strong architectural silhouettes
	vec2 px = SCREEN_PIXEL_SIZE;
	float l_r = luma(texture(SCREEN_TEXTURE, SCREEN_UV + vec2(px.x, 0.0)).rgb);
	float l_d = luma(texture(SCREEN_TEXTURE, SCREEN_UV + vec2(0.0, px.y)).rgb);
	float edge_d = abs(lum - l_r) + abs(lum - l_d);
	float ink_edge = smoothstep(0.18, 0.48, edge_d) * edge_strength * smoothstep(0.95, 0.25, lum);

	// Gentle warm parchment color harmony preserving saturated era accents
	float max_ch = max(c.r, max(c.g, c.b));
	float min_ch = min(c.r, min(c.g, c.b));
	float sat = (max_ch - min_ch) / max(0.001, max_ch);
	vec3 warm_sep = vec3(
		dot(c, vec3(0.393, 0.769, 0.189)),
		dot(c, vec3(0.349, 0.686, 0.168)),
		dot(c, vec3(0.272, 0.534, 0.131))
	) * vec3(1.03, 0.96, 0.84);
	float preserve_accent = smoothstep(0.25, 0.65, sat) * 0.55;
	vec3 graded = mix(c, warm_sep, clamp(sepia_warmth * (1.0 - preserve_accent), 0.0, 0.25));

	// Per-pixel non-periodic fine paper tooth (zero checkerboard, zero grid)
	float tooth = (hash21(FRAGCOORD.xy) - 0.5) * paper_grain;
	vec3 polished = graded + vec3(tooth) * smoothstep(0.05, 0.40, lum);
	polished = mix(polished, vec3(0.071, 0.051, 0.031), clamp(ink_edge * 0.45, 0.0, 0.35));

	// Soft candlelit edge vignette
	vec2 v_uv = SCREEN_UV - vec2(0.5);
	float vig = smoothstep(0.48, 0.95, length(v_uv * vec2(1.08, 1.0)));
	polished = mix(polished, vec3(0.06, 0.042, 0.028), vig * vignette_strength);

	COLOR = vec4(clamp(polished, vec3(0.0), vec3(1.0)), 1.0);
}
