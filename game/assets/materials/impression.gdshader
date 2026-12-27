shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

// A relief pushes against the inner side of a damp wall. Its edge and
// cracks reuse the seepage map. No screen texture, depth bypass or TIME.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float phase = 0.0;
uniform float presence = 1.0;
uniform bool face = false;
uniform vec3 chalk : source_color = vec3(0.61, 0.58, 0.51);
uniform vec3 cavity : source_color = vec3(0.027, 0.034, 0.035);

float finger(vec2 p, vec2 root, vec2 tip, float radius) {
	vec2 axis = tip - root;
	float t = clamp(dot(p - root, axis) / dot(axis, axis), 0.0, 1.0);
	return 1.0 - smoothstep(0.0, radius * (1.0 - t * 0.31), length(p - root - axis * t));
}

float oval(vec2 p, vec2 radii) {
	return 1.0 - smoothstep(0.0, 1.0, length(p / radii));
}

float hand(vec2 p, float curl) {
	p.x -= 0.07 * sin(p.y * 3.0 - curl);
	float palm = oval(p, vec2(0.16, 0.188));
	float wrist = oval(p + vec2(0.03, 0.25), vec2(0.086, 0.31));
	float thumb = finger(p, vec2(-0.09, 0.0), vec2(-0.24, 0.14 - curl * 0.05), 0.054);
	float index_finger = finger(p, vec2(-0.089, 0.087), vec2(-0.163, 0.395), 0.047);
	float middle = finger(p, vec2(-0.024, 0.098), vec2(-0.048, 0.476 - curl * 0.058), 0.048);
	float ring_finger = finger(p, vec2(0.045, 0.107), vec2(0.086, 0.424), 0.045);
	float pinky = finger(p, vec2(0.101, 0.076), vec2(0.197, 0.31 - curl * 0.049), 0.039);
	return max(max(0.42 * wrist, palm), max(thumb, max(max(index_finger, middle), max(ring_finger, pinky))));
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * 2.0;
	float pores = texture(grain, UV * 5.3).r;
	float cloud = texture(grain, UV * 1.4).r;
	float drift = smoothstep(0.37, 0.94, phase);
	p += 0.032 * (vec2(pores, cloud) - 0.5);
	float side = sign(p.x);
	float rise = smoothstep(0.04, 0.35, phase - side * 0.073);
	vec2 palm = vec2(abs(p.x) - (face ? 0.53 : 0.34), p.y - side * 0.093 + drift * 0.31);
	float relief = hand(palm + vec2(0.0, face ? 0.11 : -0.07), drift) * rise;
	float hollow = 0.0;
	if (face) {
		vec2 skull = p - vec2(0.045 * p.y, 0.10 - drift * 0.09);
		float brow = oval(skull - vec2(0.0, 0.09), vec2(0.34, 0.47));
		float jaw = oval(skull + vec2(0.0, 0.22), vec2(0.24, 0.38));
		float nose = oval(skull, vec2(0.064, 0.15));
		float socket = oval(vec2(abs(skull.x) - 0.12, skull.y - 0.095 + 0.16 * abs(skull.x)), vec2(0.101, 0.07));
		float mouth = oval(skull + vec2(0.0, 0.224), vec2(0.105, 0.06 + 0.155 * sin(phase * 3.14159)));
		hollow = min(1.0, socket * 1.68 + mouth * 2.2);
		relief = max(relief, 0.66 * max(brow, jaw) + 0.59 * nose);
	}
	float height = relief * (1.0 - hollow);
	float slope = clamp((-dFdy(height) - dFdx(height) * 0.38) * 6.0, -0.32, 0.41);
	float cover = smoothstep(0.0, 0.34, phase) * (1.0 - smoothstep(0.58, 1.0, phase));
	float crumble = smoothstep(0.25, 0.58, 0.5 * pores + cloud - 0.58 * drift);
	float light = clamp((0.42 + slope + 0.23 * height) * (0.50 + pores) * (1.0 - hollow), 0.0, 1.0);
	ALBEDO = mix(cavity, chalk, light);
	ALPHA = presence * cover * crumble * 0.68 * smoothstep(0.012, 0.22, relief + hollow);
}
