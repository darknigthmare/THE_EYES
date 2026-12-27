shader_type spatial;
render_mode depth_draw_never, blend_mix;

// One seamless noise map serves every joint. UV2 offsets each colony and
// distinguishes horizontal pools from the vertical faces, in a single draw.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 damp : source_color = vec3(0.048, 0.063, 0.064);
uniform vec3 spores : source_color = vec3(0.3, 0.285, 0.19);
uniform vec3 rust : source_color = vec3(0.37, 0.159, 0.072);
uniform vec3 ripple = vec3(0.0, 0.0, -1.0);
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = UV + UV2.xx;
	float cloud = texture(grain, q).r;
	float grit = texture(grain, q * 5.3).r;
	float fleck = texture(grain, q * 27.1).r;
	float edge = 1.0 - smoothstep(0.8, 1.0, max(abs(p.x), abs(p.y)));
	if (UV2.y > 1.5) {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		ALBEDO = damp;
		// Narrow upper highlight and a dim lower caustic inside each drop.
		float glint = pow(max(0.0, dot(NORMAL, normalize(VIEW + vec3(-0.45, 0.72, 0.0)))), 38.0);
		float caustic = pow(max(0.0, dot(NORMAL, normalize(VIEW - vec3(0.14, 0.82, 0.0)))), 10.0);
		EMISSION = vec3(0.67, 0.79, 0.82) * (0.15 * rim + glint + 0.3 * caustic);
		ROUGHNESS = 0.055;
		SPECULAR = 0.95;
		ALPHA = 0.65 - 0.28 * rim + 0.25 * glint;
	} else if (UV2.y > 0.5) {
		float margin = length(p) + 0.52 * (cloud - 0.5) + 0.16 * (grit - 0.5);
		float film = 1.0 - smoothstep(0.61, 0.65, margin);
		float crest = 0.0;
		if (ripple.z >= 0.0) {
			vec2 delta = local_point.xz - ripple.xy;
			float wave = length(delta) - ripple.z * 0.58;
			crest = cos(wave * 96.0) * (1.0 - smoothstep(0.0, 0.12, abs(wave))) * (1.0 - ripple.z);
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(delta.x, 0.0, delta.y, 0.0)).xyz * crest * 1.4);
		}
		ALBEDO = damp * (1.3 + 0.7 * grit) + vec3(max(0.0, crest) * 0.18);
		ROUGHNESS = mix(0.56, 0.075, film);
		SPECULAR = 0.87;
		ALPHA = edge * (0.50 * film + 0.29 * (1.0 - smoothstep(0.7, 0.89, margin)));
	} else {
		// Rust follows gravity. Moss spreads from the splash zone and
		// advances in ragged colonies along the wet channels.
		float run = texture(grain, q * vec2(3.9, 0.23) + 0.028 * cloud).r;
		float track = 1.0 - abs(p.x) - (1.0 - UV.y) * 0.61;
		float wet = smoothstep(0.46, 0.75, track + (run - 0.5) * 2.3 + (grit - 0.5) * 0.41);
		float stain = cloud + 0.43 * grit + 0.26 * fleck - 0.28 * abs(p.x) - 0.20 * UV.y + 0.14 * wet;
		float moss = smoothstep(0.77, 0.855, stain);
		float beads = smoothstep(0.71, 0.80, fleck) * wet;
		vec3 oxide = mix(damp, rust, smoothstep(0.60, 0.81, run) * UV.y);
		ALBEDO = mix(oxide, spores * (0.1 + 1.3 * fleck), moss) + vec3(0.075 * beads);
		ROUGHNESS = mix(0.78, 0.09, wet * (1.0 - moss));
		SPECULAR = 0.42 + 0.5 * beads;
		ALPHA = edge * min(0.83, 0.60 * wet + 0.72 * moss + 0.42 * smoothstep(0.52, 0.75, stain));
	}
}
