shader_type canvas_item;

uniform float u_progress : hint_range(0.0, 1.0) = 1.0;
uniform int u_direction : hint_range(0, 3) = 0;
uniform vec4 u_cover_col : source_color = vec4(0.055, 0.044, 0.036, 1.0);
uniform vec4 u_edge_col : source_color = vec4(0.95, 0.78, 0.34, 1.0);
uniform bool u_overlay_mode = true;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	v += 0.55 * vnoise(p);
	v += 0.30 * vnoise(p * 2.3 + vec2(3.1, 7.4));
	v += 0.15 * vnoise(p * 5.1 + vec2(9.2, 1.8));
	return v;
}

void fragment() {
	float dir_val = UV.x;
	if (u_direction == 1) {
		dir_val = UV.y;
	} else if (u_direction == 2) {
		dir_val = 1.0 - UV.x;
	} else if (u_direction == 3) {
		dir_val = length(UV - vec2(0.5)) * 1.414;
	}

	float brush = fbm(UV * 11.5);
	float field = mix(dir_val, brush, 0.42);
	float reveal = smoothstep(u_progress * 1.24 - 0.18, u_progress * 1.24 + 0.02, field);
	float band = smoothstep(0.14, 0.0, abs(field - (u_progress * 1.24 - 0.08))) * step(0.015, u_progress) * step(u_progress, 0.985);

	if (u_overlay_mode) {
		float cover_a = clamp(reveal, 0.0, 1.0);
		vec3 col = mix(u_cover_col.rgb, u_edge_col.rgb, clamp(band * 1.35, 0.0, 1.0));
		float out_a = max(cover_a * u_cover_col.a, band * 0.72);
		COLOR = vec4(col, out_a * (1.0 - smoothstep(0.96, 1.0, u_progress)));
	} else {
		vec4 tex = texture(TEXTURE, UV);
		float alpha_vis = 1.0 - reveal;
		vec3 col = mix(tex.rgb, u_edge_col.rgb, band * 0.65);
		COLOR = vec4(col, tex.a * alpha_vis);
	}
}
