shader_type canvas_item;

// LIALO Wave H4 — Pure Lag-Free Spinning Ouroboros All-Seeing Woodcut Eye Shader
uniform float u_time = 0.0;
uniform float u_alpha : hint_range(0.0, 1.0) = 1.0;
uniform float u_progress : hint_range(0.0, 1.0) = 0.5;
uniform vec2 u_resolution = vec2(1920.0, 1080.0);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 px = UV * u_resolution;
	vec2 center = u_resolution * 0.5 + vec2(0.0, -u_resolution.y * 0.03);
	float min_dim = min(u_resolution.x, u_resolution.y);
	vec2 p = (px - center) / (min_dim * 0.42);
	float r = length(p);
	float ang = atan(p.y, p.x);

	// Obsidian-parchment engraved background with gentle burin diagonal crosshatch
	vec3 bg_ink = vec3(0.038, 0.030, 0.025);
	vec3 bg_vel = vec3(0.095, 0.072, 0.048);
	float radial_glow = exp(-r * r * 1.45);
	vec3 col = mix(bg_ink, bg_vel, radial_glow * 0.85);

	float h1 = smoothstep(0.68, 0.96, abs(sin((px.x + px.y) * 0.36)));
	float h2 = smoothstep(0.72, 0.97, abs(sin((px.x - px.y) * 0.34)));
	col *= 1.0 - (h1 * 0.14 + h2 * 0.10) * smoothstep(0.25, 1.4, r);

	// 1. Outer counter-rotating Alchemical Compass Wheel + 5 Sacred Seals notches
	float ring_spin = ang - u_time * 0.42;
	float outer_band = smoothstep(0.020, 0.0, abs(r - 0.88)) + smoothstep(0.012, 0.0, abs(r - 0.78));
	float seal_ticks = smoothstep(0.92, 0.995, cos(ring_spin * 15.0)) * smoothstep(0.89, 0.86, r) * smoothstep(0.77, 0.80, r);
	float five_pent = smoothstep(0.90, 0.99, cos(ring_spin * 5.0)) * smoothstep(0.055, 0.0, abs(r - 0.83));
	vec3 antique_gold = vec3(0.92, 0.72, 0.30);
	vec3 ember_gold = vec3(1.0, 0.86, 0.44);
	col += antique_gold * (outer_band * 0.32 + seal_ticks * 0.28 + five_pent * 0.42);

	// 2. Spinning Radiant Woodcut Glory Rays behind the All-Seeing Eye
	float rays_a = ang + u_time * 0.55;
	float sun_rays = pow(0.5 + 0.5 * cos(rays_a * 24.0), 3.0);
	float long_rays = pow(0.5 + 0.5 * cos((ang - u_time * 0.32) * 12.0), 4.0);
	float ray_mask = smoothstep(0.74, 0.42, r) * smoothstep(0.16, 0.32, r);
	col += ember_gold * (sun_rays * 0.24 + long_rays * 0.30) * ray_mask;

	// 3. Majestic Spinning Woodcut All-Seeing Eye (rotates smoothly as a sacred astrolabe lens)
	float eye_rot = u_time * 0.65;
	float ce = cos(eye_rot);
	float se = sin(eye_rot);
	vec2 ep = mat2(vec2(ce, -se), vec2(se, ce)) * p;

	// Engraved almond sclera silhouette (double woodcut outline)
	float almond_y = abs(ep.y) + 0.42 * (ep.x * ep.x) / 0.42;
	float eye_border = smoothstep(0.022, 0.0, abs(almond_y - 0.34)) * step(abs(ep.x), 0.66);
	float eye_inner = smoothstep(0.32, 0.28, almond_y) * step(abs(ep.x), 0.62);
	float sclera_hatch = smoothstep(0.50, 0.92, abs(sin((ep.x * 58.0 + ep.y * 58.0))));
	vec3 sclera_col = vec3(0.84, 0.76, 0.58) * (1.0 - sclera_hatch * 0.22);
	col = mix(col, sclera_col * 0.55, eye_inner * 0.55);
	col += ember_gold * eye_border * 0.78;

	// Rotating Iris mandala (spins slightly faster for hypnotic mechanical elegance)
	float iris_r = length(ep);
	float iris_a = atan(ep.y, ep.x) - u_time * 1.15;
	float iris_disc = smoothstep(0.245, 0.225, iris_r);
	float iris_ring = smoothstep(0.016, 0.0, abs(iris_r - 0.235)) + smoothstep(0.010, 0.0, abs(iris_r - 0.165));
	float iris_filaments = 0.5 + 0.5 * cos(iris_a * 28.0 + sin(iris_r * 38.0) * 1.6);
	vec3 iris_col = mix(vec3(0.46, 0.22, 0.06), vec3(0.98, 0.76, 0.24), iris_filaments);
	col = mix(col, iris_col, iris_disc * 0.92);
	col += ember_gold * iris_ring * 0.85;

	// Vertical slit occult pupil + gleaming specular glint
	float slit_x = abs(ep.x) * 2.5 + abs(ep.y) * 0.85;
	float pupil = smoothstep(0.11, 0.075, slit_x) * smoothstep(0.17, 0.14, iris_r);
	col = mix(col, vec3(0.02, 0.015, 0.015), pupil);
	float glint = smoothstep(0.045, 0.012, length(p - vec2(-0.065, -0.055)));
	col += vec3(1.0, 0.96, 0.82) * glint * 0.85;

	// Crisp outer antique-gold progress arc ring + seamless paper grain
	float prog_arc = smoothstep(-PI, PI, ang);
	float prog_ring = smoothstep(0.013, 0.0, abs(r - 0.94)) * step(prog_arc, u_progress);
	float paper_gr = (hash21(floor(px * 0.5)) - 0.5) * 0.022;
	float vig = smoothstep(1.85, 0.65, r);
	col = clamp((col + vec3(paper_gr)) * mix(0.45, 1.0, vig), vec3(0.0), vec3(1.0));
	col += ember_gold * prog_ring * 0.72;

	COLOR = vec4(col, u_alpha);
}
