shader_type spatial;
render_mode depth_draw_never;

// Each mark is a small darkening of the local floor with a wet highlight.
// The heel and split forefoot dry from the edges and gaps in the tread.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec4 print_data;

void vertex() {
	print_data = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p = (UV-.5)*vec2(2.,-2.);
	p.x *= print_data.g*2.-1.;
	float water = print_data.r*print_data.b;
	float speck = texture(grain,UV*vec2(.34,.66)+print_data.a).r;
	float width = max(.013,length(fwidth(p)));
	vec2 toe = (p-vec2(-.045,.39))/vec2(.79,.56);
	vec2 heel = (p-vec2(.052,-.68))/vec2(.645,.27);
	float rim = min(length(toe),length(heel));
	float waist = length((p-vec2(.43,-.29))/vec2(.22,.31));
	rim = min(rim,waist);
	float edge = 1.-smoothstep(.88-width,1.+width,rim+.17*(speck-.5));
	float chevron = abs(fract(6.7*p.y-.61*abs(p.x))-.5);
	float grip = 1.-smoothstep(.29-width,.39+width,chevron);
	float band = smoothstep(.68,.77,rim);
	float tread = max(grip,band);
	float damp = smoothstep(.17,.61,speck+.54*water-.21);
	ALBEDO = vec3(.026,.032,.030);
	ROUGHNESS = mix(.51,.21,water);
	SPECULAR = .71;
	ALPHA = .82*water*edge*damp*mix(.18,1.,tread);
}
