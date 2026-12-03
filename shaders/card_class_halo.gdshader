shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

// LIALO Wave H1 — Swirling Outer Halo Backdrop behind 3D MAGE & THIEF Cards
// mode = 1: MAGE luminous violet-cyan arcane flame aura + orbital rune ticks
// mode = 4: THIEF creeping obsidian shadow-smoke tendrils + subtle crimson/emerald blade wisps

uniform int mode = 1;
uniform float mage_charge = 0.0;
uniform float hover_glow = 0.0;
uniform vec4 accent_color : source_color = vec4(0.32, 0.74, 1.0, 1.0);

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
		mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	v += vnoise(p) * 0.58;
	v += vnoise(p * 2.13 + vec2(3.7, 1.9)) * 0.28;
	v += vnoise(p * 4.21 - vec2(1.4, 5.2)) * 0.14;
	return v;
}

void fragment() {
	vec2 uv = UV;
	// Signed-like box distance outside inner card rect (approx [0.138..0.862] x [0.105..0.895])
	vec2 d_box = max(abs(uv - vec2(0.5)) - vec2(0.345, 0.378), vec2(0.0));
	float out_d = length(d_box * vec2(1.0, 1.28));
	float fade_outer = smoothstep(0.19, 0.015, out_d);
	float edge_core = smoothstep(0.085, 0.0, out_d);
	float t = TIME;

	if (mode == 1) {
		// MAGE: Flowing violet-cyan arcane flame wisps + orbital astrolabe ticks
		vec2 p = uv - vec2(0.5);
		float ang = atan(p.y * 1.35, p.x);
		float n1 = fbm(vec2(uv.x * 6.5 + sin(t * 0.9) * 0.35, uv.y * 8.5 - t * (1.85 + mage_charge * 1.1)));
		float wisps = smoothstep(0.34, 0.82, n1);
		float rune_band = smoothstep(0.016, 0.002, abs(out_d - 0.068)) * smoothstep(0.25, 0.78, sin(ang * 14.0 + t * (1.6 + mage_charge * 1.4)));
		float pulse = 0.72 + 0.28 * sin(t * (3.1 + mage_charge * 3.5));

		vec3 indigo = vec3(0.36, 0.28, 0.68);
		vec3 starlight = vec3(0.58, 0.72, 0.86);
		vec3 halo_col = mix(indigo, starlight, clamp(wisps * 0.66 + mage_charge * 0.42, 0.0, 1.0));
		float alpha = clamp((edge_core * 0.62 + fade_outer * wisps * 0.54 + rune_band * 0.56) * pulse * (0.68 + hover_glow * 0.30 + mage_charge * 0.26), 0.0, 0.68);
		ALBEDO = halo_col * (0.94 + hover_glow * 0.26 + mage_charge * 0.24);
		ALPHA = alpha * smoothstep(0.21, 0.01, out_d);
	} else if (mode == 4) {
		// THIEF: Curling obsidian shadow-smoke wisps + muted antique verdigris & dried wax crimson glints
		vec2 c_uv = uv - vec2(0.5);
		float sw = sin(length(c_uv) * 18.0 - t * 2.2) * 0.14;
		float smoke_a = fbm(vec2(uv.x * 7.2 + sw, uv.y * 9.0 - t * 1.15));
		float smoke_b = fbm(vec2(uv.x * 11.5 - t * 0.75, uv.y * 12.0 + sin(uv.x * 8.0 + t) * 0.4));
		float curl = smoothstep(0.36, 0.82, smoke_a * 0.58 + smoke_b * 0.42);
		vec3 shadow_core = vec3(0.03, 0.025, 0.03);
		vec3 vein_tint = mix(vec3(0.22, 0.52, 0.42), vec3(0.58, 0.16, 0.18), smoothstep(0.55, 0.86, smoke_b));
		float vein_w = smoothstep(0.62, 0.86, smoke_b) * (0.28 + hover_glow * 0.42);
		float alpha = clamp((edge_core * 0.84 + fade_outer * curl * 0.74) * (0.76 + hover_glow * 0.22), 0.0, 0.88);
		ALBEDO = mix(shadow_core, vein_tint, vein_w * 0.58);
		ALPHA = alpha * smoothstep(0.21, 0.01, out_d);
	} else {
		ALBEDO = accent_color.rgb;
		ALPHA = edge_core * 0.35 * hover_glow;
	}
}
