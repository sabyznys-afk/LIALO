shader_type canvas_item;

uniform float density = 0.0;
uniform float time_sec = 0.0;
uniform vec4 wash_color : source_color = vec4(0.24, 0.18, 0.11, 1.0);
uniform vec4 cloud_color : source_color = vec4(0.86, 0.78, 0.62, 1.0);
uniform vec4 ink_color : source_color = vec4(0.071, 0.051, 0.031, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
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
		v += a * noise2(p);
		p = p * 2.05 + vec2(7.1, 3.7);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = (uv - 0.5) * vec2(1.777, 1.0);
	float rad = length(centered);

	// Sweeping Renaissance cloud billows drifting diagonally
	vec2 flow = vec2(time_sec * 0.18, -time_sec * 0.05);
	float n_macro = fbm(centered * 2.4 + flow);
	float n_detail = fbm(centered * 6.2 - flow * 1.4);
	float billow = n_macro * 0.74 + n_detail * 0.26;

	// Part clouds radially from center outward as density drops during REVEAL
	float open_radius = (1.0 - density) * 1.25;
	float curtain_mask = smoothstep(open_radius - 0.28, open_radius + 0.18, rad + (billow - 0.45) * 0.48);
	float veil_alpha = clamp(density * 0.96 * curtain_mask, 0.0, 0.98);

	// Subtle 45-degree engraved woodcut cross-hatching inside cloud shadows
	float hatch = smoothstep(0.86, 0.97, abs(sin((uv.x * 1.777 + uv.y) * 180.0)));
	float cloud_shade = smoothstep(0.32, 0.72, billow);
	vec3 col = mix(wash_color.rgb, cloud_color.rgb, cloud_shade * 0.65);
	col = mix(col, ink_color.rgb, hatch * (1.0 - cloud_shade) * 0.22);

	COLOR = vec4(col, veil_alpha);
}
