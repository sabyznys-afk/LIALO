shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform float u_sepia : hint_range(0.0, 1.0) = 0.0;
uniform float u_impact_invert : hint_range(0.0, 1.0) = 0.0;
uniform float u_strength : hint_range(0.0, 1.0) = 0.85;
uniform float u_comic_ink : hint_range(0.0, 1.0) = 0.72;
uniform vec4 u_tint : source_color = vec4(1.0, 0.96, 0.90, 1.0);
uniform float u_grain : hint_range(0.0, 0.2) = 0.04;
uniform float u_time = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec3 src = texture(SCREEN_TEXTURE, SCREEN_UV).rgb;
	float luma = dot(src, vec3(0.299, 0.587, 0.114));

	// Hand-inked print halftone dots + woodcut crosshatch in shadow regions
	float diag_a = sin(SCREEN_UV.x * 900.0 + SCREEN_UV.y * 900.0);
	float diag_b = sin(SCREEN_UV.x * 740.0 - SCREEN_UV.y * 740.0);
	float ben_day = sin(SCREEN_UV.x * 1120.0) * sin((SCREEN_UV.y + SCREEN_UV.x * 0.5) * 1120.0);
	float hatch_mask = smoothstep(0.36, 0.05, luma);
	float ink_cut = (smoothstep(0.70, 0.96, diag_a) * 0.14 + smoothstep(0.82, 0.98, diag_b) * 0.10 + smoothstep(0.55, 0.90, ben_day) * 0.12) * hatch_mask;
	src *= (1.0 - ink_cut * (0.55 + u_comic_ink * 0.45));

	// Subtle ink-contrast tonal snap for hand-drawn print feel
	vec3 snapped = mix(src, smoothstep(0.04, 0.95, src), u_comic_ink * 0.28);
	src = snapped;

	// Optional sepia age grade for flashbacks
	if (u_sepia > 0.001) {
		vec3 sep = vec3(
			dot(src, vec3(0.393, 0.769, 0.189)),
			dot(src, vec3(0.349, 0.686, 0.168)),
			dot(src, vec3(0.272, 0.534, 0.131))
		);
		src = mix(src, sep * vec3(1.04, 0.94, 0.78), u_sepia);
	}

	// Paper grain + vignette + era tint
	float gr = (hash12(floor(SCREEN_UV * vec2(640.0, 360.0)) + vec2(floor(u_time * 8.0), 0.0)) - 0.5) * u_grain;
	src = clamp(src * u_tint.rgb + vec3(gr), 0.0, 1.0);
	float vig = smoothstep(0.96, 0.36, length(SCREEN_UV - vec2(0.5)));
	src *= mix(0.82, 1.0, vig);

	// 2-frame B&W high-contrast anime impact inversion
	if (u_impact_invert > 0.01) {
		float bw = step(0.36, 1.0 - luma);
		src = mix(src, vec3(bw), u_impact_invert);
	}

	COLOR = vec4(src, clamp(u_strength + u_impact_invert, 0.0, 1.0));
}
