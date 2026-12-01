shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 deep_col : source_color = vec4(0.03, 0.14, 0.22, 1.0);
uniform vec4 shallow_col : source_color = vec4(0.08, 0.36, 0.44, 1.0);
uniform vec4 foam_col : source_color = vec4(0.84, 0.90, 0.88, 1.0);
uniform float wave_amp = 0.18;
uniform float wave_freq = 0.42;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	float t = TIME * 1.15;
	float w1 = sin(VERTEX.x * wave_freq + t) * cos(VERTEX.z * wave_freq * 0.85 - t * 0.8);
	float w2 = sin((VERTEX.x + VERTEX.z) * wave_freq * 1.45 - t * 1.25) * 0.5;
	float h = (w1 + w2) * wave_amp;
	VERTEX.y += h;
	v_world_pos = VERTEX;
}

void fragment() {
	float t = TIME * 0.35;
	vec2 p = v_world_pos.xz;
	float n1 = noise(p * 0.45 + vec2(t, -t * 0.6));
	float n2 = noise(p * 1.15 - vec2(t * 0.8, t * 0.5));
	float crest = smoothstep(0.62, 0.86, n1 * 0.6 + n2 * 0.4 + v_world_pos.y * 0.85);

	// Subtle nautical chart grid etched onto the ocean
	float gx = smoothstep(0.96, 1.0, abs(cos(p.x * 0.35)));
	float gz = smoothstep(0.96, 1.0, abs(cos(p.y * 0.35)));
	float grid = max(gx, gz) * 0.12;

	float dist_fade = smoothstep(14.0, 38.0, length(p));
	vec3 col = mix(shallow_col.rgb, deep_col.rgb, smoothstep(0.25, 0.85, n1) * 0.7 + dist_fade * 0.3);
	col = mix(col, foam_col.rgb, crest * 0.45);
	col += vec3(0.45, 0.65, 0.62) * grid * (1.0 - dist_fade);

	ALBEDO = col;
	ROUGHNESS = 0.52;
	METALLIC = 0.06;
}
