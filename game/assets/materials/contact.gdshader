shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform float strength : hint_range(0., 1.) = .68;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	// UVs are offsets in metres, UV2 the two half-extents of the object.
	// Only the neighbouring floor is shaded. No halo on the walls.
	float distance_m = length(max(abs(UV)-UV2, vec2(0.)));
	float grime = texture(wear, world*vec2(.34,.48)).g;
	float soft = exp(-distance_m * (5.4 + grime*3.1));
	float close = 1.-smoothstep(.0,.082,distance_m);
	ALBEDO = OUTPUT_IS_SRGB ? vec3(.018,.012,.008) : vec3(.001);
	ALPHA = strength * (.76*soft + .24*close) * (1.-smoothstep(.36,.52,distance_m));
}
