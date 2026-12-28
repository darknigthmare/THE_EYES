shader_type spatial;
render_mode cull_back, shadows_disabled;

// A single batch of fluorescent covers, each dimmed by its own source.
uniform vec3 glass : source_color = vec3(.73,.79,.72);
uniform sampler2D dirt : repeat_enable, filter_linear_mipmap;
varying float strength;

void vertex() {
	strength = COLOR.r;
}

void fragment() {
	float dirt_mask = texture(dirt, UV*vec2(.72,.14)).g;
	float clips = 1. - smoothstep(.032,.066,min(UV.x,1.-UV.x));
	float ribs = .92 + .08 * sin(UV.x*241.);
	float residue = (.63+.37*dirt_mask) * (1.-.73*clips) * ribs;
	ALBEDO = glass * (.13 + .22 * strength) * residue;
	EMISSION = glass * strength * residue * 1.57;
	ROUGHNESS = .31;
	SPECULAR = .27;
}
