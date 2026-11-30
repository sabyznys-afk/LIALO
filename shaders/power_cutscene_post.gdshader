shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float u_impact_invert = 0.0;
uniform float u_chromatic = 0.0;
uniform float u_radial_blur = 0.0;
uniform float u_speed_lines = 0.0;
uniform float u_vignette = 0.0;
uniform vec4 u_accent_color : source_color = vec4(1.0, 0.82, 0.28, 1.0);
uniform float u_time = 0.0;

void fragment() {
	float total_fx = u_impact_invert + u_chromatic + u_radial_blur + u_speed_lines + u_vignette;
	if (total_fx <= 0.002) {
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	} else {
		vec2 uv = SCREEN_UV;
		vec2 dir = uv - vec2(0.5);
		float dist = length(dir);
		vec2 ndir = (dist > 0.0001) ? (dir / dist) : vec2(0.0);

		// Radial zoom blur + chromatic RGB split
		vec3 col = texture(screen_tex, uv).rgb;
		if (u_radial_blur > 0.002 || u_chromatic > 0.002) {
			float blur_s = u_radial_blur * 0.018 * dist;
			vec3 acc = vec3(0.0);
			for (int i = 0; i < 4; i++) {
				float fi = float(i) / 3.0;
				acc += texture(screen_tex, uv - ndir * blur_s * fi).rgb;
			}
			col = mix(col, acc * 0.25, clamp(u_radial_blur, 0.0, 1.0));
			float ca = u_chromatic * 0.014 * (0.25 + dist);
			float r_ch = texture(screen_tex, uv + ndir * ca).r;
			float b_ch = texture(screen_tex, uv - ndir * ca).b;
			col = mix(col, vec3(r_ch, col.g, b_ch), clamp(u_chromatic * 1.4, 0.0, 1.0));
		}

		// High-contrast woodcut B&W impact-invert frame (Bleach / Persona 5 strike)
		if (u_impact_invert > 0.002) {
			float luma = dot(col, vec3(0.299, 0.587, 0.114));
			float bw = step(0.46, 1.0 - luma);
			vec3 inv_col = mix(vec3(0.02, 0.015, 0.02), u_accent_color.rgb * 1.15, bw);
			col = mix(col, inv_col, clamp(u_impact_invert, 0.0, 1.0));
		}

		// Animated radial woodcut speed-lines around screen edges
		if (u_speed_lines > 0.002) {
			float ang = atan(dir.y, dir.x);
			float rays = pow(abs(sin(ang * 38.0 + u_time * 16.0)), 8.0);
			float edge_mask = smoothstep(0.26, 0.68, dist);
			float sl = rays * edge_mask * clamp(u_speed_lines, 0.0, 1.0);
			col = mix(col, u_accent_color.rgb * 1.1, sl * 0.72);
		}

		// Dimensional dark ink vignette
		if (u_vignette > 0.002) {
			float vig = smoothstep(0.32, 0.82, dist) * clamp(u_vignette, 0.0, 1.0);
			col = mix(col, vec3(0.02, 0.015, 0.02), vig * 0.65);
		}

		float out_a = clamp(max(max(u_impact_invert, u_chromatic), max(u_radial_blur, max(u_speed_lines, u_vignette * 0.85))), 0.0, 1.0);
		COLOR = vec4(col, out_a);
	}
}
