shader_type spatial;
render_mode cull_back;
// LIALO Duel Baize: woven velvet micro-texture, warm candle falloff, animated golden astrolabe
// rings around the discard pile and a reactive Suit Color Pulse ripple (gl_compatibility safe).

uniform sampler2D cloth_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cloth_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cloth_roughness : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float use_oxblood_tex = 0.0;
uniform float era_style = 0.0; // 0=tavern oxblood, 1=pravek hide, 2=egypt lapis-gold, 3=rome burgundy-bronze
uniform float prev_use_oxblood_tex = 0.0;
uniform float prev_era_style = 0.0;
uniform float era_blend : hint_range(0.0, 1.0) = 1.0;
uniform float mat_radius = 1.38;
uniform vec4 base_cloth_col : source_color = vec4(0.24, 0.036, 0.046, 1.0);
uniform vec4 inlay_gold_col : source_color = vec4(0.92, 0.72, 0.30, 1.0);
uniform vec4 trim_border_col : source_color = vec4(0.055, 0.032, 0.020, 1.0);
uniform float pulse_strength : hint_range(0.0, 2.0) = 0.0;
uniform vec4 pulse_col : source_color = vec4(1.0, 0.72, 0.24, 1.0);
// Suit reactivity
uniform vec4 suit_col : source_color = vec4(0.86, 0.18, 0.20, 1.0);
uniform float suit_pulse_t = 10.0;   // seconds since last suit change / slam (ripple age)
uniform float suit_pulse_power = 1.0;
uniform vec2 disc_center = vec2(0.0, 0.0); // local XZ of discard pile (metres)
uniform float overdrive = 0.0;       // 0..1 INFERNO stage glow

varying vec2 local_xz;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

vec3 compute_cloth_base(float ox_flag, float st_flag, vec2 lxz, float r, vec3 tex_sample, float fibre, float velvet) {
	if (ox_flag > 0.5) {
		vec3 c = tex_sample * mix(1.18, 0.66, smoothstep(0.18, 0.90, r));
		c *= 0.96 + fibre;
		c += vec3(0.16, 0.028, 0.034) * velvet;
		return c;
	} else if (st_flag > 0.5 && st_flag < 1.5) {
		float h1 = sin(lxz.x * 9.5 + sin(lxz.y * 6.2) * 1.4) * 0.5 + 0.5;
		float h2 = (hash(floor(lxz * 260.0)) - 0.5) * 0.08;
		vec3 hide_center = base_cloth_col.rgb * (1.12 + h1 * 0.18 + h2);
		vec3 hide_rim = base_cloth_col.rgb * vec3(0.72, 0.66, 0.58) * (0.94 + h2);
		return mix(hide_center, hide_rim, smoothstep(0.28, 0.88, r)) * (0.96 + fibre);
	} else if (st_flag >= 1.5 && st_flag < 2.5) {
		float g1 = sin(lxz.x * 16.0) * sin(lxz.y * 16.0) * 0.04;
		float vein = smoothstep(0.72, 0.98, sin(lxz.x * 4.2 + lxz.y * 3.1 + sin(lxz.x * 2.5) * 1.8)) * 0.14;
		vec3 center_lap = base_cloth_col.rgb * (1.18 + g1 + vein);
		vec3 edge_lap = base_cloth_col.rgb * vec3(0.68, 0.66, 0.64);
		return mix(center_lap, edge_lap, smoothstep(0.26, 0.88, r)) * (0.96 + fibre);
	} else if (st_flag >= 2.5) {
		float weave = (tex_sample.r * 0.45 + tex_sample.g * 0.35 + tex_sample.b * 0.20);
		vec3 r_outer = base_cloth_col.rgb * vec3(0.64, 0.58, 0.60) * (0.88 + weave * 0.32);
		vec3 c = mix(base_cloth_col.rgb * (1.06 + weave * 0.32), r_outer, smoothstep(0.25, 0.86, r));
		return c * (0.96 + fibre) + base_cloth_col.rgb * velvet * 0.65;
	}
	float weave = (tex_sample.r * 0.45 + tex_sample.g * 0.35 + tex_sample.b * 0.20);
	vec3 outer_baize = vec3(0.038, 0.018, 0.028) * (0.72 + weave * 0.52);
	vec3 c = mix(base_cloth_col.rgb * (0.76 + weave * 0.48), outer_baize, smoothstep(0.24, 0.84, r));
	return c * (0.90 + fibre) + base_cloth_col.rgb * velvet * 0.90;
}

