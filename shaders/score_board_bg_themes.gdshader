shader_type canvas_item;

uniform float theme_a = 0.0;
uniform float theme_b = 1.0;
uniform float blend_t = 0.0;
uniform float heat = 0.25;
uniform float progress = 0.0;
uniform float anim_time = 0.0;
uniform float circle_mask = 0.0;
uniform vec2 aspect = vec2(1.0, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = p * 2.07 + vec2(3.1, 5.7);
		a *= 0.5;
	}
	return v;
}

vec3 eval_theme(int idx, vec2 uv, vec2 p, float t, float h) {
	float r = length(p);
	float ang = atan(p.y, p.x);

	if (idx == 0) {
		// 0: Hearth Embers & Forge Convection
		float n = fbm(vec2(p.x * 2.4, p.y * 2.4 - t * (0.45 + h * 0.4)));
		float spark = smoothstep(0.84, 0.98, vnoise(vec2(uv.x * 16.0 + sin(t + uv.y * 5.0), uv.y * 12.0 - t * 2.4)));
		vec3 base = mix(vec3(0.08, 0.03, 0.02), vec3(0.42, 0.13, 0.04), n);
		return base + vec3(1.0, 0.55, 0.14) * spark * (0.55 + h * 0.5);
	} else if (idx == 1) {
		// 1: Celestial Brass Astrolabe & Orbiting Rings
		float ring1 = smoothstep(0.035, 0.0, abs(r - 0.58 + sin(ang * 4.0 + t * 1.4) * 0.02));
		float ring2 = smoothstep(0.025, 0.0, abs(r - 0.36));
		float spokes = smoothstep(0.92, 1.0, abs(sin(ang * 6.0 - t * 0.55))) * smoothstep(0.85, 0.25, r);
		vec3 col = mix(vec3(0.04, 0.06, 0.12), vec3(0.11, 0.18, 0.30), 1.0 - smoothstep(0.1, 1.1, r));
		return col + vec3(0.95, 0.76, 0.30) * (ring1 * 0.45 + ring2 * 0.35 + spokes * 0.25);
	} else if (idx == 2) {
		// 2: Tavern Night Rain & Lantern Ripples
		float streak = smoothstep(0.72, 0.98, vnoise(vec2(uv.x * 22.0 + uv.y * 4.0, uv.y * 4.0 - t * 3.6)));
		float ripple = 0.5 + 0.5 * sin(r * 24.0 - t * 3.5);
		vec3 col = mix(vec3(0.03, 0.07, 0.11), vec3(0.10, 0.20, 0.28), ripple * smoothstep(0.95, 0.1, r) * 0.4);
		return col + vec3(0.45, 0.80, 1.0) * streak * 0.28;
	} else if (idx == 3) {
		// 3: Arcane Ley-Line Rune Lattice
		vec2 g = abs(fract(p * 3.2 + vec2(t * 0.18, -t * 0.12)) - 0.5);
		float grid = smoothstep(0.06, 0.0, min(g.x, g.y));
		float node = smoothstep(0.16, 0.02, length(g));
		return vec3(0.05, 0.04, 0.12) + vec3(0.32, 0.86, 1.0) * grid * 0.28 + vec3(0.76, 0.54, 1.0) * node * 0.36;
	} else if (idx == 4) {
		// 4: Crimson Velvet Blood Tide
		float w = fbm(vec2(p.x * 2.1 + t * 0.35, p.y * 2.1 + sin(t * 0.7) * 0.4));
		float pulse = 0.5 + 0.5 * sin(t * 2.6 - r * 7.0);
		vec3 col = mix(vec3(0.10, 0.02, 0.03), vec3(0.46, 0.06, 0.10), w);
		return col + vec3(0.95, 0.22, 0.26) * pulse * smoothstep(0.9, 0.05, r) * 0.26;
	} else if (idx == 5) {
		// 5: Gilded Florin Sunbeams & Gold Dust
		float rays = smoothstep(0.3, 1.0, sin(ang * 7.0 + t * 0.6)) * smoothstep(1.1, 0.05, r);
		float dust = smoothstep(0.86, 0.99, vnoise(uv * 18.0 + vec2(t * 0.5, -t * 0.9)));
		return vec3(0.08, 0.06, 0.02) + vec3(0.98, 0.80, 0.28) * (rays * 0.28 + dust * 0.55);
	} else if (idx == 6) {
		// 6: Enchanted Emerald Mist & Fireflies
		float mist = fbm(p * 2.3 + vec2(-t * 0.28, t * 0.22));
		float flies = smoothstep(0.88, 0.99, vnoise(uv * 14.0 + vec2(sin(t * 0.9), cos(t * 0.7)) * 1.4));
		return mix(vec3(0.02, 0.08, 0.06), vec3(0.08, 0.30, 0.20), mist) + vec3(0.55, 1.0, 0.62) * flies * 0.65;
	} else if (idx == 7) {
		// 7: Indigo Stormfront & Micro-Lightning
		float clouds = fbm(p * 2.6 - vec2(t * 0.42, 0.0));
		float bolt = smoothstep(0.94, 1.0, sin(t * 5.2 + clouds * 8.0)) * (0.4 + h * 0.6);
		return mix(vec3(0.04, 0.05, 0.14), vec3(0.16, 0.20, 0.42), clouds) + vec3(0.62, 0.90, 1.0) * bolt * 0.48;
	} else if (idx == 8) {
		// 8: Chronos Hourglass Vortex & Golden Sands
		float swirl = sin(r * 18.0 - ang * 3.0 - t * 3.2);
		float sand = smoothstep(0.35, 1.0, swirl) * smoothstep(1.0, 0.08, r);
		return vec3(0.06, 0.05, 0.08) + mix(vec3(0.92, 0.72, 0.28), vec3(0.45, 0.88, 1.0), 0.35) * sand * 0.38;
	} else if (idx == 9) {
		// 9: Gothic Stained Glass Rose Kaleidoscope
		float seg = abs(sin(ang * 4.0 + sin(r * 6.0 - t * 0.7)));
		float pane = smoothstep(0.15, 0.95, seg);
		vec3 stain = mix(vec3(0.48, 0.10, 0.22), vec3(0.14, 0.34, 0.56), 0.5 + 0.5 * cos(ang * 2.0 + t * 0.5));
		return vec3(0.05, 0.04, 0.06) + stain * pane * 0.55 + vec3(0.95, 0.78, 0.35) * smoothstep(0.08, 0.0, seg) * 0.25;
	} else if (idx == 10) {
		// 10: Phantom Obsidian-Teal Mist & Lantern Glow
		float m = fbm(vec2(p.x * 2.0 + sin(t * 0.4) * 0.5, p.y * 2.0 - t * 0.32));
		float orb1 = smoothstep(0.42, 0.0, length(p - vec2(cos(t * 0.9) * 0.35, sin(t * 1.1) * 0.22)));
		return mix(vec3(0.02, 0.05, 0.07), vec3(0.08, 0.26, 0.30), m) + vec3(0.42, 0.96, 0.92) * orb1 * 0.42;
	} else {
		// 11: Solar Eclipse Corona Rays
		float ring = smoothstep(0.06, 0.0, abs(r - 0.44));
		float corona = smoothstep(0.0, 1.0, abs(cos(ang * 9.0 - t * 0.85))) * smoothstep(1.05, 0.38, r);
		return vec3(0.04, 0.02, 0.05) + vec3(1.0, 0.72, 0.24) * (ring * 0.52 + corona * 0.28);
	}
}

void fragment() {
	vec2 centered = (UV - 0.5) * 2.0 * vec2(aspect.x / max(aspect.y, 0.001), 1.0);
	float radial = length(UV - 0.5) * 2.0;

	if (circle_mask > 0.5 && radial > 0.98) {
		discard;
	}

	int idx_a = clamp(int(round(theme_a)), 0, 11);
	int idx_b = clamp(int(round(theme_b)), 0, 11);
	float t = anim_time;

	vec3 ca = eval_theme(idx_a, UV, centered, t, heat);
	vec3 cb = eval_theme(idx_b, UV, centered, t, heat);
	vec3 col = mix(ca, cb, smoothstep(0.0, 1.0, clamp(blend_t, 0.0, 1.0)));

	// Darken softly around edges so HUD numbers & score equations always pop cleanly
	float vig = 1.0 - smoothstep(0.45, 1.18, radial) * 0.48;
	float edge_fade = (circle_mask > 0.5) ? (1.0 - smoothstep(0.84, 0.98, radial)) : 1.0;
	col *= vig * (0.78 + clamp(progress, 0.0, 1.0) * 0.22 + heat * 0.14);

	COLOR = vec4(col, (0.76 + heat * 0.10) * edge_fade);
}
