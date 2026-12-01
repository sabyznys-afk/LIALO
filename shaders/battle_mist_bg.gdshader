shader_type canvas_item;

uniform float urgency : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
		p = p * 2.03 + vec2(13.1, 7.7);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.45;
	vec2 q = vec2(fbm(uv * 3.0 + vec2(t * 0.6, -t * 0.3)), fbm(uv * 3.2 + vec2(-t * 0.4, t * 0.5)));
	float mist = fbm(uv * 2.8 + q * 1.45 + vec2(t * 0.25, 0.0));

	vec3 base_col = vec3(0.035, 0.055, 0.095);
	vec3 mist_col = vec3(0.18, 0.58, 0.74);
	vec3 warn_col = vec3(0.75, 0.14, 0.16);
	vec3 col = mix(base_col, mist_col, smoothstep(0.28, 0.85, mist) * 0.42);

	// Subtle drifting arcane motes
	vec2 mote_uv = uv * vec2(12.0, 7.0) + vec2(t * 0.8, -t * 1.1);
	vec2 id = floor(mote_uv);
	vec2 gv = fract(mote_uv) - 0.5;
	float rnd = hash21(id);
	if (rnd > 0.78) {
		float d = length(gv);
		float glow = smoothstep(0.24, 0.0, d) * (0.45 + 0.55 * sin(TIME * 3.5 + rnd * 20.0));
		col += vec3(0.45, 0.92, 1.0) * glow * 0.45;
	}

	// Vignette + urgency crimson edge pulse
	float dist = length(uv - vec2(0.5)) * 1.414;
	float vig = smoothstep(0.45, 1.15, dist);
	col = mix(col, warn_col, vig * urgency * (0.45 + 0.25 * sin(TIME * 9.0)));
	col *= mix(1.0, 0.62, vig * 0.7);
	COLOR = vec4(col, 0.94);
}
