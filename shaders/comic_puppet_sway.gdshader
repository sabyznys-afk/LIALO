shader_type canvas_item;

uniform float u_time = 0.0;
uniform float u_amp = 0.0045;
uniform float u_speed = 1.8;

void fragment() {
	// Top-weighted gentle breathing + cloak sway (bottom anchored)
	float weight = clamp(1.0 - UV.y, 0.0, 1.0);
	weight = weight * weight;
	float dx = sin(u_time * u_speed + UV.y * 4.2) * u_amp * weight;
	float dy = cos(u_time * (u_speed * 0.85) + UV.x * 2.5) * (u_amp * 0.65) * weight;
	vec2 uv = clamp(UV + vec2(dx, dy), vec2(0.002), vec2(0.998));
	vec4 tex = texture(TEXTURE, uv);
	// Soft outer safety trim so edge wobble doesn't streak
	float edge = smoothstep(0.0, 0.008, uv.x) * smoothstep(1.0, 0.992, uv.x) * smoothstep(0.0, 0.008, uv.y) * smoothstep(1.0, 0.992, uv.y);
	tex.a *= edge;
	COLOR = tex * COLOR;
}
