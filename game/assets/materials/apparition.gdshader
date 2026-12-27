shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

// World geometry still occludes the figure. The clock comes from the
// pausable simulation, so neither the veil nor its torn edge moves in pause.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform float presence = 1.0;
uniform vec3 vapour : source_color = vec3(0.61, 0.69, 0.65);
varying vec3 body;

void vertex() {
	body = VERTEX;
	float hem = 1.0 - smoothstep(0.0, 1.6, VERTEX.y);
	VERTEX.x += 0.035 * sin(phase * 5.7 + VERTEX.y) + hem * 0.14 * sin(phase * 8.0 + VERTEX.z * 7.0);
	VERTEX.y += 0.065 * sin(phase * 5.0) + hem * 0.23 * sin(phase * 7.0 + VERTEX.x * 17.0);
}

void fragment() {
	vec2 uv = vec2(body.x + 0.43 * body.z, body.y);
	float wisp = texture(grain, uv * vec2(1.7, 0.57) - vec2(0.0, phase * 0.52)).r;
	float fibres = texture(grain, uv * vec2(6.6, 0.71) + vec2(0.0, phase * 0.63)).r;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float envelope = smoothstep(0.0, 0.38, phase) * (1.0 - smoothstep(0.52, 1.0, phase));
	float shred = smoothstep(0.3, 0.6, wisp + 0.58 * fibres - (1.0 - envelope) * 0.69);
	float fade = smoothstep(0.18, 1.28, body.y + wisp * 0.44);
	ALBEDO = vapour * (0.048 + 0.61 * rim + 0.48 * max(0.0, fibres - 0.41));
	ALPHA = presence * envelope * fade * (0.24 + 0.51 * shred) * smoothstep(2.0, 4.0, length(VERTEX));
}
