shader_type spatial;

// One surface for every garment. The two secondary UV channels carry the
// physical properties of the original leather, fabric, porcelain and metal.
uniform sampler2D wear : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;

void fragment() {
	vec3 dye = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		dye = mix(dye / 12.92, pow((dye + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), dye));
	}
	float cloth = smoothstep(0.72, 0.85, UV2.x);
	float grain = smoothstep(0.40, 0.53, UV2.x) * (1.0 - UV2.y);
	vec3 stain = texture(wear, UV).rgb;
	vec2 weave_uv = UV * 640.0;
	float weave = sin(weave_uv.x) * sin(weave_uv.y);
	float resolve = 1.0 - smoothstep(0.8, 3.0, length(fwidth(weave_uv)));
	ALBEDO = dye * mix(vec3(1.0), stain, grain) * (1.0 + 0.12 * cloth * weave * resolve);
	ROUGHNESS = clamp(UV2.x + (stain.r - 0.6) * 0.07, 0.0, 1.0);
	METALLIC = UV2.y;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = grain * (0.17 + cloth * 0.09);
}
