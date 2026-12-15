shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform vec3 earthshine_col = vec3(0.11, 0.14, 0.22);

varying vec3 v_local_pos;
varying vec3 v_world_pos;

vec3 hash33(vec3 p) {
	p = vec3(
		dot(p, vec3(127.1, 311.7, 74.7)),
		dot(p, vec3(269.5, 183.3, 246.1)),
		dot(p, vec3(113.5, 271.9, 124.6))
	);
	return fract(sin(p) * 43758.5453123);
}

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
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

// Procedural lunar impact crater height contribution
float crater_layer(vec3 p, float scale, float depth, float rim_h) {
	vec3 sp = p * scale;
	vec3 ip = floor(sp);
	vec3 fp = fract(sp);
	float min_d = 2.0;
	for (int z = -1; z <= 1; z++) {
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec3 g = vec3(float(x), float(y), float(z));
				vec3 rnd = hash33(ip + g);
				vec3 center = g + 0.18 + 0.64 * rnd;
				float d = length(center - fp);
				min_d = min(min_d, d);
			}
		}
	}
	float bowl = -depth * smoothstep(0.46, 0.06, min_d);
	float rim = rim_h * exp(-pow((min_d - 0.44) * 9.5, 2.0));
	return bowl + rim;
}

float moon_height(vec3 p) {
	float h = 0.0;
	h += crater_layer(p, 3.6, 0.55, 0.28);
	h += crater_layer(p + vec3(2.3, 1.1, 4.7), 8.2, 0.28, 0.15);
	h += crater_layer(p + vec3(5.1, 3.4, 1.9), 18.0, 0.12, 0.07);
	h += (noise3(p * 12.0) - 0.5) * 0.10;
	return h;
}

void vertex() {
	v_local_pos = normalize(VERTEX);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n_local = normalize(v_local_pos);
	vec3 world_n = normalize((MODEL_MATRIX * vec4(v_local_pos, 0.0)).xyz);

	// Tangent basis on sphere for crater relief normal perturbation
	vec3 up_ref = abs(n_local.y) < 0.92 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 t1 = normalize(cross(up_ref, n_local));
	vec3 t2 = normalize(cross(n_local, t1));

	float eps = 0.014;
	float h0 = moon_height(n_local);
	float hx = moon_height(normalize(n_local + t1 * eps)) - h0;
	float hy = moon_height(normalize(n_local + t2 * eps)) - h0;
	vec3 pert_local = normalize(n_local - (t1 * hx + t2 * hy) * 5.2);
	vec3 pert_world = normalize((MODEL_MATRIX * vec4(pert_local, 0.0)).xyz);

	// Lunar Maria (dark basalt plains) vs bright highland regolith + ejecta rays
	float maria_n = noise3(n_local * 2.2 + vec3(1.3, 0.7, 2.1)) * 0.65 + noise3(n_local * 4.8) * 0.35;
	float is_maria = smoothstep(0.46, 0.68, maria_n);
	float grain = noise3(n_local * 28.0);

	vec3 highland = vec3(0.84, 0.79, 0.69);
	vec3 maria = vec3(0.50, 0.48, 0.44);
	vec3 albedo = mix(highland, maria, is_maria) * (0.88 + 0.20 * grain);
	albedo *= clamp(1.0 + h0 * 0.22, 0.78, 1.18);

	// Sunlit phase + crater wall shadow contrast + soft cool earthshine
	vec3 sdir = normalize(sun_dir);
	float macro_lit = smoothstep(-0.16, 0.34, dot(world_n, sdir));
	float ndotl = max(0.0, dot(pert_world, sdir));
	// Lommel-Seeliger-like lunar flat-albedo falloff near terminator with soft crater relief
	float v_dot = max(0.15, dot(normalize(CAMERA_POSITION_WORLD - v_world_pos), pert_world));
	float lunar_diff = (ndotl / (ndotl + v_dot * 0.55 + 0.18) * 1.28 + 0.16) * macro_lit;

	vec3 lit_col = albedo * lunar_diff * vec3(1.04, 0.99, 0.90);
	vec3 night_col = albedo * earthshine_col * (0.65 + 0.35 * (1.0 - is_maria));
	// Subtle crescent rim glow on sunlit limb
	float limb = pow(1.0 - clamp(dot(normalize(CAMERA_POSITION_WORLD - v_world_pos), world_n), 0.0, 1.0), 3.4);
	vec3 final_col = lit_col + night_col + vec3(0.92, 0.86, 0.72) * limb * macro_lit * 0.18;

	ALBEDO = final_col;
}
