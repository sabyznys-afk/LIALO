shader_type canvas_item;
// Full-Screen Living Woodcut / Etching Print Post-Processing Shader
// Clean directional burin cross-hatching, smooth 3x3 Sobel ink contours, and warm rag broadsheet grading
// with zero pixel-static noise and full highlight protection for readable card art.

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform int print_mode = 3; // 0 = Living Woodcut, 1 = Broadsheet Sepia, 2 = Classic Toon, 3 = Liar's Bar Cinematic PBR
uniform float edge_strength : hint_range(0.0, 2.0) = 0.95;
uniform float hatch_strength : hint_range(0.0, 1.5) = 0.82;
uniform float paper_grain : hint_range(0.0, 0.25) = 0.022;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.36;
uniform float boil_fps = 3.5;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec3 raw = texture(SCREEN_TEXTURE, SCREEN_UV).rgb;
	// Ultra Detailed Cinematic PBR Grade: crisp filmic contrast, warm tungsten highlights,
	// cool indigo chiaroscuro shadow split, gentle flame/magic bloom, ZERO hatching!
	vec3 x = max(vec3(0.0), raw * 1.04);
	vec3 aces = clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), vec3(0.0), vec3(1.0));
	float lum_raw = luma(raw);
	vec3 warm_grade = mix(aces * vec3(0.92, 0.95, 1.05), aces * vec3(1.05, 1.00, 0.92), smoothstep(0.12, 0.68, lum_raw));
	vec2 b_px = SCREEN_PIXEL_SIZE * 2.5;
	vec3 blur_hi = (
		texture(SCREEN_TEXTURE, SCREEN_UV + vec2(b_px.x, 0.0)).rgb +
		texture(SCREEN_TEXTURE, SCREEN_UV - vec2(b_px.x, 0.0)).rgb +
		texture(SCREEN_TEXTURE, SCREEN_UV + vec2(0.0, b_px.y)).rgb +
		texture(SCREEN_TEXTURE, SCREEN_UV - vec2(0.0, b_px.y)).rgb
	) * 0.25;
	vec3 bloom = max(vec3(0.0), blur_hi - vec3(0.96)) * 0.15;
	vec2 v_uv = SCREEN_UV - vec2(0.5);
	float vig = smoothstep(0.48, 0.98, length(v_uv * vec2(1.16, 1.0)));
	vec3 final_c = mix(warm_grade + bloom, vec3(0.018, 0.014, 0.014), vig * (vignette_strength * 0.72));
	COLOR = vec4(clamp(final_c, vec3(0.0), vec3(1.0)), 1.0);
}
