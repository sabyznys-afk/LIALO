shader_type canvas_item;

// LIALO Wave H3 — Enhanced Hand-Drawn Burin Woodcut Comic Post-Processing
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float u_sepia : hint_range(0.0, 1.0) = 0.0;
uniform float u_impact_invert : hint_range(0.0, 1.0) = 0.0;
uniform float u_strength : hint_range(0.0, 1.0) = 0.85;
uniform float u_comic_ink : hint_range(0.0, 1.0) = 0.78;
uniform vec4 u_tint : source_color = vec4(1.0, 0.96, 0.90, 1.0);
uniform float u_grain : hint_range(0.0, 0.2) = 0.042;
uniform float u_time = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float luma3(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	// Subtle 2.6 fps organic ink-boil jitter for authentic hand-printed woodcut cadence
	float boil_tick = floor(u_time * 2.6);
	vec2 boil_uv = SCREEN_UV + (vec2(hash12(SCREEN_UV * 120.0 + boil_tick), hash12(SCREEN_UV * 120.0 - boil_tick)) - 0.5) * SCREEN_PIXEL_SIZE * 0.35;

	vec3 src = texture(SCREEN_TEXTURE, boil_uv).rgb;
	float luma = luma3(src);

	// 3x3 Sobel woodcut contour enhancement (crisp carved ink lines around shapes)
	vec2 px = SCREEN_PIXEL_SIZE * 1.15;
	float l_tl = luma3(texture(SCREEN_TEXTURE, boil_uv + vec2(-px.x, -px.y)).rgb);
	float l_tc = luma3(texture(SCREEN_TEXTURE, boil_uv + vec2(0.0,   -px.y)).rgb);
	float l_tr = luma3(texture(SCREEN_TEXTURE, boil_uv + vec2(px.x,  -px.y)).rgb);
	float l_ml = luma3(texture(SCREEN_TEXTURE, boil_uv + vec2(-px.x,  0.0)).rgb);
	float l_mr = luma3(texture(SCREEN_TEXTURE, boil_uv + vec2(px.x,   0.0)).rgb);
	float l_bl = luma3(texture(SCREEN_TEXTURE, boil_uv + vec2(-px.x,  px.y)).rgb);
	float l_bc = luma3(texture(SCREEN_TEXTURE, boil_uv + vec2(0.0,    px.y)).rgb);
	float l_br = luma3(texture(SCREEN_TEXTURE, boil_uv + vec2(px.x,   px.y)).rgb);
	float gx = (l_tr + 2.0 * l_mr + l_br) - (l_tl + 2.0 * l_ml + l_bl);
	float gy = (l_bl + 2.0 * l_bc + l_br) - (l_tl + 2.0 * l_tc + l_tr);
	float edge = smoothstep(0.16, 0.48, sqrt(gx * gx + gy * gy)) * smoothstep(0.95, 0.20, luma);

	// Multi-tier burin engraving crosshatching + crisp rag-paper print halftone
	float h45 = smoothstep(0.56, 0.94, abs(sin((FRAGCOORD.x + FRAGCOORD.y) * 0.54)));
	float hn45 = smoothstep(0.62, 0.96, abs(sin((FRAGCOORD.x - FRAGCOORD.y) * 0.50)));
	float h_hor = smoothstep(0.70, 0.97, abs(sin(FRAGCOORD.y * 0.72)));
	float mid_hatch = mix(1.0, 1.0 - h45 * 0.22, smoothstep(0.42, 0.14, luma));
	float deep_hatch = mix(mid_hatch, 1.0 - max(h45, hn45) * 0.34 - h_hor * 0.08, smoothstep(0.20, 0.04, luma));

	src *= mix(1.0, deep_hatch, 0.44 + u_comic_ink * 0.42);
	src = mix(src, smoothstep(0.02, 0.97, src), u_comic_ink * 0.24);
	src = mix(src, vec3(0.045, 0.032, 0.025), edge * (0.56 + u_comic_ink * 0.30));

	// Optional sepia age grade for flashbacks
	if (u_sepia > 0.001) {
		vec3 sep = vec3(
			dot(src, vec3(0.393, 0.769, 0.189)),
			dot(src, vec3(0.349, 0.686, 0.168)),
			dot(src, vec3(0.272, 0.534, 0.131))
		);
		src = mix(src, sep * vec3(1.05, 0.94, 0.76), u_sepia);
	}

	// Rag paper fiber grain + gentle warm book vignette + era tint
	float gr = (hash12(floor(SCREEN_UV * vec2(720.0, 405.0)) + vec2(boil_tick * 7.0, 0.0)) - 0.5) * u_grain;
	float fiber = sin(FRAGCOORD.x * 0.14) * cos(FRAGCOORD.y * 0.13) * (u_grain * 0.32);
	src = clamp(src * u_tint.rgb + vec3(gr + fiber), 0.0, 1.0);
	float vig = smoothstep(0.98, 0.36, length(SCREEN_UV - vec2(0.5)));
	src *= mix(0.88, 1.0, vig);

	// 2-frame B&W high-contrast anime/woodcut impact inversion
	if (u_impact_invert > 0.01) {
		float bw = step(0.36, 1.0 - luma);
		src = mix(src, vec3(bw), u_impact_invert);
	}

	COLOR = vec4(src, clamp(u_strength + u_impact_invert, 0.0, 1.0));
}
