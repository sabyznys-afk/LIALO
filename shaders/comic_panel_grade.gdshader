shader_type canvas_item;

// LIALO v0.5.0 Art Renaissance — per-layer comic panel grade.
// Replaces the screen-wide comic post-process so ink grading, sepia and the impact
// flash touch only panel artwork, never captions, balloons or buttons.
// Texture-space only (no SCREEN_TEXTURE): safe and cheap under GL Compatibility.

uniform float u_time = 0.0;
uniform float u_amp = 0.0;            // cloak / breathing sway (0 = static background)
uniform float u_speed = 1.8;
uniform vec4 u_tint : source_color = vec4(1.0, 0.97, 0.92, 1.0);
uniform float u_sepia : hint_range(0.0, 1.0) = 0.0;
uniform float u_contrast : hint_range(0.5, 1.6) = 1.04;
uniform float u_ink_crush : hint_range(0.0, 0.3) = 0.03;   // deepens shadows toward walnut ink
uniform float u_shadow_lift : hint_range(0.0, 0.45) = 0.0; // lifts crushed darks while protecting #120D08 ink strokes
uniform float u_desat : hint_range(0.0, 1.0) = 0.10;
uniform float u_grain : hint_range(0.0, 0.1) = 0.022;
uniform float u_impact_invert : hint_range(0.0, 1.0) = 0.0;
uniform float u_dim : hint_range(0.0, 1.0) = 0.0;          // 1 = fully receded (read panel)

const vec3 INK = vec3(0.071, 0.051, 0.031);       // #120D08
const vec3 PAPER = vec3(0.941, 0.894, 0.796);     // #F0E4CB

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	if (u_amp > 0.0) {
		float w = clamp(1.0 - UV.y, 0.0, 1.0);
		w *= w;
		uv += vec2(sin(u_time * u_speed + UV.y * 4.2) * u_amp * w,
				cos(u_time * u_speed * 0.85 + UV.x * 2.5) * u_amp * 0.65 * w);
		uv = clamp(uv, vec2(0.002), vec2(0.998));
	}
	vec4 tex = texture(TEXTURE, uv);
	if (u_amp > 0.0) {
		tex.a *= smoothstep(0.0, 0.008, uv.x) * smoothstep(1.0, 0.992, uv.x)
			* smoothstep(0.0, 0.008, uv.y) * smoothstep(1.0, 0.992, uv.y);
	}
	vec3 c = tex.rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));

	// Gentle shadow-lift clarity band: preserves deepest ink strokes (<0.04) while separating dark foliage & costumes.
	if (u_shadow_lift > 0.001) {
		float dark_band = smoothstep(0.035, 0.12, l) * (1.0 - smoothstep(0.24, 0.48, l));
		c = mix(c, min(vec3(1.0), c + vec3(u_shadow_lift * 0.42, u_shadow_lift * 0.38, u_shadow_lift * 0.31)), dark_band);
		l = dot(c, vec3(0.299, 0.587, 0.114));
	}

	// Shared LIALO grade: gentle desaturation, print contrast, walnut-ink shadows.
	c = mix(c, vec3(l), u_desat);
	c = clamp((c - 0.5) * u_contrast + 0.5, 0.0, 1.0);
	c = mix(c, INK, u_ink_crush * smoothstep(0.32, 0.0, l));
	if (u_sepia > 0.001) {
		vec3 sep = vec3(dot(c, vec3(0.393, 0.769, 0.189)),
				dot(c, vec3(0.349, 0.686, 0.168)),
				dot(c, vec3(0.272, 0.534, 0.131)));
		c = mix(c, sep * vec3(1.02, 0.93, 0.76), u_sepia);
	}
	c *= u_tint.rgb;
	c += (hash12(floor(FRAGCOORD.xy * 0.5)) - 0.5) * u_grain;

	// Read panels recede toward the parchment page instead of going grey.
	c = mix(c, mix(c, PAPER * 0.55, 0.35), u_dim);

	if (u_impact_invert > 0.01) {
		float bw = step(0.36, 1.0 - l);
		c = mix(c, vec3(bw) * vec3(0.96, 0.92, 0.84), u_impact_invert);
	}
	COLOR = vec4(clamp(c, 0.0, 1.0), tex.a) * COLOR;
}
