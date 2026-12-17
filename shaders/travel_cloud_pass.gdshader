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

	// Billowing volumetric cumulus cloud banks parting smoothly outward (clouds, NOT flat fog)
	float zoom_push = 1.0 - density * 0.22;
	vec2 flow_a = vec2(time_sec * 0.22, -time_sec * 0.07);
	vec2 flow_b = vec2(-time_sec * 0.16, time_sec * 0.09);
	float puffs_a = fbm(centered * 3.0 * zoom_push + flow_a);
	float puffs_b = fbm(centered * 5.8 * zoom_push + flow_b + vec2(4.2, 1.7));
	float billow = smoothstep(0.24, 0.78, puffs_a * 0.66 + puffs_b * 0.34);

	// Crisp cloud silhouettes rushing in from screen perimeter and parting cleanly during REVEAL
	float open_radius = (1.0 - density) * 1.32;
	float cloud_edge = rad + (billow - 0.42) * 0.58;
	float curtain_mask = smoothstep(open_radius - 0.22, open_radius + 0.12, cloud_edge);
	float puff_density = smoothstep(0.16, 0.58, billow + density * 0.42);
	float veil_alpha = clamp(density * 1.06 * curtain_mask * puff_density, 0.0, 0.99);
	// Guarantee opaque full-screen cover at peak density so the region build is never visible
	veil_alpha = max(veil_alpha, smoothstep(0.90, 1.0, density) * 0.99);

	// Bright sunlit ivory cloud crowns + soft silver-azure cloud bellies (zero muddy brown fog)
	vec3 cloud_crown = vec3(0.98, 0.96, 0.91);
	vec3 cloud_mid = vec3(0.84, 0.86, 0.89);
	vec3 cloud_belly = vec3(0.56, 0.64, 0.75);
	float lit_top = clamp(billow * 0.82 + (0.5 - uv.y) * 0.28 + puffs_b * 0.25, 0.0, 1.0);
	vec3 col = mix(cloud_belly, cloud_mid, smoothstep(0.18, 0.56, lit_top));
	col = mix(col, cloud_crown, smoothstep(0.54, 0.88, lit_top));

	COLOR = vec4(col, veil_alpha);
}
