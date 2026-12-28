shader_type canvas_item;

// Subtle GPU-driven idle & hover sway strictly affecting the outer botanical vine & rose border
// of LIALO Power Cards (interior illustration, suit medallion, and bottom plaque remain crisp).
// Uses Godot built-in TIME so animation requires zero per-frame GDScript updates.
uniform float u_hover = 0.0;
uniform float u_phase = 0.0;
uniform float u_strength = 0.0024;
uniform float u_reduced_motion = 0.0;

void fragment() {
	vec2 uv = UV;
	if (u_reduced_motion < 0.5) {
		float edge_x = max(smoothstep(0.155, 0.04, uv.x), smoothstep(0.845, 0.96, uv.x));
		float edge_y = max(smoothstep(0.135, 0.03, uv.y), smoothstep(0.845, 0.96, uv.y));
		float border_mask = clamp(max(edge_x, edge_y), 0.0, 1.0);
		float top_medallion = 1.0 - smoothstep(0.06, 0.14, length((uv - vec2(0.5, 0.068)) * vec2(1.0, 1.5)));
		float bot_plaque = (1.0 - smoothstep(0.16, 0.25, abs(uv.x - 0.5))) * smoothstep(0.76, 0.86, uv.y);
		border_mask *= clamp(1.0 - max(top_medallion, bot_plaque), 0.0, 1.0);
		float amp = u_strength * (1.0 + u_hover * 1.45) * border_mask;
		float wave_x = sin(uv.y * 14.0 + TIME * 1.65 + u_phase) * amp;
		float wave_y = cos(uv.x * 11.0 + TIME * 1.25 + u_phase * 1.3) * amp * 0.55;
		uv = clamp(uv + vec2(wave_x, wave_y), vec2(0.0), vec2(1.0));
	}
	COLOR = texture(TEXTURE, uv) * COLOR;
}
