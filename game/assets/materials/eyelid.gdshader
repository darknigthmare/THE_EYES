shader_type spatial;

// Wrap a gridded patch around the globe, from the moving wet edge back to
// the socket. Both margins meet in one curved seam when aperture reaches zero.
uniform float side = 1.0;
uniform float aperture : hint_range(0.0, 1.0) = 1.0;
uniform vec3 hide_color : source_color = vec3(0.32, 0.155, 0.127);
uniform vec3 rim_color : source_color = vec3(0.61, 0.24, 0.20);

void vertex() {
	float longitude = (UV.x - 0.5) * PI * side;
	float span = cos(longitude);
	float shut = -0.07 + 0.06 * span + 0.025 * sin(3.0 * longitude);
	float edge = shut + side * aperture * (side > 0.0 ? 0.85 : 0.65) * (0.65 + 0.35 * span);
	float phi = mix(edge, side * 1.79, UV.y);
	vec3 axis = vec3(2.56, 2.26, 2.04);
	vec3 n = vec3(sin(longitude), span * sin(phi), -span * cos(phi));
	NORMAL = normalize(n / axis);
	float ridge = (UV.y - 0.04) * 29.0;
	float lip = 0.055 * exp(-ridge * ridge);
	float folds = 0.028 * sin(31.0 * UV.y + 2.0 * span) * smoothstep(0.06, 0.33, UV.y);
	VERTEX = n * axis + NORMAL * (lip + folds) * span;
}

float grain(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float tissue(vec2 p) {
	vec2 cell = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	float a = mix(grain(cell), grain(cell + vec2(1.0, 0.0)), t.x);
	float b = mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0)), t.x);
	return mix(a, b, t.y);
}

void fragment() {
	vec2 uv = UV + vec2(side * 0.43, 0.0);
	float stain = tissue(uv * vec2(17.0, 8.0));
	float pores = tissue(uv * vec2(188.0, 88.0));
	float ridges = tissue(uv * vec2(53.0, 22.0));
	float track = UV.y + 0.08 * stain + 0.037 * ridges + 0.008 * pores;
	float crease = pow(abs(sin(track * 32.0)), 12.0);
	float scrim = tissue(vec2(uv.x * 17.0, track * 86.0));
	float rim = 1.0 - smoothstep(0.016, 0.081, UV.y + 0.024 * ridges);
	vec3 skin = hide_color * (0.39 + 0.52 * stain + 0.24 * pores + 0.38 * scrim);
	skin *= 1.0 - 0.45 * crease;
	ALBEDO = mix(skin, rim_color * (0.67 + 0.5 * ridges), rim);
	ROUGHNESS = mix(0.38 + 0.18 * scrim + 0.08 * crease, 0.17, rim);
	SPECULAR = 0.65;
}
