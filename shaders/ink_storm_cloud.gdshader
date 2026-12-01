shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 storm_col : source_color = vec4(0.06, 0.045, 0.08, 0.92);
uniform vec4 rim_col : source_color = vec4(0.62, 0.24, 0.42, 0.85);
uniform float time_scale = 0.35;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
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
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = p * 2.05 + vec2(9.2, 5.4);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float r = length(centered) * 2.0;
	float ang = atan(centered.y, centered.x);
	float t = TIME * time_scale;

	vec2 swirl_uv = vec2(cos(ang + r * 1.4 - t), sin(ang + r * 1.4 - t)) * r * 1.6;
	float n1 = fbm(swirl_uv + vec2(t * 0.4, -t * 0.3));
	float n2 = fbm(swirl_uv * 2.1 - vec2(t * 0.6, t * 0.5));
	float cloud = smoothstep(0.24, 0.86, n1 * 0.65 + n2 * 0.35);

	float radial_mask = 1.0 - smoothstep(0.45, 1.0, r);
	float d_mask = smoothstep(dissolve * 1.15 - 0.15, dissolve * 1.15 + 0.12, cloud + (1.0 - r) * 0.35);
	if (dissolve <= 0.001) {
		d_mask = 1.0;
	}

	float spark = pow(max(0.0, 1.0 - abs(n1 - n2) * 8.5), 3.0) * (0.4 + 0.6 * sin(TIME * 5.2 + n1 * 12.0));
	vec3 col = mix(storm_col.rgb, rim_col.rgb, cloud * 0.48 + spark * 0.75);
	float alpha = clamp(radial_mask * (0.55 + cloud * 0.45) * storm_col.a * d_mask, 0.0, 0.96);

	ALBEDO = col;
	ALPHA = alpha;
}
