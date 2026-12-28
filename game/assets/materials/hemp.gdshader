shader_type spatial;
// Three hawser strands. Filter both the twist and the finer fibres in
// screen space so the tackle does not shimmer from across the chamber.
uniform sampler2D grease : source_color, repeat_enable, filter_linear_mipmap;
uniform float height = 5.;
uniform bool oiled = false;

void fragment() {
	vec2 paper = vec2(UV.x,UV.y*height*1.1);
	vec3 grain = texture(grease,paper).rgb;
	float angle = TAU*(UV.x*3.+paper.y*4.68);
	float fibre = TAU*(UV.x*47.-paper.y*8.01);
	float flank = (1.-smoothstep(.72,2.44,fwidth(angle)));
	float fine = 1.-smoothstep(.72,2.44,fwidth(fibre));
	float twist = .5+.5*flank*sin(angle);
	float cord = .55+.38*smoothstep(.06,.68,twist)+.097*fine*sin(fibre);
	vec3 straw = oiled ? vec3(.34,.302,.252) : vec3(.717,.593,.432);
	ALBEDO = (OUTPUT_IS_SRGB ? straw : pow(straw,vec3(2.2)))*cord*(.65+.65*grain.r);
	NORMAL_MAP = vec3(.5+.32*flank*cos(angle),.5+.081*fine*cos(fibre),1.);
	ROUGHNESS = oiled ? .49 : .878;
	METALLIC = oiled ? .27 : 0.;
}
