shader_type spatial;
// Tavern Wall & Room Reality Shift Shader (Godot 4.7 GL Compatibility).
// Works BOTH as standalone triplanar stone wall material (overlay_only = false) in showcase alcove
// AND as transparent next_pass overlay (overlay_only = true) on real BattleTable3D stone walls.
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform bool overlay_only = false;
uniform sampler2D stone_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_stone_tex = true;
uniform bool use_stone_normal = false;
uniform vec4 base_stone_tint : source_color = vec4(0.18, 0.16, 0.17, 1.0);

uniform int shift_mode = 0; // 0=normal, 1=vampire blood, 2=storm, 3=mirror, 4=alchemist, 5=phoenix, 6=midas, 7=chronos, 8=oracle, 9=jester, 10=hex, 11=magnet, 12=shield, 13=gambler, 14=plague frost, 15=crown
uniform float shift_amount : hint_range(0.0, 1.0) = 0.0;
uniform float dusk_amount : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;
uniform vec4 accent_color : source_color = vec4(0.95, 0.14, 0.24, 1.0);

varying vec3 v_world_pos;
varying vec3 v_world_n;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Triplanar wall coordinate mapped cleanly onto back & side stone walls
	vec3 an = abs(v_world_n);
	vec2 wp = (an.x > an.z) ? v_world_pos.zy : v_world_pos.xy;
	vec2 stone_uv = wp * 0.42;

	vec3 wall_col = vec3(0.0);
	float out_alpha = 1.0;

	if (!overlay_only) {
		vec3 tex_c = use_stone_tex ? texture(stone_tex, stone_uv).rgb : vec3(0.55);
		// Carved mortar block lines + ink crosshatch
		float mortar_y = smoothstep(0.05, 0.0, abs(fract(wp.y * 1.15) - 0.5));
		float mortar_x = smoothstep(0.04, 0.0, abs(fract(wp.x * 0.72 + floor(wp.y * 1.15) * 0.5) - 0.5));
		float block_ink = max(mortar_y, mortar_x) * 0.55;
		wall_col = tex_c * base_stone_tint.rgb * (1.0 - block_ink);
		wall_col *= (1.0 - dusk_amount * 0.72);
		if (use_stone_normal) {
			NORMAL_MAP = texture(stone_normal_tex, stone_uv).rgb;
			NORMAL_MAP_DEPTH = 0.75;
		}
	} else {
		// Darken wall softly when dusk_amount > 0 even where effect isn't solid
		out_alpha = dusk_amount * 0.48;
		wall_col = vec3(0.02, 0.01, 0.02);
	}

	vec3 fx_col = vec3(0.0);
	vec3 fx_emit = vec3(0.0);
	float fx_mask = 0.0;
	float wet_spec = 0.0;

	if (shift_amount > 0.01 && shift_mode > 0) {
		if (shift_mode == 1) {
			// SPEC_VAMPIRE: Crimson dusk + thick dark crimson blood continuously dripping & streaming down all stone walls!
			float col_id = floor(wp.x * 3.4);
			float col_u = fract(wp.x * 3.4) - 0.5;
			float seed = hash21(vec2(col_id, 7.13));
			float spd = 0.65 + seed * 0.95;
			float wave_x = sin(wp.y * 3.8 + seed * 6.28) * 0.14;
			float stream_w = 0.16 + 0.12 * sin(wp.y * 5.2 + seed * 9.0 + time_sec * 1.4);
			float stream = smoothstep(stream_w + 0.10, stream_w, abs(col_u - wave_x));
			// Falling animated blood droplets along stream + top ceiling ooze curtain
			float drip_head = fract(wp.y * 0.55 + time_sec * spd + seed * 4.0);
			float drop_blob = smoothstep(0.32, 0.06, length(vec2((col_u - wave_x) * 1.4, drip_head - 0.35)));
			float top_curtain = smoothstep(3.2 - shift_amount * 2.2, 2.5 - shift_amount * 1.6, wp.y + noise2(vec2(wp.x * 1.6, time_sec * 0.25)) * 0.65);
			float blood = clamp((stream * smoothstep(0.15, 0.75, seed) + drop_blob * 1.25 + top_curtain) * shift_amount, 0.0, 1.0);
			fx_col = mix(vec3(0.36, 0.01, 0.04), vec3(0.86, 0.06, 0.12), drop_blob + stream * 0.45);
			fx_emit = vec3(0.62, 0.03, 0.07) * blood;
			fx_mask = blood;
			wet_spec = blood * 0.85;
		} else if (shift_mode == 2) {
			// SPEC_STORM: Dark storm-slate carved stone, ink crosshatch shadow + silver-gold lightning fissures
			float rain_s = smoothstep(0.70, 0.95, noise2(vec2(wp.x * 5.2 - time_sec * 3.0, wp.y * 1.6 + time_sec * 6.0)));
			float bolt_n = 1.0 - abs(noise2(vec2(wp.x * 2.2 + floor(time_sec * 7.5) * 1.3, wp.y * 1.9)) * 2.0 - 1.0);
			float bolt_arc = pow(bolt_n, 14.0) * (0.40 + 0.55 * abs(sin(time_sec * 15.0)));
			float flash = pow(max(0.0, sin(time_sec * 9.0) * cos(time_sec * 13.0)), 6.0);
			float wall_slate = 0.25 + 0.30 * noise2(wp * 1.4);
			fx_mask = clamp((wall_slate * 0.45 + rain_s * 0.25 + bolt_arc * 1.1 + flash * 0.16) * shift_amount, 0.0, 0.90);
			fx_col = mix(vec3(0.05, 0.07, 0.11), vec3(0.68, 0.78, 0.88), clamp(bolt_arc + flash * 0.35, 0.0, 1.0));
			fx_emit = mix(vec3(0.42, 0.58, 0.78), vec3(0.92, 0.84, 0.62), flash) * (bolt_arc * 0.92 + flash * 0.32) * shift_amount;
			wet_spec = 0.55 * shift_amount;
		} else if (shift_mode == 3) {
			// SPEC_MIRROR: Darkened obsidian-silver crystal hairline cracks across carved stone
			float crack_n = 1.0 - abs(noise2(wp * 2.1 + vec2(0.0, time_sec * 0.08)) * 2.0 - 1.0);
			float crack = pow(crack_n, 13.0);
			float frost_sheen = noise2(wp * 0.9 - time_sec * 0.15) * 0.24;
			fx_mask = clamp((crack * 1.2 + frost_sheen) * shift_amount, 0.0, 0.90);
			fx_col = mix(vec3(0.16, 0.24, 0.32), vec3(0.76, 0.86, 0.92), crack);
			fx_emit = vec3(0.48, 0.68, 0.82) * crack * 1.05 * shift_amount;
		} else if (shift_mode == 4) {
			// SPEC_ALCHEMIST: Smoky sage-verdigris alchemy mist & etched antique brass rings
			float mist = noise2(vec2(wp.x * 1.2 + time_sec * 0.35, wp.y * 0.9 - time_sec * 0.55));
			float ring = smoothstep(0.045, 0.01, abs(fract(length(wp - vec2(0.0, 1.6)) * 0.85 - time_sec * 0.18) - 0.5));
			fx_mask = clamp((mist * 0.45 + ring * 0.75) * shift_amount, 0.0, 0.90);
			fx_col = mix(vec3(0.10, 0.28, 0.18), vec3(0.76, 0.72, 0.34), ring);
			fx_emit = fx_col * (0.28 + ring * 0.82) * shift_amount;
		} else if (shift_mode == 5) {
			// SPEC_PHOENIX: Rich dark scorched stone with glowing amber-crimson ember cracks so golden Phoenix pops!
			float crack_f = pow(1.0 - abs(noise2(wp * 2.4 + vec2(0.1, -time_sec * 0.12)) * 2.0 - 1.0), 10.0);
			float cinder = smoothstep(0.72, 0.98, noise2(vec2(wp.x * 3.5, wp.y * 3.5 - time_sec * 1.9)));
			fx_mask = clamp((crack_f * 1.0 + cinder * 0.55) * shift_amount, 0.0, 0.85);
			fx_col = mix(vec3(0.48, 0.10, 0.02), vec3(0.96, 0.54, 0.12), crack_f + cinder * 0.35);
			fx_emit = fx_col * (0.55 + crack_f * 1.15) * shift_amount;
		} else if (shift_mode == 6) {
			// SPEC_MIDAS: Expanding luminous molten-gold veins spreading across stone blocks
			float pat6 = noise2(wp * 2.1 + vec2(time_sec * 0.14, -time_sec * 0.22));
			float vein6 = pow(1.0 - abs(pat6 * 2.0 - 1.0), 9.0);
			float spread6 = smoothstep(1.2 - shift_amount * 1.4, 0.2, length(wp - vec2(0.0, 1.2)) * 0.38);
			float gold_drop = smoothstep(0.30, 0.06, length(vec2(fract(wp.x * 2.6) - 0.5, fract(wp.y * 0.65 + time_sec * 0.8) - 0.35)));
			fx_mask = clamp((vein6 * 1.3 + gold_drop * 0.8 + spread6 * 0.22) * shift_amount, 0.0, 0.96);
			fx_col = mix(vec3(0.55, 0.36, 0.04), vec3(1.0, 0.88, 0.28), clamp(vein6 + gold_drop * 0.6, 0.0, 1.0));
			fx_emit = vec3(1.0, 0.78, 0.18) * (vein6 * 1.7 + gold_drop * 1.2) * shift_amount;
			wet_spec = (vein6 + gold_drop) * 0.85;
		} else if (shift_mode == 7) {
			// SPEC_CHRONOS: Sepia-silver frozen void + giant counter-rotating clockwork gear rings projected on stone
			vec2 cp = wp - vec2(0.0, 1.55);
			float r7 = length(cp);
			float a7 = atan(cp.y, cp.x);
			float g1 = smoothstep(0.06, 0.015, abs(r7 - 1.35 + step(0.5, fract((a7 + time_sec * 0.12) * 3.82)) * 0.09));
			float g2 = smoothstep(0.05, 0.012, abs(r7 - 0.82 + step(0.5, fract((a7 - time_sec * 0.18) * 2.55)) * 0.07));
			float sepia_wash = 0.32 + 0.14 * noise2(wp * 1.4);
			fx_mask = clamp((max(g1, g2) * 1.2 + sepia_wash) * shift_amount, 0.0, 0.92);
			fx_col = mix(vec3(0.32, 0.28, 0.22), vec3(1.0, 0.90, 0.48), max(g1, g2));
			fx_emit = vec3(0.95, 0.84, 0.42) * max(g1, g2) * 1.45 * shift_amount;
		} else if (shift_mode == 8) {
			// SPEC_ORACLE: Deep nocturnal slate-indigo + subtle brass constellation web & starlight flecks
			vec2 star_cell = floor(wp * 2.2);
			vec2 star_uv = fract(wp * 2.2) - 0.5;
			vec2 j8 = vec2(hash21(star_cell), hash21(star_cell + vec2(17.3, 9.1))) - 0.5;
			float star_d = length(star_uv - j8 * 0.55);
			float twk = 0.65 + 0.35 * sin(time_sec * 4.5 + j8.x * 20.0);
			float star = smoothstep(0.11, 0.02, star_d) * twk;
			float grid8 = pow(1.0 - abs(noise2(wp * 1.8) * 2.0 - 1.0), 14.0) * 0.65;
			fx_mask = clamp((star * 1.1 + grid8 * 0.7 + 0.18) * shift_amount, 0.0, 0.88);
			fx_col = mix(vec3(0.07, 0.11, 0.18), vec3(0.62, 0.78, 0.76), clamp(star + grid8, 0.0, 1.0));
			fx_emit = fx_col * (star * 1.15 + grid8 * 0.70) * shift_amount;
		} else if (shift_mode == 9) {
			// SPEC_JESTER: Dutch-angle cabaret plum/crimson diamond harlequin shadows across walls
			vec2 rot_wp = vec2(wp.x * 0.94 - wp.y * 0.34, wp.x * 0.34 + wp.y * 0.94);
			float harl = abs(fract(rot_wp.x * 1.4 + time_sec * 0.25) - 0.5) + abs(fract(rot_wp.y * 1.4) - 0.5);
			float dia = smoothstep(0.52, 0.46, harl);
			float rim9 = smoothstep(0.045, 0.01, abs(harl - 0.50));
			fx_mask = clamp((dia * 0.38 + rim9 * 0.95) * shift_amount, 0.0, 0.88);
			fx_col = mix(vec3(0.22, 0.06, 0.20), vec3(0.84, 0.62, 0.28), rim9);
			fx_emit = mix(vec3(0.42, 0.12, 0.26), vec3(0.88, 0.72, 0.26), rim9) * (dia * 0.24 + rim9 * 0.85) * shift_amount;
		} else if (shift_mode == 10) {
			// SPEC_HEX: Pitch-charcoal stone + crawling shadowy thorny roots & muted amethyst curse runes
			float root_n = 1.0 - abs(noise2(vec2(wp.x * 2.8 + sin(wp.y * 2.2 + time_sec * 0.8) * 0.4, wp.y * 1.6 - time_sec * 0.65)) * 2.0 - 1.0);
			float roots = pow(root_n, 9.0);
			float sigil10 = smoothstep(0.04, 0.01, abs(fract(noise2(wp * 1.4) * 3.0 + time_sec * 0.2) - 0.5)) * 0.55;
			fx_mask = clamp((roots * 1.1 + sigil10 + 0.24) * shift_amount, 0.0, 0.92);
			fx_col = mix(vec3(0.05, 0.02, 0.06), vec3(0.52, 0.32, 0.68), roots * 0.65 + sigil10);
			fx_emit = vec3(0.48, 0.26, 0.68) * (roots * 0.88 + sigil10 * 0.95) * shift_amount;
		} else if (shift_mode == 11) {
			// SPEC_MAGNET: Tempered iron-steel & crimson-wax magnetic flux waves across carved stone
			float r11 = length(wp - vec2(0.0, 1.35));
			float wave11 = pow(0.5 + 0.5 * sin(r11 * 8.5 - time_sec * 7.2), 7.0);
			float arc11 = smoothstep(0.82, 0.98, noise2(vec2(r11 * 3.0 - time_sec * 2.0, atan(wp.y - 1.35, wp.x) * 3.0)));
			fx_mask = clamp((wave11 * 0.75 + arc11 * 0.65) * shift_amount, 0.0, 0.88);
			fx_col = mix(vec3(0.32, 0.52, 0.72), vec3(0.78, 0.28, 0.26), clamp(sin(wp.x * 1.5) * 0.5 + 0.5, 0.0, 1.0));
			fx_emit = fx_col * (wave11 * 0.78 + arc11 * 0.90) * shift_amount;
		} else if (shift_mode == 12) {
			// SPEC_SHIELD: Vertical forged-steel and brass bastion pillars rising along walls
			float pil_u = abs(fract(wp.x * 1.35) - 0.5);
			float pillar = smoothstep(0.22, 0.04, pil_u) * smoothstep(-0.2, 2.8, wp.y);
			float gold_trim = smoothstep(0.06, 0.015, abs(pil_u - 0.16));
			fx_mask = clamp((pillar * 0.60 + gold_trim * 0.95) * shift_amount, 0.0, 0.88);
			fx_col = mix(vec3(0.32, 0.44, 0.56), vec3(0.88, 0.72, 0.30), gold_trim);
			fx_emit = fx_col * (pillar * 0.55 + gold_trim * 0.95) * shift_amount;
		} else if (shift_mode == 13) {
			// SPEC_GAMBLER: Smoky dark tavern vignette + warm amber lantern cone & floating golden coin glints
			float cone = smoothstep(2.4, 0.35, abs(wp.x) * (1.4 - clamp(wp.y * 0.22, 0.0, 0.6)));
			float glint = pow(smoothstep(0.76, 0.99, noise2(wp * 4.2 + vec2(time_sec * 0.5, -time_sec * 0.9))), 2.0);
			fx_mask = clamp((cone * 0.42 + glint * 1.1 + (1.0 - cone) * 0.35) * shift_amount, 0.0, 0.90);
			fx_col = mix(vec3(0.06, 0.03, 0.02), vec3(0.92, 0.70, 0.24), clamp(cone * 0.65 + glint, 0.0, 1.0));
			fx_emit = vec3(0.92, 0.68, 0.22) * (cone * 0.38 + glint * 1.15) * shift_amount;
		} else if (shift_mode == 14) {
			// SPEC_PLAGUE: Deep glacial slate frost crystals & creeping pale rime-ice fern veins
			float frost_n = noise2(wp * 3.6 + vec2(0.0, time_sec * 0.08));
			float fern = pow(1.0 - abs(noise2(wp * 5.8 - vec2(time_sec * 0.05, 0.0)) * 2.0 - 1.0), 8.0);
			float rime = smoothstep(0.28, 0.85, frost_n + fern * 0.62);
			fx_mask = clamp((rime * 0.75 + fern * 0.78) * shift_amount, 0.0, 0.92);
			fx_col = mix(vec3(0.18, 0.36, 0.48), vec3(0.74, 0.86, 0.92), clamp(fern + rime * 0.4, 0.0, 1.0));
			fx_emit = vec3(0.36, 0.62, 0.74) * (fern * 0.88 + rime * 0.24) * shift_amount;
			wet_spec = rime * 0.78;
		} else {
			// SPEC_CROWN (15): Royal crimson-gold throne room banners & diagonal sunlit god-rays
			float ray = pow(0.5 + 0.5 * sin((wp.x * 1.8 - wp.y * 0.9) * 2.4 + time_sec * 0.4), 5.0);
			float banner = smoothstep(0.26, 0.14, abs(fract(wp.x * 0.85) - 0.5)) * smoothstep(0.3, 1.6, wp.y);
			float trim15 = smoothstep(0.04, 0.01, abs(abs(fract(wp.x * 0.85) - 0.5) - 0.20)) * banner;
			fx_mask = clamp((ray * 0.42 + banner * 0.75 + trim15) * shift_amount, 0.0, 0.95);
			fx_col = mix(vec3(0.56, 0.06, 0.12), vec3(1.0, 0.88, 0.32), clamp(ray * 0.55 + trim15, 0.0, 1.0));
			fx_emit = vec3(1.0, 0.84, 0.28) * (ray * 0.75 + trim15 * 1.45) * shift_amount;
		}
	}

	if (overlay_only) {
		ALBEDO = mix(wall_col, fx_col, clamp(fx_mask, 0.0, 1.0));
		ALPHA = clamp(max(out_alpha, fx_mask * 0.92), 0.0, 0.95);
		if (ALPHA < 0.015) {
			discard;
		}
	} else {
		ALBEDO = mix(wall_col, fx_col, clamp(fx_mask * 0.88, 0.0, 1.0));
		ALPHA = 1.0;
	}
	ROUGHNESS = mix(0.88, 0.14, wet_spec);
	EMISSION = fx_emit;
}
