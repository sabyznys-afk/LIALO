shader_type canvas_item;
// LIALO Main Lobby Living Woodcut Tavern Backdrop (GL Compatibility / OpenGL 3.3)
// Grades the canonical hand-drawn woodcut tavern into dark charcoal-walnut monochrome
// with subtle warm amber hearth flicker, chandelier candlelight breath, cool moonlight
// window depth, gentle parallax drift, and a strong center/edge vignette for UI contrast.

uniform sampler2D bg_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float tex_aspect = 1.7778;
uniform float view_aspect = 1.7778;
uniform float intro_prog : hint_range(0.0, 1.0) = 1.0;
uniform float reduced_motion : hint_range(0.0, 1.0) = 0.0;
uniform vec2 parallax_offset = vec2(0.0, 0.0);

float cover_luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	float anim = 1.0 - reduced_motion;
	float t = TIME;

	// Aspect-preserving COVER UV with slight overscan for smooth drift (zero stretching/edges)
	vec2 uv = UV - vec2(0.5);
	if (view_aspect > tex_aspect) {
		uv.y *= tex_aspect / max(0.001, view_aspect);
	} else {
		uv.x *= view_aspect / max(0.001, tex_aspect);
	}
	float zoom = 1.06 - intro_prog * 0.03 + sin(t * 0.22) * 0.006 * anim;
	uv /= zoom;
	vec2 drift = vec2(sin(t * 0.17) * 0.007, cos(t * 0.13) * 0.004) * anim;
	uv += vec2(0.5) + drift + parallax_offset * 0.012 * anim;
	uv = clamp(uv, vec2(0.002), vec2(0.998));

	vec3 src = texture(bg_tex, uv).rgb;
	float luma = cover_luma(src);

	// Rich monochrome woodcut charcoal-ink grading (preserves carved ink lines cleanly)
	float contrasted = clamp(pow(max(luma, 0.0), 1.18) * 1.12, 0.0, 1.0);
	vec3 shadow_col = vec3(0.040, 0.034, 0.030);
	vec3 mid_col    = vec3(0.205, 0.175, 0.140);
	vec3 hi_col     = vec3(0.580, 0.500, 0.375);
	vec3 woodcut    = mix(shadow_col, mid_col, smoothstep(0.0, 0.52, contrasted));
	woodcut         = mix(woodcut, hi_col, smoothstep(0.45, 0.96, contrasted));

	// Blend just a hint of original warm ink/hearth pigment (18%) so it stays true monochrome woodcut
	vec3 col = mix(woodcut, src * 0.62, 0.18);

	// Subtle cool nocturnal moonlight wash through gothic arched windows (left-back)
	float win_mask = smoothstep(0.32, 0.0, length((uv - vec2(0.21, 0.37)) * vec2(1.1, 1.4)))
	               + smoothstep(0.26, 0.0, length((uv - vec2(0.41, 0.36)) * vec2(1.3, 1.4)));
	float win_pane = smoothstep(0.22, 0.72, luma) * clamp(win_mask, 0.0, 1.0);
	col = mix(col, col + vec3(0.055, 0.095, 0.155) * 0.85, win_pane * 0.72);

	// Warm flickering hearth fire pool on the right stone fireplace (uv ~ 0.83, 0.62)
	float fire_flicker = 1.0 + (sin(t * 6.3) * 0.06 + sin(t * 11.7 + 1.4) * 0.04 + cos(t * 4.1) * 0.04) * anim;
	float hearth_d = length((uv - vec2(0.83, 0.62)) * vec2(1.25, 1.0));
	float hearth_pool = exp(-hearth_d * 3.1) * fire_flicker;
	col += vec3(0.92, 0.44, 0.14) * hearth_pool * 0.36;

	// Chandelier candle aura (top center, uv ~ 0.51, 0.18) & table candle (uv ~ 0.35, 0.56)
	float chand_flick = 1.0 + (sin(t * 5.1 + 0.7) * 0.045 + cos(t * 8.9) * 0.03) * anim;
	float chand_pool = exp(-length((uv - vec2(0.51, 0.18)) * vec2(0.9, 1.7)) * 3.6) * chand_flick;
	float tbl_candle = exp(-length((uv - vec2(0.35, 0.55)) * vec2(1.4, 1.4)) * 6.8) * fire_flicker;
	col += vec3(0.95, 0.70, 0.30) * (chand_pool * 0.22 + tbl_candle * 0.20);

	// Delicate creeping volumetric light beam from chandelier/window dust
	float beam_ang = atan(uv.y - 0.14, uv.x - 0.21);
	float beam = exp(-length((uv - vec2(0.28, 0.46)) * vec2(1.0, 0.7)) * 2.6)
	           * pow(0.5 + 0.5 * sin(beam_ang * 8.0 + t * 0.08 * anim), 3.0);
	col += vec3(0.52, 0.60, 0.72) * beam * 0.08;

	// Calm dark focus scrim behind center menu stack so LIALO logo & wood buttons pop sharply
	vec2 ctr = (UV - vec2(0.5, 0.50)) * vec2(0.95, 1.05);
	float ctr_d = length(ctr);
	float center_scrim = smoothstep(0.46, 0.04, ctr_d) * 0.42;
	float edge_vig = smoothstep(0.34, 0.96, length((UV - vec2(0.5)) * vec2(1.15, 1.0)));
	col *= (1.0 - center_scrim);
	col *= mix(1.0, 0.34, edge_vig);

	col *= intro_prog;
	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
