shader_type canvas_item;

// LIALO Wave H2 — Unified Hand-Drawn Eerie Woodcut Atlas Post Shader
// Harmonizes all 2.5D regional map textures & the 3D pirate ocean viewport
// into one cohesive antique engraved parchment + smoky candlelit ink style.

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float edge_strength : hint_range(0.0, 2.0) = 0.92;
uniform float hatch_strength : hint_range(0.0, 1.5) = 0.58;
uniform float sepia_warmth : hint_range(0.0, 1.0) = 0.34;
uniform float paper_grain : hint_range(0.0, 0.15) = 0.030;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.44;
uniform float time_sec = 0.0;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 1.1;
	vec3 c = texture(SCREEN_TEXTURE, SCREEN_UV).rgb;
	float l_tl = luma(texture(SCREEN_TEXTURE, SCREEN_UV + vec2(-px.x, -px.y)).rgb);
	float l_tc = luma(texture(SCREEN_TEXTURE, SCREEN_UV + vec2(0.0,   -px.y)).rgb);
	float l_tr = luma(texture(SCREEN_TEXTURE, SCREEN_UV + vec2(px.x,  -px.y)).rgb);
	float l_ml = luma(texture(SCREEN_TEXTURE, SCREEN_UV + vec2(-px.x,  0.0)).rgb);
	float l_mr = luma(texture(SCREEN_TEXTURE, SCREEN_UV + vec2(px.x,   0.0)).rgb);
	float l_bl = luma(texture(SCREEN_TEXTURE, SCREEN_UV + vec2(-px.x,  px.y)).rgb);
	float l_bc = luma(texture(SCREEN_TEXTURE, SCREEN_UV + vec2(0.0,    px.y)).rgb);
	float l_br = luma(texture(SCREEN_TEXTURE, SCREEN_UV + vec2(px.x,   px.y)).rgb);

	float gx = (l_tr + 2.0 * l_mr + l_br) - (l_tl + 2.0 * l_ml + l_bl);
	float gy = (l_bl + 2.0 * l_bc + l_br) - (l_tl + 2.0 * l_tc + l_tr);
	float sobel = sqrt(gx * gx + gy * gy);

	float lum = luma(c);
	float max_ch = max(c.r, max(c.g, c.b));
	float min_ch = min(c.r, min(c.g, c.b));
	float sat = (max_ch - min_ch) / max(0.001, max_ch);

	// Crisp woodcut charcoal outline reinforcement without darkening bright pin highlights
	float ink_edge = smoothstep(0.14, 0.44, sobel * edge_strength) * smoothstep(0.95, 0.22, lum);

	// Directional burin engraving lines in deeper ink shadow zones
	float h45 = smoothstep(0.22, 0.62, abs(sin((FRAGCOORD.x + FRAGCOORD.y) * 0.48)));
	float hn45 = smoothstep(0.26, 0.66, abs(sin((FRAGCOORD.x - FRAGCOORD.y) * 0.44)));
	float mid_hatch = mix(1.0, mix(0.68, 1.0, h45), smoothstep(0.45, 0.14, lum) * hatch_strength);
	float deep_hatch = mix(mid_hatch, mix(0.44, 1.0, h45 * hn45), smoothstep(0.20, 0.04, lum) * hatch_strength);

	// Harmonize disparate map palettes toward antique warm parchment + cool eerie shadows
	vec3 sep = vec3(
		dot(c, vec3(0.393, 0.769, 0.189)),
		dot(c, vec3(0.349, 0.686, 0.168)),
		dot(c, vec3(0.272, 0.534, 0.131))
	);
	vec3 parchment_sep = sep * vec3(1.04, 0.96, 0.82);
	float preserve_accent = smoothstep(0.32, 0.70, sat) * 0.45;
	vec3 graded = mix(c, parchment_sep, clamp(sepia_warmth - preserve_accent * 0.25, 0.12, 0.65));

	// Subtle drifting eerie cloud veil across outer waters & margins
	float t = TIME + time_sec;
	float drift = sin(SCREEN_UV.x * 9.0 + t * 0.28) * cos(SCREEN_UV.y * 7.0 - t * 0.21);
	float fiber = (sin(FRAGCOORD.x * 0.16) * cos(FRAGCOORD.y * 0.15) + hash21(floor(FRAGCOORD.xy * 0.45)) * 0.5 - 0.25) * paper_grain;

	vec3 woodcut = graded * deep_hatch + vec3(fiber) * smoothstep(0.04, 0.35, lum);
	woodcut = mix(woodcut, vec3(0.06, 0.04, 0.03), ink_edge * 0.62);

	// Subtle smoky lantern vignette
	vec2 v_uv = SCREEN_UV - vec2(0.5);
	float vig = smoothstep(0.42, 0.92, length(v_uv * vec2(1.12, 1.0)));
	float candle = 1.0 + 0.04 * drift;
	woodcut = mix(woodcut * candle, vec3(0.065, 0.045, 0.032), vig * vignette_strength);

	COLOR = vec4(clamp(woodcut, vec3(0.0), vec3(1.0)), 1.0);
}
