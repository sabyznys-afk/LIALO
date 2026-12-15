shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

uniform vec4 haze_color : source_color = vec4(0.96, 0.78, 0.48, 0.14);
uniform float time_sec = 0.0;
uniform float shimmer_amp = 0.12;

void vertex() {
	float wave = sin(VERTEX.x * 0.45 + time_sec * 1.4) * cos(VERTEX.z * 0.35 - time_sec * 0.9);
	VERTEX.y += wave * shimmer_amp;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float soft = 1.0 - smoothstep(0.25, 0.98, r);
	float shimmer = 0.78 + 0.22 * sin(UV.x * 18.0 + time_sec * 2.4 + sin(UV.y * 10.0 - time_sec * 1.6));
	ALBEDO = haze_color.rgb;
	ALPHA = haze_color.a * soft * soft * shimmer;
}