float compute_inlay_mask(float st_flag, float r, float ang, float ring_outer, float ring_mid, float ring_inner, float ticks, float sub_ticks, float card_diamonds) {
	if (st_flag > 0.5 && st_flag < 1.5) {
		float dash_t = smoothstep(-0.15, 0.25, sin(ang * 24.0)) * smoothstep(0.012, 0.002, abs(r - 0.810));
		float card_t = smoothstep(0.92, 0.99, cos(ang * 4.0)) * smoothstep(0.032, 0.004, abs(r - 0.775));
		return clamp(ring_outer * 0.65 + dash_t * 0.72 + card_t * 0.85, 0.0, 1.0);
	} else if (st_flag >= 1.5 && st_flag < 2.5) {
		float step_g = smoothstep(0.2, 0.6, sin(ang * 32.0)) * smoothstep(0.014, 0.002, abs(r - 0.806));
		return clamp(ring_outer * 0.85 + ring_inner * 0.72 + step_g * 0.62 + card_diamonds * 0.90, 0.0, 1.0);
	} else if (st_flag >= 2.5) {
		float sq_m = step(0.15, sin(ang * 28.0)) * smoothstep(0.013, 0.002, abs(r - 0.808));
		return clamp(ring_outer * 0.88 + ring_inner * 0.78 + sq_m * 0.58 + card_diamonds * 0.70, 0.0, 1.0);
	}
	return clamp(ring_outer + ring_mid * 0.55 + ring_inner * 0.80 + ticks * 0.78 + sub_ticks * 0.48 + card_diamonds * 0.85, 0.0, 1.0);
}

void vertex() {
	local_xz = VERTEX.xz;
}

