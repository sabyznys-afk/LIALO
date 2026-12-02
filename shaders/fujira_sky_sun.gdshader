shader_type canvas_item;

// LIALO Wave H5 — Single-Pass Fujira Studio Alpine Sunrise Sky + Woodcut Sunbeams Shader
// Eliminates 44 per-frame CPU polygon draws for locked 60fps intro smoothness.

uniform float u_time = 0.0;
uniform vec2 u_sun_uv = vec2(0.5, 0.42);
uniform float u_sky_alpha : hint_range(0.0, 1.0) = 1.0;
uniform vec2 u_resolution = vec2(1920.0, 1080.0);

void fragment() {
	vec2 uv = UV;
	float aspect = u_resolution.x / max(1.0, u_resolution.y);

	// 4-stop warm alpine sunrise parchment gradient
	vec3 c_zenith = vec3(0.09, 0.075, 0.085);
	vec3 c_mid_up = vec3(0.24, 0.16, 0.12);
	vec3 c_mid_lo = vec3(0.58, 0.36, 0.18);
	vec3 c_horizon = vec3(0.90, 0.72, 0.44);

	vec3 sky = mix(c_zenith, c_mid_up, smoothstep(0.0, 0.28, uv.y));
	sky = mix(sky, c_mid_lo, smoothstep(0.24, 0.56, uv.y));
	sky = mix(sky, c_horizon, smoothstep(0.52, 0.88, uv.y));

	vec2 d = (uv - u_sun_uv) * vec2(aspect, 1.0);
	float r = length(d);
	float ang = atan(d.y, d.x);

	// 32 rotating sunbeams + 12 counter-rotating golden corona rays
	float ray32 = pow(0.5 + 0.5 * cos(ang * 32.0 + u_time * 0.22), 3.2);
	float ray12 = pow(0.5 + 0.5 * cos(ang * 12.0 - u_time * 0.35), 4.0);
	float horizon_clip = smoothstep(0.90, 0.45, uv.y);
	float beam_mask = smoothstep(0.05, 0.22, r) * smoothstep(1.35, 0.25, r) * horizon_clip;
	sky += vec3(1.0, 0.82, 0.46) * (ray32 * 0.16 + ray12 * 0.22) * beam_mask;

	// Warm solar bloom + crisp antique astrolabe rings & degree ticks
	float bloom = exp(-r * r * 12.0) * 0.65 + exp(-r * r * 3.2) * 0.28;
	sky += vec3(1.0, 0.86, 0.52) * bloom * u_sky_alpha;

	float astro_r1 = smoothstep(0.005, 0.0, abs(r - 0.22));
	float astro_r2 = smoothstep(0.003, 0.0, abs(r - 0.28));
	float astro_ticks = smoothstep(0.90, 0.99, cos((ang + u_time * 0.15) * 36.0)) * smoothstep(0.285, 0.275, r) * smoothstep(0.215, 0.225, r);
	sky += vec3(0.98, 0.84, 0.50) * (astro_r1 * 0.34 + astro_r2 * 0.24 + astro_ticks * 0.28) * horizon_clip;

	// crisp solar disc
	float disc = smoothstep(0.088, 0.072, r);
	sky = mix(sky, vec3(1.0, 0.94, 0.72), disc * 0.92 * u_sky_alpha);

	// Soft woodcut sky grain
	float hatch = smoothstep(0.75, 0.98, abs(sin((uv.x * u_resolution.x + uv.y * u_resolution.y) * 0.24))) * 0.03;
	sky -= vec3(hatch);

	COLOR = vec4(clamp(sky, vec3(0.0), vec3(1.0)), 1.0);
}
