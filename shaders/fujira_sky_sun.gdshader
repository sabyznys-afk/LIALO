shader_type canvas_item;

// Minimalistic Single-Pass Alpine Dawn Sky Shader for Fujira Studios
// Calm dark obsidian-to-amber dawn horizon with soft solar glow and single hairline halo.

uniform float u_time = 0.0;
uniform vec2 u_sun_uv = vec2(0.5, 0.42);
uniform float u_sky_alpha : hint_range(0.0, 1.0) = 1.0;
uniform vec2 u_resolution = vec2(1920.0, 1080.0);

void fragment() {
	vec2 uv = UV;
	float aspect = u_resolution.x / max(1.0, u_resolution.y);

	// Calm minimalistic 4-stop obsidian-amber dawn merging back into dark base below horizon
	vec3 c_zenith  = vec3(0.032, 0.028, 0.036);
	vec3 c_mid_up  = vec3(0.075, 0.056, 0.052);
	vec3 c_horizon = vec3(0.240, 0.145, 0.085);
	vec3 c_ground  = vec3(0.030, 0.024, 0.022);

	vec3 sky = mix(c_zenith, c_mid_up, smoothstep(0.0, 0.34, uv.y));
	sky = mix(sky, c_horizon, smoothstep(0.32, 0.56, uv.y) * u_sky_alpha);
	sky = mix(sky, c_ground, smoothstep(0.56, 0.72, uv.y));

	vec2 d = (uv - u_sun_uv) * vec2(aspect, 1.0);
	float r = length(d);
	float horizon_clip = smoothstep(0.72, 0.42, uv.y);

	// Restrained warm dawn glow & single hairline concentric ring
	float bloom = (exp(-r * r * 14.0) * 0.42 + exp(-r * r * 3.8) * 0.16) * horizon_clip;
	sky += vec3(1.0, 0.80, 0.46) * bloom * u_sky_alpha;

	float halo_ring = smoothstep(0.0022, 0.0, abs(r - 0.155)) * 0.18 * horizon_clip;
	sky += vec3(0.96, 0.82, 0.48) * halo_ring * u_sky_alpha;

	// Calm minimal solar disc
	float disc = smoothstep(0.068, 0.056, r) * horizon_clip;
	sky = mix(sky, vec3(1.0, 0.91, 0.68), disc * 0.88 * u_sky_alpha);

	// Subtle outer vignette framing
	float vig = smoothstep(0.45, 0.96, length((uv - 0.5) * vec2(1.15, 1.0))) * 0.52;
	sky = mix(sky, vec3(0.018, 0.014, 0.016), vig);

	COLOR = vec4(clamp(sky, vec3(0.0), vec3(1.0)), 1.0);
}
