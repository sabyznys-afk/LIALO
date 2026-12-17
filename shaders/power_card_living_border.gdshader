shader_type canvas_item;

// Living Botanical Border Shader for 2D Power Card previews & inspect modal:
// Gently sways the outer rose-vine stems and periodically blooms/closes border flowers
// while keeping central card artwork, top suit seal medallion, and bottom +PTS cartouche static.

uniform float anim_enabled = 1.0;

void fragment() {
	vec2 uv = UV;
	if (anim_enabled > 0.5) {
		float in_x = step(0.165, uv.x) * step(uv.x, 0.835);
		float in_y = step(0.135, uv.y) * step(uv.y, 0.830);
		float center_hole = in_x * in_y;

		// Top circular suit seal medallion exclusion
		float seal_d = length((uv - vec2(0.5, 0.084)) * vec2(1.0, 1.50));
		float in_seal = 1.0 - smoothstep(0.080, 0.098, seal_d);

		// Bottom dark walnut points cartouche exclusion
		float cart_x = smoothstep(0.14, 0.18, uv.x) * (1.0 - smoothstep(0.82, 0.86, uv.x));
		float cart_y = smoothstep(0.815, 0.840, uv.y) * (1.0 - smoothstep(0.940, 0.960, uv.y));
		float in_cartouche = cart_x * cart_y;

		float frame_mask = clamp((1.0 - center_hole) * (1.0 - in_seal) * (1.0 - in_cartouche), 0.0, 1.0);

		// Staggered border flower bloom centers around corners & side vines
		vec2 rose_centers[10] = vec2[](
			vec2(0.10, 0.07),
			vec2(0.90, 0.07),
			vec2(0.10, 0.92),
			vec2(0.90, 0.92),
			vec2(0.085, 0.27),
			vec2(0.915, 0.27),
			vec2(0.085, 0.51),
			vec2(0.915, 0.51),
			vec2(0.085, 0.74),
			vec2(0.915, 0.74)
		);

		vec2 offset_uv = vec2(0.0);
		float bloom_lift = 0.0;

		// Gentle organic vine/stem sway
		float stem_phase = uv.y * 14.0 + uv.x * 9.0;
		float sway_x = sin(TIME * 1.15 + stem_phase) * 0.0020 + cos(TIME * 0.72 + uv.y * 8.0) * 0.0010;
		float sway_y = cos(TIME * 0.95 + uv.x * 13.0) * 0.0015;
		offset_uv += vec2(sway_x, sway_y) * frame_mask;

		// Periodic staggered flower opening / closing pulse (smoothly breathes petals open and shut)
		for (int i = 0; i < 10; i++) {
			vec2 delta = (uv - rose_centers[i]) * vec2(1.0, 1.50);
			float d = length(delta);
			float r_mask = exp(-(d * d) / 0.0022) * smoothstep(0.004, 0.032, d);
			float phase = float(i) * 0.87;
			float raw_c = sin(TIME * 0.70 + phase);
			float open_t = smoothstep(-0.25, 0.90, raw_c); // 0 = closed, 1 = bloomed open
			float pulse = (open_t - 0.5) * 2.0; // -1..+1 radial breathing
			vec2 dir = (d > 0.0001) ? (delta / d) : vec2(0.0);
			offset_uv -= dir * pulse * 0.0068 * r_mask * frame_mask;
			bloom_lift += max(0.0, open_t) * exp(-(d * d) / 0.0018) * frame_mask;
		}

		vec4 tex_col = texture(TEXTURE, clamp(uv + offset_uv, vec2(0.002), vec2(0.998)));
		// Subtle warm sunlit petal highlight when flowers bloom open
		tex_col.rgb += vec3(0.08, 0.06, 0.03) * clamp(bloom_lift * 0.65, 0.0, 0.14);
		COLOR = tex_col * COLOR;
	} else {
		COLOR = texture(TEXTURE, uv) * COLOR;
	}
}
