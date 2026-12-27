shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// A single view-space sky across the fractured walls and ceiling. Walking
// past the foreground clockwork never brings the stars any closer.
float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.0973, 0.1099));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float dust(vec2 uv) {
	vec2 cell = floor(uv);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(uv));
	return mix(mix(hash(cell), hash(cell + vec2(1,0)), f.x),
		mix(hash(cell + vec2(0,1)), hash(cell + vec2(1,1)), f.x), f.y);
}

void fragment() {
	vec3 ray = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	// Stereographic projection keeps the zenith continuous across the vault.
	vec2 uv = ray.xz / max(0.08, 1.0 + ray.y);
	float cloud = dust(uv * 7.0) * 0.53 + dust(uv * 20.0) * 0.29
		+ dust(uv * 65.0) * 0.13 + dust(uv * 166.0) * 0.05;
	vec3 sky = vec3(0.018, 0.033, 0.071) + vec3(0.195, 0.32, 0.41) * cloud * cloud;
	vec2 star = uv * 106.0;
	float light = hash(floor(star));
	sky += smoothstep(0.91, 1.0, light) * (1.0 - smoothstep(0.018, 0.155,
		length(fract(star) - vec2(0.5)))) * vec3(0.65, 0.8, 0.87);
	float rim = length(uv - vec2(-0.197, -0.919)) - 0.060;
	vec3 glow = mix(vec3(0.49, 0.69, 0.78), vec3(1.0, 0.85, 0.67), cloud);
	sky += glow * (0.25 + 0.7 * cloud) * exp(-abs(rim) * 41.0);
	sky = mix(vec3(0.009, 0.012, 0.023), sky, smoothstep(-0.003, 0.0, rim));
	sky += vec3(1.0, 0.92, 0.77) * exp(-abs(rim) * 590.0);
	ALBEDO = OUTPUT_IS_SRGB ? sky : pow(sky, vec3(2.2));
}
