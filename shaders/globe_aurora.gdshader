shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform float time_sec = 0.0;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float aurora_strength = 0.42;

varying vec3 v_local_pos;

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

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 n = normalize(v_local_pos);
	float abs_lat = abs(degrees(asin(clamp(n.y, -1.0, 1.0))));
	// Restrict aurora ovals to polar geomagnetic latitudes (61..82 deg)
	float oval = smoothstep(59.0, 66.0, abs_lat) * (1.0 - smoothstep(75.0, 83.5, abs_lat));
	if (oval <= 0.005) {
		discard;
	}

	float lon = atan(n.x, n.z);
	float w1 = noise2(vec2(lon * 4.5 + time_sec * 0.11, n.y * 5.0 - time_sec * 0.06));
	float w2 = noise2(vec2(lon * 9.5 - time_sec * 0.16, n.y * 12.0 + time_sec * 0.08));
	float curtain = smoothstep(0.42, 0.86, w1 * 0.62 + w2 * 0.38);

	// Restrained emerald-teal and pale warm-gold, stronger toward the twilight/night limb
	float sun_dot = dot(n, normalize(sun_dir));
	float twilight_weight = smoothstep(0.45, -0.35, sun_dot);
	float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float limb_boost = pow(1.0 - ndotv * 0.55, 1.4);

	vec3 col_emerald = vec3(0.20, 0.78, 0.62);
	vec3 col_gold = vec3(0.88, 0.72, 0.32);
	vec3 aur_col = mix(col_emerald, col_gold, smoothstep(0.45, 0.88, w2));

	float alpha = oval * curtain * aurora_strength * mix(0.28, 1.0, twilight_weight) * limb_boost;
	ALBEDO = aur_col * alpha;
	ALPHA = clamp(alpha, 0.0, 0.65);
}
