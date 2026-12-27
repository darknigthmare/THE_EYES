shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;

// Each pair of paper-thin wings hinges around its own thorax. Cluster
// translation is shared with the 3D source in environmental_decay.gd.
uniform float phase = 0.0;
uniform float presence = 1.0;
uniform vec3 ash : source_color = vec3(0.66, 0.61, 0.49);
varying float flutter;

void vertex() {
	float id = UV2.x;
	float beat = phase * (52.0 + 40.0 * id) + id * 76.0;
	flutter = sin(beat);
	float angle = 1.12 * flutter;
	VERTEX.z += abs(VERTEX.x) * sin(angle);
	VERTEX.x *= cos(angle);
	float bank = 0.52 * sin(phase * 8.0 + UV2.y * 17.0);
	VERTEX.xy = mat2(vec2(cos(bank), sin(bank)), vec2(-sin(bank), cos(bank))) * VERTEX.xy;
	float spread = 0.21 + 0.77 * smoothstep(0.0, 0.88, phase);
	vec3 origin = vec3(sin(id * 71.9), cos(id * 43.1), UV2.y - 0.5);
	VERTEX += origin * spread + vec3(0.12 * sin(beat * 0.19), 0.14 * cos(beat * 0.13), 0.07 * flutter);
}

void fragment() {
	float fade = smoothstep(0.0, 0.22, phase) * (1.0 - smoothstep(0.52, 1.0, phase));
	float speckle = smoothstep(0.68, 0.87, UV.x) * 0.17;
	ALBEDO = ash * (0.18 + 0.33 * UV2.y + speckle + 0.15 * flutter);
	ALPHA = 0.8 * presence * fade * smoothstep(2.2, 4.0, length(VERTEX));
}
