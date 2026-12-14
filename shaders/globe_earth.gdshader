shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mask_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir = vec3(0.55, 0.45, 0.70);
uniform float time_sec = 0.0;
uniform float relief_height = 0.048;
uniform float normal_depth = 0.88;
uniform float cloud_shadow_strength = 0.16;
uniform vec2 highlight_uv = vec2(0.585, 0.351);
uniform float highlight_strength = 0.0;

varying vec3 v_local_pos;

float wrap_lon_diff(float a, float b) {
	return mod(a - b + 540.0, 360.0) - 180.0;
}

float hash31_s(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3_s(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31_s(i);
	float n100 = hash31_s(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31_s(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31_s(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31_s(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31_s(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31_s(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31_s(i + vec3(1.0, 1.0, 1.0));
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

void vertex() {
	v_local_pos = VERTEX;
	vec3 vn = normalize(VERTEX);
	float v_lat = degrees(asin(clamp(vn.y, -1.0, 1.0)));
	float v_lon = degrees(atan(vn.x, vn.z));
	vec2 v_uv = vec2(fract((v_lon + 180.0) / 360.0), clamp((90.0 - v_lat) / 180.0, 0.002, 0.998));
	vec3 vm = textureLod(mask_tex, v_uv, 0.0).rgb;
	float disp = vm.r * vm.g * relief_height;
	VERTEX += vn * disp;
}

void fragment() {
	vec3 n = normalize(v_local_pos);
	float lat_deg = degrees(asin(clamp(n.y, -1.0, 1.0)));
	float lon_deg = degrees(atan(n.x, n.z));
	vec2 frag_uv = vec2(fract((lon_deg + 180.0) / 360.0), clamp((90.0 - lat_deg) / 180.0, 0.001, 0.999));

	// Seam-free wrapped derivatives across +/-180 deg antimeridian
	vec2 uv_dx = dFdx(frag_uv);
	vec2 uv_dy = dFdy(frag_uv);
	uv_dx.x -= round(uv_dx.x);
	uv_dy.x -= round(uv_dy.x);

	vec3 tex_albedo = textureGrad(albedo_tex, frag_uv, uv_dx, uv_dy).rgb;
	vec3 tex_mask = textureGrad(mask_tex, frag_uv, uv_dx, uv_dy).rgb;
	vec3 tex_norm = textureGrad(normal_tex, frag_uv, uv_dx, uv_dy).rgb;

	float land_mask = tex_mask.r;
	float elev = tex_mask.g;
	float shelf = tex_mask.b;

	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), tex_norm, clamp(land_mask * 1.1, 0.0, 1.0));
	NORMAL_MAP_DEPTH = mix(0.08, normal_depth, land_mask);

	// Raking hillshade contrast directly from tangent normal X/Y so mountain chains pop in relief
	vec2 slope_xy = (tex_norm.xy - vec2(0.5)) * 2.0;
	float hill_shade = clamp(dot(normalize(vec3(slope_xy * 1.5, 1.0)), normalize(vec3(-0.55, 0.45, 0.72))), 0.35, 1.25);

	vec3 base_col = tex_albedo * mix(1.0, hill_shade, land_mask * (0.28 + 0.52 * smoothstep(0.18, 0.85, elev)));

	// Subtle animated ocean swell shimmer in coastal & deep waters
	float wave_shimmer = sin(lat_deg * 4.5 + lon_deg * 1.8 + time_sec * 0.45) * 0.5 + 0.5;
	base_col *= mix(1.0, mix(0.94, 1.06, wave_shimmer), (1.0 - land_mask) * (0.40 + 0.38 * shelf));

	// Subtle cloud shadow projection synchronized with globe_clouds.gdshader drift
	float drift = time_sec * 0.022;
	float dc = cos(drift);
	float ds = sin(drift);
	vec3 rot_n = vec3(n.x * dc - n.z * ds, n.y, n.x * ds + n.z * dc);
	float cl_n = noise3_s(vec3(rot_n.x * 3.1, rot_n.y * 5.2, rot_n.z * 3.1) + normalize(sun_dir) * 0.06);
	float cl_shadow = smoothstep(0.52, 0.78, cl_n) * cloud_shadow_strength;
	base_col *= (1.0 - cl_shadow);

	// Renaissance woodcut cross-hatching on shaded elevated mountain flanks
	float hatch_a = abs(sin((lat_deg + lon_deg) * 5.4));
	float hatch_b = abs(sin((lat_deg - lon_deg) * 5.4));
	float hatch = smoothstep(0.86, 0.985, max(hatch_a, hatch_b));
	float shade_w = clamp(1.15 - hill_shade, 0.0, 1.0);
	base_col = mix(base_col, vec3(0.09, 0.065, 0.040), hatch * land_mask * smoothstep(0.24, 0.85, elev) * (0.14 + 0.22 * shade_w));

	// Fine antique-gold cartographic graticule lines (15 deg lat, 30 deg lon, Equator, Tropics)
	float cos_lat = max(0.2, cos(radians(lat_deg)));
	float lat_grid = 1.0 - smoothstep(0.0, 0.30, abs(mod(lat_deg + 7.5, 15.0) - 7.5));
	float lon_grid = 1.0 - smoothstep(0.0, 0.34 / cos_lat, abs(mod(lon_deg + 15.0, 30.0) - 15.0));
	float eq_line = 1.0 - smoothstep(0.0, 0.45, abs(lat_deg));
	float tropic_n = 1.0 - smoothstep(0.0, 0.30, abs(lat_deg - 23.44));
	float tropic_s = 1.0 - smoothstep(0.0, 0.30, abs(lat_deg + 23.44));
	float grid_alpha = max(lat_grid, lon_grid) * 0.13 + eq_line * 0.22 + max(tropic_n, tropic_s) * 0.11;
	base_col = mix(base_col, vec3(0.84, 0.66, 0.28), grid_alpha * (1.0 - land_mask * 0.62));

	// Astrolabe brass/gold highlight pulse around selected era
	if (highlight_strength > 0.001) {
		float d_lon = wrap_lon_diff(lon_deg, highlight_uv.x * 360.0 - 180.0);
		float d_lat = lat_deg - (90.0 - highlight_uv.y * 180.0);
		float dist_deg = sqrt(d_lon * d_lon * cos(radians(lat_deg)) * cos(radians(lat_deg)) + d_lat * d_lat);
		float pulse_r = 5.2 + 0.85 * sin(time_sec * 2.6);
		float ring = 1.0 - smoothstep(0.0, 1.1, abs(dist_deg - pulse_r));
		float outer_ring = 1.0 - smoothstep(0.0, 0.85, abs(dist_deg - 8.4));
		float glow = exp(-dist_deg * 0.24);
		base_col += vec3(0.96, 0.78, 0.32) * (ring * 0.58 + outer_ring * 0.25 + glow * 0.16) * highlight_strength;
	}

	// Natural sunlit day vs candlelit cosmic twilight separation while keeping geography readable
	float sun_ndotl = clamp(dot(n, normalize(sun_dir)), -1.0, 1.0);
	float day_factor = smoothstep(-0.22, 0.48, sun_ndotl);
	vec3 twilight_tint = mix(vec3(0.58, 0.66, 0.82), vec3(1.0, 0.96, 0.88), day_factor);
	base_col *= mix(0.64, 1.04, day_factor) * twilight_tint;

	ALBEDO = base_col;
	ROUGHNESS = mix(0.46, 0.92, land_mask);
	METALLIC = 0.02;
	SPECULAR = mix(0.28, 0.09, land_mask);
	EMISSION = base_col * mix(0.11, 0.22, day_factor);
}
