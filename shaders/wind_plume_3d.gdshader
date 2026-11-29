shader_type spatial;
// Dynamic Wind-Whipped Feather / Plume / Tassel 3D Shader (Godot 4.7 GL Compatibility).
// Pins base at UV.y = 0.0 and whips tip dynamically with gusts, barbs & ink linework.
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform float time_sec = 0.0;
uniform float wind_strength : hint_range(0.0, 0.35) = 0.09;
uniform float wind_freq : hint_range(0.5, 24.0) = 9.5;
uniform vec3 wind_dir = vec3(1.0, 0.22, 0.45);

uniform vec4 base_color : source_color = vec4(0.18, 0.62, 0.92, 1.0);
uniform vec4 tip_color : source_color = vec4(0.84, 0.97, 1.0, 1.0);
uniform vec4 ink_color : source_color = vec4(0.04, 0.05, 0.08, 1.0);
uniform float emission_boost : hint_range(0.0, 3.0) = 0.72;

varying vec2 v_uv;
varying float v_gust;

void vertex() {
	v_uv = UV;
	float pin = pow(clamp(UV.y, 0.0, 1.0), 1.35);
	float gust = sin(time_sec * wind_freq - UV.y * 5.8 + UV.x * 2.4) * 0.68
		+ cos(time_sec * (wind_freq * 1.75) - UV.y * 9.5) * 0.32;
	vec3 w_n = normalize(wind_dir);
	vec3 side_n = normalize(cross(w_n, vec3(0.0, 1.0, 0.0)) + vec3(0.001, 0.0, 0.0));
	VERTEX += w_n * (gust * wind_strength * pin) + side_n * (sin(time_sec * wind_freq * 1.4 - UV.y * 7.2) * wind_strength * 0.45 * pin);
	v_gust = gust;
}

void fragment() {
	// Feathered barb silhouette cutout along lateral UV.x edges near tip
	float barb_wave = sin(v_uv.y * 42.0 + abs(v_uv.x - 0.5) * 14.0);
	float edge_x = abs(v_uv.x - 0.5) * 2.0;
	float feather_mask = smoothstep(0.98, 0.68, edge_x + clamp(barb_wave, -0.15, 0.15) * 0.25 + pow(v_uv.y, 2.2) * 0.25);
	if (feather_mask < 0.12) {
		discard;
	}

	// Engraved quill shaft & diagonal feather barbs in hand-drawn ink
	float quill = smoothstep(0.06, 0.015, abs(v_uv.x - 0.5)) * (1.0 - v_uv.y * 0.6);
	float barb_line = smoothstep(0.75, 0.96, abs(sin((v_uv.y * 28.0 - edge_x * 6.5))));
	vec3 col = mix(base_color.rgb, tip_color.rgb, smoothstep(0.2, 0.95, v_uv.y) + max(0.0, v_gust) * 0.18);
	col = mix(col, ink_color.rgb, clamp(quill * 0.85 + barb_line * 0.42 + (1.0 - feather_mask) * 0.8, 0.0, 0.92));

	ALBEDO = col;
	ROUGHNESS = 0.65;
	EMISSION = mix(base_color.rgb, tip_color.rgb, v_uv.y) * emission_boost * (0.65 + 0.35 * max(0.0, v_gust));
}
