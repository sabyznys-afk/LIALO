shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

uniform float time_sec = 0.0;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform vec3 sun_visual_dir = vec3(0.095, -0.180, -0.979);
uniform float nebula_drift = 0.015;
uniform float solar_activity = 1.0;

varying vec3 v_dir;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 hash33(vec3 p) {
	p = vec3(
		dot(p, vec3(127.1, 311.7, 74.7)),
		dot(p, vec3(269.5, 183.3, 246.1)),
		dot(p, vec3(113.5, 271.9, 124.6))
	);
	return fract(sin(p) * 43758.5453123);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise3(p);
		p = p * 2.08 + vec3(3.1, 1.7, 5.3);
		a *= 0.5;
	}
	return v;
}

vec3 star_octave(vec3 d, float scale, float density, float size_sharp, float t) {
	vec3 gp = d * scale;
	vec3 ip = floor(gp);
	vec3 fp = fract(gp) - 0.5;
	vec3 rnd = hash33(ip);
	if (rnd.x < density) {
		return vec3(0.0);
	}
	vec3 off = (rnd - 0.5) * 0.62;
	float dist = length(fp - off);
	float pt = smoothstep(size_sharp, 0.0, dist);
	float twinkle = 0.76 + 0.24 * sin(t * (1.2 + rnd.y * 2.6) + rnd.z * 62.8);
	// Spectral color variety: cool blue-white, ivory, antique gold, soft amber
	vec3 tint = mix(vec3(0.76, 0.86, 1.0), vec3(1.0, 0.96, 0.88), rnd.y);
	tint = mix(tint, vec3(1.0, 0.82, 0.52), smoothstep(0.65, 1.0, rnd.z));
	float lum = mix(0.45, 1.15, pow(rnd.x, 3.0));
	return tint * pt * twinkle * lum;
}

vec3 distant_galaxy(vec3 d, vec3 center_dir, float radius_rad, float tilt_ang, float squash, vec3 core_col, vec3 arm_col) {
	vec3 c = normalize(center_dir);
	float cos_a = dot(d, c);
	if (cos_a < 0.90) {
		return vec3(0.0);
	}
	vec3 up_ref = abs(c.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 bx = normalize(cross(up_ref, c));
	vec3 by = normalize(cross(c, bx));
	vec2 p = vec2(dot(d, bx), dot(d, by)) / max(0.001, radius_rad);
	float ca = cos(tilt_ang);
	float sa = sin(tilt_ang);
	vec2 pr = vec2(p.x * ca - p.y * sa, (p.x * sa + p.y * ca) * squash);
	float r = length(pr);
	if (r > 1.35) {
		return vec3(0.0);
	}
	float ang = atan(pr.y, pr.x);
	float spiral = 0.5 + 0.5 * cos(ang * 2.0 - log(max(r, 0.04)) * 4.6);
	float core = exp(-r * r * 14.0);
	float disk = exp(-r * 2.7) * (0.42 + 0.58 * spiral) * (1.0 - smoothstep(0.75, 1.28, r));
	float dust_n = 0.72 + 0.28 * noise3(d * 68.0);
	return (core_col * core * 0.92 + arm_col * disk * 0.52) * dust_n;
}

void vertex() {
	v_dir = normalize(VERTEX);
}

void fragment() {
	vec3 d = normalize(v_dir);
	vec3 deep_navy = vec3(0.008, 0.013, 0.028);
	vec3 warm_void = vec3(0.026, 0.019, 0.022);
	vec3 base = mix(deep_navy, warm_void, smoothstep(-0.65, 0.65, d.y) * 0.42);

	// 1. Multi-layer Galactic Plane & Swirling Cosmic Nebula
	float c_dr = cos(time_sec * nebula_drift);
	float s_dr = sin(time_sec * nebula_drift);
	vec3 neb_d = vec3(d.x * c_dr - d.z * s_dr, d.y, d.x * s_dr + d.z * c_dr);
	float galactic_band = exp(-pow((d.y * 0.58 + d.x * 0.44 - d.z * 0.36) * 2.8, 2.0));
	float neb_a = fbm3(neb_d * 3.8 + vec3(time_sec * 0.006, 0.0, -time_sec * 0.004));
	float neb_b = fbm3(neb_d * 8.4 - vec3(0.0, time_sec * 0.008, 0.0));
	float neb_n = neb_a * 0.65 + neb_b * 0.35;

	base += vec3(0.042, 0.056, 0.098) * galactic_band * smoothstep(0.28, 0.78, neb_n);
	base += vec3(0.068, 0.046, 0.026) * galactic_band * smoothstep(0.48, 0.86, neb_n) * 0.72;
	base += vec3(0.022, 0.054, 0.064) * smoothstep(0.46, 0.88, neb_b) * (0.35 + 0.65 * galactic_band);
	// Subtle dark dust lane carving depth inside the Milky Way band
	float dust_lane = galactic_band * smoothstep(0.48, 0.74, neb_b) * 0.32;
	base *= (1.0 - dust_lane);

	// 2. Distant Galaxies in varied corners of deep space
	base += distant_galaxy(d, vec3(-0.62, 0.34, -0.70), 0.062, 0.55, 1.85, vec3(1.0, 0.90, 0.70), vec3(0.54, 0.70, 0.96));
	base += distant_galaxy(d, vec3(0.56, 0.40, -0.72), 0.046, -0.42, 2.25, vec3(0.98, 0.84, 0.62), vec3(0.76, 0.62, 0.88));
	base += distant_galaxy(d, vec3(-0.38, -0.48, -0.78), 0.038, 1.05, 1.65, vec3(0.96, 0.88, 0.74), vec3(0.52, 0.76, 0.84));

	// 3. Three apparent-distance octaves of stars (thousands of varied stars)
	base += star_octave(d, 72.0, 0.955, 0.22, time_sec) * 0.82;
	base += star_octave(d, 138.0, 0.925, 0.20, time_sec * 1.15) * 0.62;
	base += star_octave(d, 240.0, 0.895, 0.19, time_sec * 0.85) * 0.42;

	// 4. Solar atmosphere glow aligned to visible Sun direction & lighting sun_dir
	float vis_align = max(0.0, dot(d, normalize(sun_visual_dir)));
	float vis_corona = pow(vis_align, 28.0) * 0.28 + pow(vis_align, 140.0) * 0.65;
	base += vec3(1.0, 0.78, 0.40) * vis_corona * solar_activity * 0.48;

	float key_align = max(0.0, dot(d, normalize(sun_dir)));
	base += vec3(0.96, 0.76, 0.40) * pow(key_align, 22.0) * solar_activity * 0.10;

	// Faint Renaissance celestial armillary graticule arcs in deep space
	float lat = degrees(asin(clamp(d.y, -1.0, 1.0)));
	float lon = degrees(atan(d.x, d.z));
	float cel_eq = 1.0 - smoothstep(0.0, 0.20, abs(lat));
	float cel_mer = 1.0 - smoothstep(0.0, 0.16, abs(mod(lon + 22.5, 45.0) - 22.5));
	base += vec3(0.30, 0.23, 0.11) * max(cel_eq * 0.055, cel_mer * 0.032);

	ALBEDO = base;
}