void fragment() {
	vec2 p = local_xz / max(0.01, mat_radius);
	float r = length(p);
	float ang = atan(p.y, p.x);

	// --- Genuine seamless oxblood leather/baize PBR sampling ---
	vec2 tile_uv = local_xz * 0.85;
	vec3 tex_sample = texture(cloth_tex, tile_uv).rgb;
	float tex_rgh = texture(cloth_roughness, tile_uv).r;
	float fibre = (hash(floor(local_xz * 900.0)) - 0.5) * 0.025;
	float nv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float velvet = pow(1.0 - nv, 3.2) * 0.22;

	vec3 col_prev = compute_cloth_base(prev_use_oxblood_tex, prev_era_style, local_xz, r, tex_sample, fibre, velvet);
	vec3 col_next = compute_cloth_base(use_oxblood_tex, era_style, local_xz, r, tex_sample, fibre, velvet);
	float eb = clamp(era_blend, 0.0, 1.0);
	vec3 col = mix(col_prev, col_next, eb);
	float ox_w = mix(prev_use_oxblood_tex, use_oxblood_tex, eb);
	if (ox_w > 0.01) {
		vec3 nm_s = texture(cloth_normal, tile_uv).rgb;
		NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), nm_s, ox_w);
		NORMAL_MAP_DEPTH = 0.65 * ox_w;
	}

	// Stitched dark saddle-leather border & contact shadow near carved oak rail
	float leather_band = smoothstep(0.835, 0.895, r);
	float stitch = smoothstep(0.45, 0.88, sin(ang * 96.0)) * smoothstep(0.008, 0.001, abs(r - 0.870));
	col = mix(col, trim_border_col.rgb * (0.85 + tex_sample.r * 0.35), leather_band);
	col = mix(col, inlay_gold_col.rgb * 0.68, stitch * 0.65);
	float rail_ao = smoothstep(0.86, 1.0, r) * 0.48;
	col *= (1.0 - rail_ao);

	// --- Era-themed decorative ring inlay ---
	float ring_outer = smoothstep(0.010, 0.0018, abs(r - 0.832));
	float ring_mid   = smoothstep(0.005, 0.0010, abs(r - 0.812));
	float ring_inner = smoothstep(0.007, 0.0014, abs(r - 0.785));
	float ticks = smoothstep(0.80, 0.94, cos(ang * 16.0)) * smoothstep(0.022, 0.002, abs(r - 0.808));
	float sub_ticks = smoothstep(0.88, 0.97, cos(ang * 64.0)) * smoothstep(0.011, 0.0015, abs(r - 0.768));
	float card_diamonds = smoothstep(0.95, 0.995, cos(ang * 8.0)) * smoothstep(0.020, 0.003, abs(r - 0.742));
	float mask_prev = compute_inlay_mask(prev_era_style, r, ang, ring_outer, ring_mid, ring_inner, ticks, sub_ticks, card_diamonds);
	float mask_next = compute_inlay_mask(era_style, r, ang, ring_outer, ring_mid, ring_inner, ticks, sub_ticks, card_diamonds);
	float gold_mask = mix(mask_prev, mask_next, eb);

	// --- Static inlaid gold astrolabe rings around discard pile ---
	vec2 dp = local_xz - disc_center;
	float dr = length(dp);
	float da = atan(dp.y, dp.x);
	float a_ring1 = smoothstep(0.0045, 0.0008, abs(dr - 0.30));
	float a_ring2 = smoothstep(0.0035, 0.0006, abs(dr - 0.345));
	float a_ticks = smoothstep(0.68, 0.88, cos(da * 24.0)) * smoothstep(0.016, 0.002, abs(dr - 0.322));
	float a_runes = smoothstep(0.86, 0.97, cos(da * 8.0)) * smoothstep(0.012, 0.002, abs(dr - 0.372));
	float a_dash = smoothstep(-0.22, 0.22, sin(da * 36.0)) * smoothstep(0.003, 0.0005, abs(dr - 0.40));
	float astro = clamp(a_ring1 + a_ring2 * 0.8 + a_ticks * 0.8 + a_runes + a_dash * 0.6, 0.0, 1.0);
	gold_mask = max(gold_mask, astro * 0.9);

	float foil_shimmer = 0.90 + 0.08 * sin(ang * 3.0);
	col = mix(col, inlay_gold_col.rgb * foil_shimmer, gold_mask * 0.88);

	// --- Warm radial candle falloff (rich Rembrandt pool of light around center) ---
	float candle = 1.18 - smoothstep(0.10, 0.98, r) * 0.48;
	col *= candle;
	col *= mix(1.0, 0.70, overdrive * smoothstep(0.35, 0.95, r)); // stage vignette on overdrive

	// --- Suit Color Pulse ripple (warmed with antique gold to stay inside candlelit palette) ---
	float rip_rad = suit_pulse_t * 1.25;
	float rip_fade = clamp(1.0 - suit_pulse_t / 1.4, 0.0, 1.0);
	float ripple = smoothstep(0.07, 0.0, abs(dr - rip_rad)) * rip_fade * suit_pulse_power;
	float ripple2 = smoothstep(0.04, 0.0, abs(dr - rip_rad * 0.62)) * rip_fade * 0.6 * suit_pulse_power;
	float suit_halo = smoothstep(0.42, 0.18, dr) * 0.022;
	vec3 warm_suit_col = mix(suit_col.rgb, inlay_gold_col.rgb, 0.45);

	float spec_burn = smoothstep(0.58, 0.0, r) * pulse_strength * 0.24;

	ALBEDO = col;
	ROUGHNESS = mix(tex_rgh, 0.24, gold_mask);
	METALLIC = mix(0.02, 0.84, gold_mask);
	SPECULAR = mix(0.26, 0.65, gold_mask);
	EMISSION = inlay_gold_col.rgb * gold_mask * (0.065 + astro * 0.045)
		+ warm_suit_col * (ripple * 0.45 + ripple2 * 0.35 + suit_halo)
		+ pulse_col.rgb * spec_burn
		+ vec3(1.0, 0.55, 0.18) * overdrive * smoothstep(0.5, 0.0, dr) * 0.16;
}
