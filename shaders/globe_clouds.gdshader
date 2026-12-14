shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

uniform float time_sec = 0.0;
uniform float cloud_opacity = 0.28;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform vec3 cloud_tint = vec3(0.96, 0.91, 0.81);
uniform vec3 cloud_shadow_tint = vec3(0.34, 0.36, 0.44);
uniform vec3 dest_dir_0 = vec3(0.0, 0.0, 1.0);
uniform vec3 dest_dir_1 = vec3(0.0, 0.0, 1.0);
uniform vec3 dest_dir_2 = vec3(0.0, 0.0, 1.0);
uniform vec3 dest_dir_3 = vec3(0.0, 0.0, 1.0);
uniform vec3 dest_dir_4 = vec3(0.0, 0.0, 1.0);

// 1.0 = destination unlocked (clouds parted gently), 0.0 = locked (storm shroud covers region)
uniform float dest_unlock_0 = 1.0;
uniform float dest_unlock_1 = 0.0;
uniform float dest_unlock_2 = 0.0;
uniform float dest_unlock_3 = 0.0;
uniform float dest_unlock_4 = 0.0;

varying vec3 v_local_pos;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise3(p);
		p = p * 2.1 + vec3(4.3, 9.1, 2.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_local_pos = VERTEX;
}

void fragment() {
	vec3 n = normalize(v_local_pos);
	float drift = time_sec * 0.022;
	float c = cos(drift);
	float s = sin(drift);
	vec3 rot_n = vec3(n.x * c - n.z * s, n.y, n.x * s + n.z * c);

	float bands = fbm3(vec3(rot_n.x * 3.1, rot_n.y * 5.2, rot_n.z * 3.1));
	float detail = fbm3(rot_n * 7.5 + vec3(1.7, 0.4, 2.9));
	float wisp = smoothstep(0.46, 0.78, bands * 0.74 + detail * 0.26);

	// Unlocked destinations gently clear clouds (~10 deg); locked destinations retain atmospheric cloud shroud
	float c0 = smoothstep(0.994, 0.960, dot(n, normalize(dest_dir_0)));
	float c1 = smoothstep(0.994, 0.960, dot(n, normalize(dest_dir_1)));
	float c2 = smoothstep(0.994, 0.960, dot(n, normalize(dest_dir_2)));
	float c3 = smoothstep(0.994, 0.960, dot(n, normalize(dest_dir_3)));
	float c4 = smoothstep(0.994, 0.960, dot(n, normalize(dest_dir_4)));

	float clear_mul = mix(1.0, c0, dest_unlock_0)
		* mix(1.0, c1, dest_unlock_1)
		* mix(1.0, c2, dest_unlock_2)
		* mix(1.0, c3, dest_unlock_3)
		* mix(1.0, c4, dest_unlock_4);

	float lock_boost = (1.0 - c0) * (1.0 - dest_unlock_0)
		+ (1.0 - c1) * (1.0 - dest_unlock_1)
		+ (1.0 - c2) * (1.0 - dest_unlock_2)
		+ (1.0 - c3) * (1.0 - dest_unlock_3)
		+ (1.0 - c4) * (1.0 - dest_unlock_4);
	lock_boost = clamp(lock_boost, 0.0, 1.0);

	float polar_fade = 1.0 - smoothstep(0.75, 0.95, abs(n.y)) * 0.55;
	float day_lit = smoothstep(-0.30, 0.55, dot(n, normalize(sun_dir)));
	vec3 col = mix(cloud_shadow_tint, cloud_tint, 0.28 + 0.72 * day_lit);
	col = mix(col, vec3(0.48, 0.44, 0.39), lock_boost * 0.38);

	float alpha_base = max(wisp * cloud_opacity, lock_boost * (0.42 + 0.24 * bands));
	ALBEDO = col;
	ALPHA = clamp(alpha_base * clear_mul * polar_fade * mix(0.55, 1.0, day_lit), 0.0, 0.85);
}
