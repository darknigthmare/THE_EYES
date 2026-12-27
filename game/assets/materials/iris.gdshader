shader_type spatial;

// Local coordinates keep radial crypts glued to the iris as the Eye tracks.
uniform float awake : hint_range(0.0, 1.0) = 0.0;
uniform float contraction : hint_range(0.0, 1.0) = 0.0;
uniform vec3 pigment : source_color = vec3(0.52, 0.255, 0.091);
uniform vec3 amber : source_color = vec3(0.93, 0.58, 0.24);
uniform vec3 limbus : source_color = vec3(0.11, 0.047, 0.036);
varying vec2 disc;

void vertex() {
	disc = VERTEX.xy / 1.35;
}

void fragment() {
	float r = length(disc);
	float a = atan(disc.y, disc.x + 0.00001);
	float wave = r + 0.035 * sin(17.0 * a) + 0.025 * sin(43.0 * a + r * 9.0);
	float angle = a + 0.02 * sin(16.0 * wave) + 0.015 * sin(7.0 * a);
	float fibres = sin(51.0 * angle) * sin(37.0 * a + r * 4.0);
	float fine = sin(167.0 * angle + wave * 10.0) * (1.0 - smoothstep(0.009, 0.035, fwidth(a)));
	float band = 1.0 - smoothstep(0.025, 0.09, abs(wave - 0.55 + contraction * 0.075));
	float spoke = clamp(0.34 + 0.33 * fibres + 0.16 * fine + 0.2 * band, 0.0, 1.0);
	float mask = (1.0 - smoothstep(0.82, 0.99, r)) * smoothstep(0.12, 0.35, r);
	vec3 tissue = mix(pigment, amber, spoke);
	ALBEDO = mix(limbus, tissue, mask) * (0.53 + 0.47 * awake);
	EMISSION = tissue * mask * awake * (0.23 + 0.58 * spoke + 0.36 * contraction);
	ROUGHNESS = 0.15 + 0.10 * spoke;
	SPECULAR = 0.86;
}
