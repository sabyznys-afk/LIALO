shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 deep_col : source_color = vec4(0.055, 0.175, 0.215, 1.0);
uniform vec4 shallow_col : source_color = vec4(0.145, 0.365, 0.385, 1.0);
uniform vec4 foam_col : source_color = vec4(0.86, 0.82, 0.72, 1.0);
uniform float wave_amp = 0.11;
uniform float wave_freq = 0.24;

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
	float t = TIME * 0.26;
	vec2 p = v_world_pos.xz;
	float n1 = noise(p * 0.22 + vec2(t, -t * 0.5));
	float n2 = noise(p * 0.48 - vec2(t * 0.65, t * 0.4));
	float crest = smoothstep(0.66, 0.92, n1 * 0.65 + n2 * 0.35 + v_world_pos.y * 0.70);

	// Soft woodcut nautical chart grid etched gently onto the parchment-turquoise ocean
	float gx = smoothstep(0.975, 1.0, abs(cos(p.x * 0.28)));
	float gz = smoothstep(0.975, 1.0, abs(cos(p.y * 0.28)));
	float grid = max(gx, gz) * 0.085;

	float dist_fade = smoothstep(10.0, 30.0, length(p));
	vec3 col = mix(shallow_col.rgb, deep_col.rgb, smoothstep(0.22, 0.86, n1) * 0.68 + dist_fade * 0.32);
	col = mix(col, foam_col.rgb, crest * 0.26);
	col += vec3(0.46, 0.58, 0.52) * grid * (1.0 - dist_fade);

	ALBEDO = col;
	ROUGHNESS = 0.62;
	METALLIC = 0.03;
}
